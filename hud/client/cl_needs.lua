local lastState = nil

local function getState(ped)
  if IsPedSwimming(ped) then return "swim" end
  if IsPedRunning(ped) or IsPedSprinting(ped) then return "run" end
  return "idle"
end

CreateThread(function()
  while true do
    Wait(Config.ActivityTickMs)

    local ped = PlayerPedId()
    local state = getState(ped)

    -- si l'état n'a pas changé, inutile de renvoyer au serveur
    if state ~= lastState then
      lastState = state

      if state == "swim" then
        TriggerServerEvent("warni:modifyNeeds", Config.Swim.dHunger, Config.Swim.dThirst)
      elseif state == "run" then
        TriggerServerEvent("warni:modifyNeeds", Config.Run.dHunger, Config.Run.dThirst)
      else
        if Config.Idle.dHunger ~= 0 or Config.Idle.dThirst ~= 0 then
          TriggerServerEvent("warni:modifyNeeds", Config.Idle.dHunger, Config.Idle.dThirst)
        end
      end
    end
  end
end)
