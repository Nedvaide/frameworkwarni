Warni = Warni or {}

local Inj = {}          -- [src] = injuryState
local LastEvent = {}    -- rate limit
local LastHealth = {}   -- suivi santé pour sanity

local function now() return os.time() end
local function getId(src)
  return Warni.GetIdentifier and Warni.GetIdentifier(src) or GetPlayerIdentifier(src, 0)
end

local function defaultState()
  return {
    parts = {
      head  = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
      torso = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
      l_arm = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
      r_arm = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
      l_leg = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
      r_leg = {damage=0, bleed=0, fracture=0, bruise=0, lastHit=0},
    },
    pain = 0,
    shock = 0,
    bleed = 0,
    unconscious = false,
    unconsciousUntil = 0,
    lastSync = 0
  }
end

local function clamp(v, a, b)
  if v < a then return a end
  if v > b then return b end
  return v
end

local function recomputeGlobals(st)
  local bleed = 0
  for _,p in pairs(st.parts) do
    bleed = math.max(bleed, p.bleed or 0)
  end
  st.bleed = clamp(bleed, 0, 5)
  st.pain  = clamp(st.pain or 0, 0, 100)
  st.shock = clamp(st.shock or 0, 0, 100)
end

local function push(src)
  local st = Inj[src]
  if not st then return end
  TriggerClientEvent("warni:injury:update", src, st)
end

local function save(src)
  local st = Inj[src]; if not st then return end
  local id = getId(src); if not id then return end
  local json = json.encode(st)
  MySQL.Async.execute(
    "UPDATE users SET injuries_json=@j, injuries_last_update=@t WHERE identifier=@id",
    {["@j"]=json, ["@t"]=now(), ["@id"]=id}
  )
end

local function load(src, cb)
  local id = getId(src)
  if not id then cb(defaultState()); return end

  MySQL.Async.fetchScalar(
    "SELECT injuries_json FROM users WHERE identifier=@id LIMIT 1",
    {["@id"]=id},
    function(j)
      if j and type(j)=="string" and #j > 5 then
        local ok, parsed = pcall(json.decode, j)
        if ok and parsed and parsed.parts then cb(parsed) return end
      end
      cb(defaultState())
    end
  )
end

-- À appeler quand le joueur est prêt (au spawn / playerLoaded)
RegisterNetEvent("warni:injury:ensure")
AddEventHandler("warni:injury:ensure", function()
  local src = source
  if Inj[src] then push(src) return end

  load(src, function(st)
    Inj[src] = st
    recomputeGlobals(st)
    push(src)
  end)
end)

-- Mapping bones -> part (tu peux enrichir)
local BoneToPart = {
  [31086]="head",
  [39317]="torso",[24818]="torso",[11816]="torso",[57597]="torso",
  [40269]="l_arm",[45509]="l_arm",[61163]="l_arm",
  [57005]="r_arm",[28422]="r_arm",[6286]="r_arm",
  [58271]="l_leg",[63931]="l_leg",[14201]="l_leg",[24806]="l_leg",
  [51826]="r_leg",[36864]="r_leg",[16335]="r_leg",
}

local function partFromBone(bone)
  return BoneToPart[bone] or "torso"
end

-- Calcul blessure selon un hit
local function applyHit(st, part, weaponHash, dmg)
  local p = st.parts[part] or st.parts.torso
  local t = now()
  p.lastHit = t

  -- dégâts part
  local d = clamp(tonumber(dmg) or 0, 0, 60) -- clamp anti-triche
  p.damage = clamp((p.damage or 0) + d, 0, 100)

  -- douleur + shock
  st.pain  = clamp((st.pain or 0) + math.floor(d * 0.6), 0, 100)
  if d >= 20 then
    st.shock = clamp((st.shock or 0) + Config.Injury.ShockGainOnHeavyHit, 0, 100)
  end

  -- saignement (simple, réaliste)
  local bleedAdd = 0
  if part == "head" then bleedAdd = (d >= 18) and 2 or 1 end
  if part == "torso" then bleedAdd = (d >= 18) and 2 or 1 end
  if part == "l_arm" or part == "r_arm" then bleedAdd = (d >= 22) and 2 or 1 end
  if part == "l_leg" or part == "r_leg" then bleedAdd = (d >= 22) and 2 or 1 end
  p.bleed = clamp((p.bleed or 0) + bleedAdd, 0, 5)

  -- fractures (hits lourds sur membres)
  if (part == "l_leg" or part == "r_leg" or part == "l_arm" or part == "r_arm") and d >= 28 then
    p.fracture = clamp((p.fracture or 0) + 1, 0, 2) -- 1=fracture légère,2=sévère
  end

  -- commotion/blackout (tête)
  if part == "head" and d >= 25 then
    if math.random() < (Config.Injury.HeadBlackoutChance or 0.08) then
      st.shock = clamp((st.shock or 0) + 25, 0, 100)
    end
  end

  recomputeGlobals(st)
end

-- Event principal: client -> serveur “j’ai pris un hit”
RegisterNetEvent("warni:injury:hit")
AddEventHandler("warni:injury:hit", function(payload)
  local src = source
  local ms = GetGameTimer()
  if (LastEvent[src] or 0) + Config.Injury.ServerEventRateMs > ms then return end
  LastEvent[src] = ms

  if type(payload) ~= "table" then return end

  local bone = tonumber(payload.bone) or 0
  local part = partFromBone(bone)
  local dmg  = tonumber(payload.dmg) or 0
  local wep  = tonumber(payload.weapon) or 0

  -- sanity health delta (optionnel mais utile)
  local ped = GetPlayerPed(src)
  if ped and ped ~= 0 then
    local hp = GetEntityHealth(ped)
    local last = LastHealth[src]
    LastHealth[src] = hp
    if last and hp > 0 then
      local delta = last - hp
      -- si le client dit “dmg énorme” mais la santé n’a pas bougé, on réduit
      if delta <= 0 then dmg = math.min(dmg, 5) end
      if delta > 0 then dmg = math.min(dmg, delta) end
    end
  end

  Inj[src] = Inj[src] or defaultState()
  applyHit(Inj[src], part, wep, dmg)

  push(src)
  save(src)
end)

-- Tick saignement + KO
CreateThread(function()
  while true do
    Wait(Config.Injury.BleedTickMs)
    for _, s in ipairs(GetPlayers()) do
      local src = tonumber(s)
      local st = Inj[src]
      if st then
        local t = now()

        -- KO gestion
        if st.unconscious and t >= (st.unconsciousUntil or 0) then
          st.unconscious = false
        end

        -- déclenche KO si shock trop haut
        if (not st.unconscious) and (st.shock or 0) >= Config.Injury.KOShockThreshold then
          st.unconscious = true
          st.unconsciousUntil = t + (Config.Injury.KODurationSec or 45)
          st.shock = clamp((st.shock or 0) - 20, 0, 100)
          TriggerClientEvent("warni:injury:ko", src, st.unconsciousUntil)
        end

        -- saignement -> perte HP
        local lvl = tonumber(st.bleed) or 0
        if lvl > 0 then
          local loss = Config.Injury.BleedHpLossPerLevel[lvl] or 1
          local ped = GetPlayerPed(src)
          if ped and ped ~= 0 then
            local hp = GetEntityHealth(ped)
            if hp > 101 then -- évite tuer “trop vite” en dessous
              SetEntityHealth(ped, math.max(101, hp - loss))
            end
          end
          st.pain = clamp((st.pain or 0) + (Config.Injury.BleedPainGainPerLevel or 2), 0, 100)
        end

        -- decay douleur léger (si pas en saignement extrême)
        st.pain = clamp((st.pain or 0) - math.floor((Config.Injury.PainDecayPerMin or 2)/12), 0, 100)

        recomputeGlobals(st)
        push(src)
        save(src)
      end
    end
  end
end)

-- Commandes soins (à restreindre EMS plus tard)
RegisterNetEvent("warni:injury:healPart")
AddEventHandler("warni:injury:healPart", function(part, amount)
  local src = source
  local st = Inj[src]; if not st then return end
  local p = st.parts[part]; if not p then return end
  amount = clamp(tonumber(amount) or 0, 0, 50)
  p.damage = clamp((p.damage or 0) - amount, 0, 100)
  p.bleed = clamp((p.bleed or 0) - 2, 0, 5)
  p.fracture = math.max(0, (p.fracture or 0) - 1)
  st.pain = clamp((st.pain or 0) - 10, 0, 100)
  recomputeGlobals(st)
  push(src); save(src)
end)

AddEventHandler("playerDropped", function()
  local src = source
  Inj[src] = nil
  LastEvent[src] = nil
  LastHealth[src] = nil
end)
