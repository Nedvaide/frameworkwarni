local playerData = { money=0, hunger=100, thirst=100 }

-- Utils
local function GetHealthPercent()
  local ped  = PlayerPedId()
  local h    = GetEntityHealth(ped)
  local hmax = GetEntityMaxHealth(ped)
  local base = 100
  if hmax <= base then return 0 end
  local pct = (h - base) / (hmax - base) * 100.0
  return math.max(0, math.min(100, math.floor(pct + 0.5)))
end

local lastZone = "Inconnu"
local lastZoneAt = 0
local function GetZoneLabelCached()
  local now = GetGameTimer()
  if now - lastZoneAt < 1500 then -- maj zone toutes les 1.5s
    return lastZone
  end
  lastZoneAt = now

  local ped = PlayerPedId()
  local c = GetEntityCoords(ped)
  local zh = GetNameOfZone(c.x, c.y, c.z)
  local label = GetLabelText(zh)
  if not label or label == "NULL" then label = "Inconnu" end
  lastZone = label
  return lastZone
end

-- Réception serveur
RegisterNetEvent('warni:updateHud')
AddEventHandler('warni:updateHud', function(data)
  if data.money  ~= nil then playerData.money  = data.money  end
  if data.hunger ~= nil then playerData.hunger = data.hunger end
  if data.thirst ~= nil then playerData.thirst = data.thirst end
  -- (si tu ajoutes bank/job plus tard, tu les mets ici)
end)

-- Afficher HUD
CreateThread(function()
  SetNuiFocus(false, false)
  SendNUIMessage({ action = "show" })
end)

-- Diff-check avant envoi NUI
local lastSent = {
  money=nil, hunger=nil, thirst=nil, health=nil, zone=nil
}

CreateThread(function()
  while true do
    Wait(Config.NUIUpdateMs)

    local health = GetHealthPercent()
    local zone   = GetZoneLabelCached()

    -- ne push à la NUI que si changement
    if lastSent.money  ~= playerData.money
    or lastSent.hunger ~= playerData.hunger
    or lastSent.thirst ~= playerData.thirst
    or lastSent.health ~= health
    or lastSent.zone   ~= zone then

      lastSent.money  = playerData.money
      lastSent.hunger = playerData.hunger
      lastSent.thirst = playerData.thirst
      lastSent.health = health
      lastSent.zone   = zone

      SendNUIMessage({
        action = "updateHud",
        money  = playerData.money,
        hunger = playerData.hunger,
        thirst = playerData.thirst,
        health = health,
        zone   = zone
      })
    end
  end
end)

-- Pull serveur régulier (tu peux monter à 5-10s sans problème)
CreateThread(function()
  while true do
    Wait(Config.PullNeedsMs)
    TriggerServerEvent('warni:getPlayerNeeds')
  end
end)
