Warni = Warni or {}

function Warni.GetIdentifier(src)
  if not src then return nil end
  local ids = GetPlayerIdentifiers(src)
  if not ids then return nil end

  for _, v in ipairs(ids) do
    if v:sub(1,8) == "license:" then return v end
  end
  return ids[1]
end

exports('GetIdentifier', function(src)
  return Warni.GetIdentifier(src)
end)
