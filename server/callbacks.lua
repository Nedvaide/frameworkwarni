Warni = Warni or {}
Warni.ServerCallbacks = Warni.ServerCallbacks or {}

RegisterNetEvent('warni:server:triggerCallback', function(name, requestId, ...)
  local src = source
  local fn = Warni.ServerCallbacks[name]
  if not fn then
    TriggerClientEvent('warni:client:callbackResult', src, requestId, false, "Callback not found: "..tostring(name))
    return
  end

  fn(src, function(ok, data)
    TriggerClientEvent('warni:client:callbackResult', src, requestId, ok, data)
  end, ...)
end)

function Warni.RegisterCallback(name, fn)
  Warni.ServerCallbacks[name] = fn
end

exports('RegisterCallback', function(name, fn)
  Warni.RegisterCallback(name, fn)
end)
