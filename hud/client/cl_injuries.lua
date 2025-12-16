local Inj = nil
local lastSent = 0

-- Estimation dmg (simple) : tu peux l’affiner via tables par armes
local function estimateDamage()
  -- On récupère la dernière arme qui a touché
  local ped = PlayerPedId()
  local _, weapon = GetCurrentPedWeapon(ped, true)
  -- fallback minimal
  return 18, weapon
end

local function boneToPart(bone)
  if bone == 31086 then return "head" end
  if bone == 58271 or bone == 63931 or bone == 14201 or bone == 24806 then return "l_leg" end
  if bone == 51826 or bone == 36864 or bone == 16335 then return "r_leg" end
  if bone == 40269 or bone == 45509 or bone == 61163 then return "l_arm" end
  if bone == 57005 or bone == 28422 or bone == 6286 then return "r_arm" end
  return "torso"
end

AddEventHandler("gameEventTriggered", function(ev, data)
  if ev ~= "CEventNetworkEntityDamage" then return end
  local victim = data[1]
  if victim ~= PlayerPedId() then return end

  local now = GetGameTimer()
  if now - lastSent < Config.Injury.ClientDamageRateMs then return end
  lastSent = now

  local dmg, weapon = estimateDamage()
  local _, bone = GetPedLastDamageBone(PlayerPedId())
  bone = bone or 0

  TriggerServerEvent("warni:injury:hit", {
    bone = bone,
    part = boneToPart(bone),
    weapon = weapon,
    dmg = dmg
  })
end)

RegisterNetEvent("warni:injury:update", function(state)
  Inj = state
end)

-- Demande au serveur de charger l’état au spawn
CreateThread(function()
  while not NetworkIsSessionStarted() do Wait(0) end
  TriggerServerEvent("warni:injury:ensure")
end)

-- KO (serveur autoritaire)
RegisterNetEvent("warni:injury:ko", function(untilEpoch)
  local ped = PlayerPedId()
  -- ragdoll / incapacitation
  CreateThread(function()
    while os.time() < untilEpoch do
      if not IsPedRagdoll(ped) then
        SetPedToRagdoll(ped, 2000, 2000, 0, true, true, false)
      end
      DisableAllControlActions(0)
      EnableControlAction(0, 1, true) -- look
      EnableControlAction(0, 2, true)
      Wait(0)
    end
  end)
end)

-- Effets continus (boiter/aim/pain)
CreateThread(function()
  while true do
    Wait(500)
    local ped = PlayerPedId()
    if not Inj or not Inj.parts then goto continue end

    if IsPedDeadOrDying(ped, true) or IsPedInAnyVehicle(ped, false) then
      SetPedMoveRateOverride(ped, 1.0)
      goto continue
    end

    local lLeg = Inj.parts.l_leg and Inj.parts.l_leg.damage or 0
    local rLeg = Inj.parts.r_leg and Inj.parts.r_leg.damage or 0
    local worstLeg = math.max(lLeg, rLeg)

    local lLegFrac = Inj.parts.l_leg and Inj.parts.l_leg.fracture or 0
    local rLegFrac = Inj.parts.r_leg and Inj.parts.r_leg.fracture or 0
    local worstFrac = math.max(lLegFrac, rLegFrac)

    if worstLeg >= Config.Injury.LimpThreshold then
      if worstFrac >= 1 then
        SetPedMoveRateOverride(ped, Config.Injury.FractureLimpSpeed)
      else
        SetPedMoveRateOverride(ped, Config.Injury.LimpSpeed)
      end
    else
      SetPedMoveRateOverride(ped, 1.0)
    end

    -- Aim shake si bras touchés
    local lArm = Inj.parts.l_arm and Inj.parts.l_arm.damage or 0
    local rArm = Inj.parts.r_arm and Inj.parts.r_arm.damage or 0
    local worstArm = math.max(lArm, rArm)

    if worstArm >= Config.Injury.AimShakeThreshold then
      ShakeGameplayCam("HAND_SHAKE", Config.Injury.AimShakeMultiplier)
    else
      StopGameplayCamShaking(true)
    end

    ::continue::
  end
end)
