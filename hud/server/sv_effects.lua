local ActiveEffects = {}  -- [src] = { [name] = expireEpochMs }

local function nowMs() return math.floor(os.time() * 1000) end

RegisterNetEvent("warni:addEffect")
AddEventHandler("warni:addEffect", function(name)
  local src = source
  local def = Config.Effects[name]
  if not def then return end

  ActiveEffects[src] = ActiveEffects[src] or {}
  ActiveEffects[src][name] = nowMs() + def.dur * 1000

  TriggerClientEvent("warni:effect:start", src, name, def)
end)

-- expiration + post-effects
CreateThread(function()
  while true do
    Wait(2000)
    local t = nowMs()
    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      local list = ActiveEffects[src]
      if list then
        for name, exp in pairs(list) do
          if t >= exp then
            local def = Config.Effects[name]
            if def and def.post then
              local dh = tonumber(def.post.dHunger or 0) or 0
              local dt = tonumber(def.post.dThirst or 0) or 0
              TriggerClientEvent("warni:modifyNeeds", src, dh, dt) -- laisser le client? sinon:
              TriggerEvent("warni:modifyNeeds", dh, dt)            -- si tu veux direct serveur, adapte
            end
            list[name] = nil
            TriggerClientEvent("warni:effect:stop", src, name)
          end
        end
      end
    end
  end
end)
