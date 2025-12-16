RegisterCommand('moneytest', function()
    TriggerServerEvent('Warni:addMoney', 500)
end)

RegisterNetEvent('Warni:notify', function(msg)
    SetNotificationTextEntry("STRING")
    AddTextComponentString(msg)
    DrawNotification(false, false)
end)
