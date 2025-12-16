Warni = Warni or {}

-- Callback: récupérer la pos + infos utiles au spawn (bodytype etc.)
exports('GetSpawnData', function(src, cb)
  local p = exports['warni-core']:GetPlayer(src)
  if not p then
    exports['warni-core']:LoadPlayer(src, function(ok, p2)
      if not ok then cb(false) return end
      cb(true, p2.pos, p2.bodytype)
    end)
    return
  end
  cb(true, p.pos, p.bodytype)
end)

RegisterNetEvent('warni:server:savePos', function(x,y,z,h)
  local src = source
  if type(x)~='number' or type(y)~='number' or type(z)~='number' or type(h)~='number' then return end
  exports['warni-core']:GetPlayer(src) -- ensure loaded
  Warni.SavePlayerPos(src, x,y,z,h)
end)

exports['warni-core']:RegisterCallback('warni:spawn:getData', function(src, cb)
  local p = exports['warni-core']:GetPlayer(src)
  if not p then
    exports['warni-core']:LoadPlayer(src, function(ok, p2)
      if not ok then cb(false) return end
      cb(true, { pos=p2.pos, bodytype=p2.bodytype })
    end)
    return
  end
  cb(true, { pos=p.pos, bodytype=p.bodytype })
end)

