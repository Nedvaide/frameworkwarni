-- Hardcore helpers
local LastMed = {} -- [src][itemName] = nextAllowedMs

local function clamp(v,a,b)
  v = tonumber(v) or 0
  if v < a then return a end
  if v > b then return b end
  return v
end

local function getId(src)
  if Warni.GetIdentifier then return Warni.GetIdentifier(src) end
  return GetPlayerIdentifiers(src)[1]
end

local function getNeeds(src, cb)
  local id = getId(src); if not id then cb(nil) return end
  MySQL.Async.fetchAll("SELECT hunger, thirst FROM users WHERE identifier=@id LIMIT 1",
    {["@id"]=id},
    function(r)
      if r and r[1] then
        cb({ hunger=tonumber(r[1].hunger) or 100, thirst=tonumber(r[1].thirst) or 100 })
      else
        cb(nil)
      end
    end
  )
end

local function applyNeedsDelta(identifier, dh, dt)
  dh = tonumber(dh) or 0
  dt = tonumber(dt) or 0
  if dh == 0 and dt == 0 then return end
  MySQL.Async.execute([[
    UPDATE users
    SET hunger = GREATEST(0, LEAST(100, hunger + @dh)),
        thirst = GREATEST(0, LEAST(100, thirst + @dt))
    WHERE identifier=@id
  ]], {["@dh"]=dh, ["@dt"]=dt, ["@id"]=identifier})
end

-- Choisit la zone la pire pour bleed/fracture (hardcore auto)
local function getWorstPartBy(st, key)
  local worstName, worstVal = nil, -1
  for name, p in pairs(st.parts) do
    local v = tonumber(p[key] or 0) or 0
    if v > worstVal then
      worstVal = v
      worstName = name
    end
  end
  return worstName, worstVal
end

-- Med use (items DB -> Warni.Meds cache)
RegisterNetEvent("warni:med:useItem", function(itemName)
  local src = source
  local med = Warni.Meds and Warni.Meds[itemName]
  if not med then
    TriggerClientEvent("Warni:notify", src, "Cet item n'est pas un médicament.")
    return
  end

  -- cooldown anti spam
  local t = GetGameTimer()
  LastMed[src] = LastMed[src] or {}
  local nextOk = LastMed[src][itemName] or 0
  if t < nextOk then return end
  LastMed[src][itemName] = t + ((med.cooldown or 5) * 1000)

  -- assure injury state (doit exister dans ton medical.lua)
  Inj[src] = Inj[src] or defaultInjury()
  local st = Inj[src]
  st.meds = st.meds or { active={}, doses={} }

  getNeeds(src, function(needs)
    if not needs then return end

    -- HARDCORE: si faim/soif trop bas => efficacité réduite + risques augmentent
    local minNeeds = tonumber(med.minNeeds or 0) or 0
    local weakBody = (needs.hunger < minNeeds) or (needs.thirst < minNeeds)

    -- fenêtre overdose 10 minutes
    st.meds.doses[itemName] = st.meds.doses[itemName] or {count=0, windowUntil=0}
    local d = st.meds.doses[itemName]
    local nowS = os.time()
    if nowS > (d.windowUntil or 0) then
      d.count = 0
      d.windowUntil = nowS + 600
    end
    d.count = (d.count or 0) + 1

    local e = med.effects or {}

    -- Efficacité: 100% normal, 50% si corps faible
    local effMult = weakBody and 0.5 or 1.0

    -- Applique pain/shock (mask, pas de heal)
    if e.pain then
      st.pain = clamp((st.pain or 0) + (tonumber(e.pain) * effMult), 0, 100)
    end
    if e.shock then
      st.shock = clamp((st.shock or 0) + (tonumber(e.shock) * effMult), 0, 100)
    end

    -- Bandage hardcore: réduit bleed sur la zone la plus grave (pas magique)
    if e.bleed then
      local partName = getWorstPartBy(st, "bleed")
      if partName then
        local p = st.parts[partName]
        p.bleed = clamp((p.bleed or 0) + tonumber(e.bleed), 0, 5)
        if p.bleed == 0 then p.bleedType = "none" end
      end
    end

    -- Attelle hardcore: réduit fracture d’un cran sur la pire zone (ne remet pas à neuf)
    if e.fracture then
      local partName = getWorstPartBy(st, "fracture")
      if partName then
        local p = st.parts[partName]
        p.fracture = clamp((p.fracture or 0) + tonumber(e.fracture), 0, 2)
      end
    end

    -- hunger/thirst DB
    local identifier = getId(src)
    if identifier then
      applyNeedsDelta(identifier, tonumber(e.hunger) or 0, tonumber(e.thirst) or 0)
    end

    -- Actif (durée)
    st.meds.active[itemName] = nowS + (med.duration or 60)

    -- HARDCORE: overdose
    if med.overdose and med.overdose > 0 and d.count > med.overdose then
      st.shock = clamp((st.shock or 0) + 20, 0, 100)
      st.pain  = clamp((st.pain  or 0) + 10, 0, 100)
      TriggerClientEvent("Warni:notify", src, "Surdosage: malaise violent…")
      TriggerClientEvent("warni:medical:ko", src, 18)
    end

    -- HARDCORE: KO risk augmenté si corps faible
    local koRisk = tonumber(med.koRisk or 0) or 0
    if weakBody then koRisk = koRisk + 0.10 end
    if koRisk > 0 and math.random() < koRisk then
      TriggerClientEvent("Warni:notify", src, "Malaise… respiration lourde…")
      TriggerClientEvent("warni:medical:ko", src, 15)
    end

    -- Notif si inefficace
    if weakBody then
      TriggerClientEvent("Warni:notify", src, "Ton corps est trop faible: effet réduit.")
    else
      TriggerClientEvent("Warni:notify", src, ("Médicament utilisé: %s"):format(med.label))
    end

    push(src)
    save(src)
  end)
end)
