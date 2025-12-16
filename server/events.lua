AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
  local src = source
  deferrals.defer()
  deferrals.update("Chargement du profil...")

  Warni.LoadPlayer(src, function(ok, playerOrErr)
    if not ok then
      deferrals.done("Erreur profil: "..tostring(playerOrErr))
      return
    end
    deferrals.done()
  end)
end)

AddEventHandler('playerDropped', function()
  local src = source
  Warni.Players[src] = nil
end)

RegisterNetEvent('warni:server:notify', function(msg)
  local src = source
  TriggerClientEvent('warni:client:notify', src, msg)
end)
