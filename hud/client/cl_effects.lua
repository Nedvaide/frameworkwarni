local Active = {}

RegisterNetEvent("warni:effect:start")
AddEventHandler("warni:effect:start", function(name, def)
    Active[name] = true
    if def.sprint then SetRunSprintMultiplierForPlayer(PlayerId(), def.sprint) end
    if def.noRagdoll then SetPedCanRagdoll(PlayerPedId(), false) end
    if def.painMask then AnimpostfxPlay("HeistLocate", 0, true) end
    if def.blur then TriggerScreenblurFadeIn(800) end
end)

RegisterNetEvent("warni:effect:stop")
AddEventHandler("warni:effect:stop", function(name)
    Active[name] = nil
    -- reset simple (si tu veux gérer plusieurs effets, on fera un merge propre)
    SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
    SetPedCanRagdoll(PlayerPedId(), true)
    AnimpostfxStop("HeistLocate")
    TriggerScreenblurFadeOut(800)
end)
