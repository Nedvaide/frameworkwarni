local didSpawn = false
local fallbackDelayMs = 10000
local DEFAULT_SPAWN = Config.DefaultSpawn

AddEventHandler('onClientMapStart', function()
  CreateThread(function()
    if exports.spawnmanager and exports.spawnmanager.setAutoSpawn then
      exports.spawnmanager:setAutoSpawn(false)
      exports.spawnmanager:forceRespawn()
    end
  end)
end)

local function finalizeSpawnAt(x, y, z, h)
  local ped = PlayerPedId()
  local gz = z
  local ok, safeZ = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, z + 500.0, false)
  if ok then gz = safeZ + 1.0 else gz = z + 1.0 end
  RequestCollisionAtCoord(x + 0.0, y + 0.0, gz)

  SetEntityCoordsNoOffset(ped, x + 0.0, y + 0.0, gz, false, false, false)
  SetEntityHeading(ped, h or 0.0)

  local tmax = GetGameTimer() + 3000
  while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < tmax do Wait(0) end

  NetworkResurrectLocalPlayer(x + 0.0, y + 0.0, gz, h or 0.0, true, true, false)
  ClearPedTasksImmediately(ped)

  SetEntityVisible(ped, true, false)
  NetworkSetEntityInvisibleToNetwork(ped, false)
  SetEntityInvincible(ped, false)
  FreezeEntityPosition(ped, false)

  if not IsScreenFadedIn() then DoScreenFadeIn(400) end
end

local function spawnWithData(pos, bodytype)
  if didSpawn then return end
  didSpawn = true

  if not IsScreenFadedOut() then DoScreenFadeOut(300) end
  while not IsScreenFadedOut() do Wait(0) end

  local model = `mp_m_freemode_01`
  RequestModel(model)
  while not HasModelLoaded(model) do Wait(0) end
  SetPlayerModel(PlayerId(), model)
  SetModelAsNoLongerNeeded(model)

  local ped = PlayerPedId()
  SetPedDefaultComponentVariation(ped)

  -- Ici tu pourras brancher plus tard: exports['warni-bodytypes']:Apply(bodytype)
  finalizeSpawnAt(pos.x, pos.y, pos.z, pos.h)

  CreateThread(function()
    while true do
      Wait(15000)
      if NetworkIsPlayerActive(PlayerId()) then
        local p = PlayerPedId()
        local c = GetEntityCoords(p)
        local hd = GetEntityHeading(p)
        TriggerServerEvent('warni:server:savePos', c.x+0.0, c.y+0.0, c.z+0.0, hd+0.0)
      end
    end
  end)
end

CreateThread(function()
  if ShutdownLoadingScreen then pcall(ShutdownLoadingScreen) end
  if ShutdownLoadingScreenNui then pcall(ShutdownLoadingScreenNui) end
  while not NetworkIsSessionStarted() do Wait(0) end

  local got = false
  exports['warni-spawn']:GetSpawnData(PlayerId(), function(ok, pos, bodytype) end) -- (ne marche pas en client)
end)

-- On fait via callback warni-core (simple)
CreateThread(function()
  local deadline = GetGameTimer() + fallbackDelayMs
  local spawned = false

  -- callback serveur
  exports['warni-core']:TriggerServerCallback('warni:spawn:getData', function(ok, data)
    if ok and data and data.pos then
      spawnWithData(data.pos, data.bodytype or 0)
      spawned = true
    end
  end)

  while not spawned and GetGameTimer() < deadline do Wait(0) end
  if not spawned then
    spawnWithData(DEFAULT_SPAWN, 0)
  end
end)
