local LastMed = {} -- [src][medName] = nextAllowedMs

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
  -- clamp 0..100
  MySQL.Async.execute([[
    UPDATE users
    SET hunger = GREATEST(0, LEAST(100, hunger + @dh)),
        thirst = GREATEST(0, LEAST(100, thirst + @dt))
    WHERE identifier=@id
  ]], {["@dh"]=dh, ["@dt"]=dt, ["@id"]=identifier})
end

-- IMPORTANT: Inj[src] doit exister (ton état injuries hardcore)
-- Ici on suppose que tu as Inj[src] et ses champs pain/shock etc.
-- Si tu as nommé différemment, adapte.

RegisterNetEvent("warni:med:useItem", function(itemName)
  local src = source
  local med = Warni.Meds[itemName]
  if not med then
    TriggerClientEvent("Warni:notify", src, "Cet item n'est pas un médicament utilisable.")
    return
  end

  -- cooldown anti spam
  local t = GetGameTimer()
  LastMed[src] = LastMed[src] or {}
  local nextOk = LastMed[src][itemName] or 0
  if t < nextOk then return end
  LastMed[src][itemName] = t + (med.cooldown * 1000)

  getNeeds(src, function(needs)
    if not needs then return end
    if needs.hunger < med.minNeeds or needs.thirst < med.minNeeds then
      TriggerClientEvent("Warni:notify", src, ("Trop faible pour que %s agisse."):format(med.label))
      return
    end

    -- assure injury state
    Inj[src] = Inj[src] or defaultInjury()  -- <-- ton constructeur de state
    local st = Inj[src]

    -- doses / overdose (fenêtre 10 minutes)
    st.meds = st.meds or { active={}, doses={} }
    st.meds.doses[itemName] = st.meds.doses[itemName] or {count=0, windowUntil=0}
    local d = st.meds.doses[itemName]
    local nowS = os.time()
    if nowS > (d.windowUntil or 0) then
      d.count = 0
      d.windowUntil = nowS + 600
    end
    d.count = (d.count or 0) + 1

    -- appliquer effets “mask”
    local e = med.effects or {}

    if e.pain then  st.pain  = clamp((st.pain or 0) + tonumber(e.pain),  0, 100) end
    if e.shock then st.shock = clamp((st.shock or 0) + tonumber(e.shock), 0, 100) end

    -- hunger/thirst via DB
    local id = getId(src)
    applyNeedsDelta(id, tonumber(e.hunger) or 0, tonumber(e.thirst) or 0)

    -- activer durée (utile plus tard)
    st.meds.active[itemName] = nowS + (med.duration or 60)

    -- overdose
    if med.overdose and med.overdose > 0 and d.count > med.overdose then
      st.shock = clamp((st.shock or 0) + 15, 0, 100)
      TriggerClientEvent("Warni:notify", src, "Overdose: malaise…")
      TriggerClientEvent("warni:medical:ko", src, 12)
    end

    -- koRisk (ex morphine)
    if med.koRisk and med.koRisk > 0 and math.random() < med.koRisk then
      TriggerClientEvent("Warni:notify", src, "Respiration lourde…")
      TriggerClientEvent("warni:medical:ko", src, 18)
    end

    push(src)   -- renvoie st au client
    save(src)   -- persiste injury state

    TriggerClientEvent("Warni:notify", src, ("Tu as pris: %s"):format(med.label))
  end)
end)
