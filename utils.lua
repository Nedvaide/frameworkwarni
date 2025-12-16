-- Warni - Lock Some NPC Cars Randomly (On-Demand)

local lockStates = {}  -- [vehNetId] = true (locked) | false (unlocked)

local function isNpcVehicle(veh)
    if veh == 0 or not DoesEntityExist(veh) then return false end
    local driver = GetPedInVehicleSeat(veh, -1)
    if driver ~= 0 then
        return not IsPedAPlayer(driver)  -- conducteur PNJ
    end
    return true -- véhicule garé (sans driver)
end

-- Décide aléatoirement si ce véhicule est “protégé”
local function decideLockFor(veh)
    local net = VehToNet(veh)
    if lockStates[net] ~= nil then return lockStates[net] end
    -- 70% verrouillé (tu peux changer le %)
    local locked = (math.random(100) <= 70)
    lockStates[net] = locked
    return locked
end

-- Applique le lock uniquement pour le joueur local
local function applyLockForPlayer(veh, locked)
    if locked then
        SetVehicleDoorsLocked(veh, 2) -- locked
        SetVehicleDoorsLockedForPlayer(veh, PlayerId(), true)
    else
        SetVehicleDoorsLocked(veh, 1) -- unlocked
        SetVehicleDoorsLockedForPlayer(veh, PlayerId(), false)
    end
end

-- Seed RNG une fois
CreateThread(function()
    math.randomseed(GetGameTimer() ~- (PlayerId()*997))
end)

-- Empêche le carjacking + décide au moment d’entrer
CreateThread(function()
    while true do
        local ped = PlayerPedId()

        -- Empêche qu’on tire de force les PNJ de leur véhicule (optionnel)
        SetPedCanBeDraggedOut(ped, false)

        local trying = GetVehiclePedIsTryingToEnter(ped)
        if trying ~= 0 and DoesEntityExist(trying) then
            if isNpcVehicle(trying) then
                local locked = decideLockFor(trying)
                if locked then
                    -- Laisse l’anim poignée se jouer + refuse l’entrée
                    SetVehicleDoorsLocked(trying, 2)
                    SetVehicleDoorsLockedForPlayer(trying, PlayerId(), true)
                else
                    SetVehicleDoorsLocked(trying, 1)
                    SetVehicleDoorsLockedForPlayer(trying, PlayerId(), false)
                end
            else
                -- véhicules joueurs : ne pas bloquer
                SetVehicleDoorsLockedForPlayer(trying, PlayerId(), false)
            end
        end

        Wait(0)
    end
end)

-- Hygiène mémoire : nettoie les états des véhicules qui disparaissent
CreateThread(function()
    while true do
        for net, _ in pairs(lockStates) do
            local veh = NetToVeh(net)
            if veh == 0 or not DoesEntityExist(veh) then
                lockStates[net] = nil
            end
        end
        Wait(10000)
    end
end)
