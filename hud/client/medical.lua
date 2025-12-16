-- client/medical.lua (Warni) - Medical Hardcore Module
-- Dépend: shared/config.lua (Config.Injury + Config.Needs)
-- Events attendus serveur:
--  - warni:injury:ensure
--  - warni:injury:hit
--  - warni:injury:update (state)
--  - warni:injury:ko (untilEpoch)
--  - warni:injury:blackout (sec)
--  - warni:medical:ko (seconds)           -- KO court (needs/overdose)
--  - warni:needs:state (state, staminaMult)

local Inj = nil

-- Needs state (reçu du serveur)
local needsState = "normal"       -- "normal" | "critical" | "danger"
local needsStaminaMult = 1.0

-- Rate limit dégâts client -> serveur
local lastHitSendMs = 0

-- KO local (needs / overdose)
local localKOUntilMs = 0
local injuryKOUntilEpoch = 0

-- Blackout local
local blackoutUntilMs = 0

-- Tracking meds expiration (crash)
local seenActive = {} -- [medName] = true si déjà vu actif

-- ========= Helpers =========

local function clamp(v, a, b)
  v = tonumber(v) or 0
  if v < a then return a end
  if v > b then return b end
  return v
end

local function ped()
  return PlayerPedId()
end

local function isValidPed(p)
  return p and p ~= 0 and DoesEntityExist(p)
end

local function canApplyEffects()
  local p = ped()
  if not isValidPed(p) then return false end
  if IsPedDeadOrDying(p, true) then return false end
  if IsPedInAnyVehicle(p, false) then return false end
  return true
end

-- Mapping bones -> part (doit matcher serveur pour cohérence)
local function boneToPart(bone)
  bone = tonumber(bone) or 0
  if bone == 31086 then return "head" end

  -- abdomen
  if bone == 10706 or bone == 64729 then return "abdomen" end

  -- chest/torso
  if bone == 39317 or bone == 24818 or bone == 11816 or bone == 57597 then return "chest" end

  -- arms
  if bone == 40269 or bone == 45509 or bone == 61163 then return "l_arm" end
  if bone == 57005 or bone == 28422 or bone == 6286  then return "r_arm" end

  -- legs
  if bone == 58271 or bone == 63931 or bone == 14201 or bone == 24806 then return "l_leg" end
  if bone == 51826 or bone == 36864 or bone == 16335 then return "r_leg" end

  return "chest"
end

-- Estimation dmg (le serveur clamp + sanity via delta HP, donc ici simple)
local function estimateDmg()
  -- Option hardcore: tu peux faire une table par arme plus tard.
  return 18
end

local function startLocalKO(seconds)
  seconds = tonumber(seconds) or 10
  localKOUntilMs = math.max(localKOUntilMs, GetGameTimer() + seconds * 1000)
end

local function startBlackout(seconds)
  seconds = tonumber(seconds) or 3
  blackoutUntilMs = math.max(blackoutUntilMs, GetGameTimer() + seconds * 1000)
end

-- ========= Events =========

-- Reçoit état médical complet
RegisterNetEvent("warni:injury:update", function(state)
  Inj = state
end)

-- État needs (stamina mult + danger)
RegisterNetEvent("warni:needs:state", function(state, staminaMult)
  needsState = state or "normal"
  needsStaminaMult = tonumber(staminaMult) or 1.0
end)

-- KO court (faim/soif ou overdose)
RegisterNetEvent("warni:medical:ko", function(seconds)
  startLocalKO(seconds)
end)

-- KO long (serveur injury:shock/blood)
RegisterNetEvent("warni:injury:ko", function(untilEpoch)
  injuryKOUntilEpoch = tonumber(untilEpoch) or 0
end)

-- Blackout (trauma tête)
RegisterNetEvent("warni:injury:blackout", function(sec)
  startBlackout(sec)
end)

-- ========= Boot =========

CreateThread(function()
  while not NetworkIsSessionStarted() do Wait(0) end
  TriggerServerEvent("warni:injury:ensure")
end)

-- ========= Détection dégâts =========

AddEventHandler("gameEventTriggered", function(ev, data)
  if ev ~= "CEventNetworkEntityDamage" then return end

  local victim = data[1]
  if victim ~= ped() then return end

  local nowMs = GetGameTimer()
  if nowMs - lastHitSendMs < (Config.Injury.ClientRateMs or 250) then return end
  lastHitSendMs = nowMs

  local _, bone = GetPedLastDamageBone(ped())
  bone = bone or 0

  TriggerServerEvent("warni:injury:hit", {
    bone = bone,
    part = boneToPart(bone),
    dmg  = estimateDmg(),
  })
end)

-- ========= Application Hardcore =========

-- 1) Gestion KO + blackout (contrôles)
CreateThread(function()
  while true do
    Wait(0)

    local p = ped()
    if not isValidPed(p) then goto continue end

    local nowMs = GetGameTimer()
    local nowS = os.time()

    local isLocalKO = nowMs < localKOUntilMs
    local isInjuryKO = nowS < injuryKOUntilEpoch
    local isKO = isLocalKO or isInjuryKO

    if isKO then
      -- ragdoll + disable controls
      if not IsPedRagdoll(p) then
        SetPedToRagdoll(p, 2000, 2000, 0, true, true, false)
      end
      DisableAllControlActions(0)
      -- autoriser look caméra
      EnableControlAction(0, 1, true)
      EnableControlAction(0, 2, true)
    end

    -- blackout screen (visuel)
    if nowMs < blackoutUntilMs then
      -- Ne spam pas fade en boucle
      -- On fait un fade simple si pas déjà noir
      if not IsScreenFadedOut() then
        DoScreenFadeOut(200)
      end
    else
      if IsScreenFadedOut() then
        DoScreenFadeIn(400)
      end
    end

    ::continue::
  end
end)

-- 2) Effets locomotion / aim / sprint block
CreateThread(function()
  while true do
    Wait(250)

    local p = ped()
    if not isValidPed(p) then goto continue end

    if not canApplyEffects() then
      -- reset safe
      SetPedMoveRateOverride(p, 1.0)
      StopGameplayCamShaking(true)
      goto continue
    end

    if not Inj or not Inj.parts then
      SetPedMoveRateOverride(p, 1.0)
      StopGameplayCamShaking(true)
      goto continue
    end

    -- --- Legs: limp/fracture
    local lLeg = tonumber(Inj.parts.l_leg and Inj.parts.l_leg.dmg or 0) or 0
    local rLeg = tonumber(Inj.parts.r_leg and Inj.parts.r_leg.dmg or 0) or 0
    local worstLeg = math.max(lLeg, rLeg)

    local lLegF = tonumber(Inj.parts.l_leg and Inj.parts.l_leg.fracture or 0) or 0
    local rLegF = tonumber(Inj.parts.r_leg and Inj.parts.r_leg.fracture or 0) or 0
    local worstLegF = math.max(lLegF, rLegF)

    if worstLegF >= 1 then
      local sp = (Config.Injury.FractureLimpSpeed and Config.Injury.FractureLimpSpeed[worstLegF]) or 0.80
      SetPedMoveRateOverride(p, sp)
    elseif worstLeg >= (Config.Injury.LimpThreshold or 35) then
      SetPedMoveRateOverride(p, Config.Injury.LimpSpeed or 0.90)
    else
      SetPedMoveRateOverride(p, 1.0)
    end

    -- --- Arms: aim shake si fracture / grosse douleur bras
    local lArmF = tonumber(Inj.parts.l_arm and Inj.parts.l_arm.fracture or 0) or 0
    local rArmF = tonumber(Inj.parts.r_arm and Inj.parts.r_arm.fracture or 0) or 0
    local worstArmF = math.max(lArmF, rArmF)

    if worstArmF >= 1 then
      local amp = (Config.Injury.FractureArmAimShake and Config.Injury.FractureArmAimShake[worstArmF]) or 0.25
      ShakeGameplayCam("HAND_SHAKE", amp)
    else
      StopGameplayCamShaking(true)
    end

    -- --- Sprint block (chest/abdomen dmg + needs danger)
    local chest = tonumber(Inj.parts.chest and Inj.parts.chest.dmg or 0) or 0
    local abdo  = tonumber(Inj.parts.abdomen and Inj.parts.abdomen.dmg or 0) or 0

    local blockSprint =
      (chest >= (Config.Injury.ChestSprintBlockDmg or 55)) or
      (abdo  >= (Config.Injury.AbdomenSprintBlockDmg or 60)) or
      (needsState == "danger")

    if blockSprint then
      DisableControlAction(0, 21, true) -- sprint
    end

    ::continue::
  end
end)

-- 3) Malaise “hardcore” pain/shock + needs (stamina)
CreateThread(function()
  while true do
    Wait(500)

    local p = ped()
    if not isValidPed(p) then goto continue end

    -- needs stamina: si critical/danger, tu fatigues + bloquer un peu sprint déjà géré
    if needsState == "critical" then
      -- baisse regen stamina
      RestorePlayerStamina(PlayerId(), 0.0)
    elseif needsState == "danger" then
      RestorePlayerStamina(PlayerId(), 0.0)
    end

    if Inj then
      local pain = tonumber(Inj.pain or 0) or 0
      local shock = tonumber(Inj.shock or 0) or 0

      -- tremblement léger si pain élevé (même sans fracture)
      if pain >= 80 and not IsGameplayCamShaking() then
        ShakeGameplayCam("HAND_SHAKE", 0.10)
      end

      -- malaise: si shock très haut, chance KO court (le serveur gère déjà KO principal,
      -- mais ça ajoute du “ressenti”)
      if shock >= 90 then
        if math.random() < 0.05 then
          startLocalKO(6)
        end
      end
    end

    ::continue::
  end
end)

-- 4) Meds actifs: stamina boost + crash à l’expiration
CreateThread(function()
  while true do
    Wait(500)

    if not Inj or not Inj.meds or not Inj.meds.active then
      seenActive = {}
      goto continue
    end

    local nowS = os.time()
    local active = Inj.meds.active
    local effectsMap = Inj.meds.effects or {}

    -- appliquer stamina pendant actif
    for medName, exp in pairs(active) do
      local fx = effectsMap[medName]
      if fx and fx.stamina then
        -- boost simple: on “remplit” plus souvent
        RestorePlayerStamina(PlayerId(), clamp(fx.stamina, 0.0, 2.0))
      end

      -- marquer comme vu
      if not seenActive[medName] then
        seenActive[medName] = true
      end
    end

    -- détecter expirations -> crash
    for medName, wasSeen in pairs(seenActive) do
      if wasSeen and not active[medName] then
        -- vient d’expirer
        local fx = effectsMap[medName]
        if fx and tonumber(fx.crash) == 1 then
          -- crash hardcore: stamina à 0 + mini malaise
          RestorePlayerStamina(PlayerId(), 0.0)
          startLocalKO(4)
        end
        seenActive[medName] = nil
      end
    end

    ::continue::
  end
end)

-- ========= Debug (optionnel) =========
-- /meduse med_vigorstat_01 (ton inventaire appellera plutôt l’event serveur)
RegisterCommand("meduse", function(_, args)
  local item = args[1]
  if not item then return end
  TriggerServerEvent("warni:med:useItem", item)
end)
