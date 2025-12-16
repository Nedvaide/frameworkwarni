Warni = Warni or {}
Warni.ClientCallbacks = Warni.ClientCallbacks or {}
local _reqId = 0

RegisterNetEvent('warni:client:callbackResult', function(requestId, ok, data)
  local cb = Warni.ClientCallbacks[requestId]
  if cb then
    Warni.ClientCallbacks[requestId] = nil
    cb(ok, data)
  end
end)

function Warni.TriggerServerCallback(name, cb, ...)
  _reqId = _reqId + 1
  Warni.ClientCallbacks[_reqId] = cb
  TriggerServerEvent('warni:server:triggerCallback', name, _reqId, ...)
end

exports('TriggerServerCallback', function(name, cb, ...)
  Warni.TriggerServerCallback(name, cb, ...)
end)
