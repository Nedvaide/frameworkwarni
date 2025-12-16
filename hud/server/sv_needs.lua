Warni = Warni or {}

-- =====================================================
-- UTIL : Récupère les données joueur (depuis la table users)
-- =====================================================
function Warni.GetPlayerData(src, cb)
    local identifier = GetPlayerIdentifier(src, 0)
    if not identifier then
        cb(nil)
        return
    end

    MySQL.Async.fetchAll(
        'SELECT identifier, money, hunger, thirst FROM users WHERE identifier = @id LIMIT 1',
        {['@id'] = identifier},
        function(result)
            if result and result[1] then
                cb(result[1])
            else
                cb(nil)
            end
        end
    )
end

-- =====================================================
-- Buffers pour gérer les besoins
-- =====================================================
local NeedsBuffer = {}   -- [src] = { dh=0.0, dt=0.0, remH=0.0, remT=0.0 }
local LastModifyCall = {} -- rate-limit

local function ensureBuffer(src)
    if not NeedsBuffer[src] then
        NeedsBuffer[src] = { dh=0.0, dt=0.0, remH=0.0, remT=0.0 }
    end
    return NeedsBuffer[src]
end

-- =====================================================
-- Évènements
-- =====================================================

-- Client → demande ses besoins actuels
RegisterNetEvent('warni:getPlayerNeeds')
AddEventHandler('warni:getPlayerNeeds', function()
    local src = source
    Warni.GetPlayerData(src, function(pd)
        if pd then
            TriggerClientEvent('warni:updateHud', src, {
                money  = pd.money or 0,
                hunger = pd.hunger or 100,
                thirst = pd.thirst or 100
            })
        end
    end)
end)

-- Client → modifie ses besoins (consommation, sprint…)
RegisterNetEvent("warni:modifyNeeds")
AddEventHandler("warni:modifyNeeds", function(dHunger, dThirst)
    local src = source
    local t = GetGameTimer()
    if (LastModifyCall[src] or 0) + Config.ModifyNeedsRateMs > t then return end
    LastModifyCall[src] = t

    dHunger = math.max(-5.0, math.min(5.0, tonumber(dHunger) or 0))
    dThirst = math.max(-5.0, math.min(5.0, tonumber(dThirst) or 0))

    local buf = ensureBuffer(src)
    buf.dh = buf.dh + dHunger
    buf.dt = buf.dt + dThirst
end)

-- =====================================================
-- Thread : applique périodiquement les changements
-- =====================================================
CreateThread(function()
    while true do
        Wait(Config.ApplyEveryMs)

        for _, src in ipairs(GetPlayers()) do
            local s = tonumber(src)
            Warni.GetPlayerData(s, function(pd)
                if not (pd and pd.identifier) then return end
                local buf = ensureBuffer(s)

                local totalH = (Config.BaselinePerApply + buf.dh) + buf.remH
                local totalT = (Config.BaselinePerApply + buf.dt) + buf.remT

                local deltaHInt, deltaTInt = 0, 0
                if totalH <= -1 then
                    deltaHInt = math.floor(totalH)
                    buf.remH  = totalH - deltaHInt
                elseif totalH >= 1 then
                    deltaHInt = math.floor(totalH)
                    buf.remH  = totalH - deltaHInt
                else
                    buf.remH  = totalH
                end

                if totalT <= -1 then
                    deltaTInt = math.floor(totalT)
                    buf.remT  = totalT - deltaTInt
                elseif totalT >= 1 then
                    deltaTInt = math.floor(totalT)
                    buf.remT  = totalT - deltaTInt
                else
                    buf.remT  = totalT
                end

                buf.dh, buf.dt = 0.0, 0.0

                if deltaHInt ~= 0 or deltaTInt ~= 0 then
                    local newHunger = math.max(0, math.min(100, (pd.hunger or 100) + deltaHInt))
                    local newThirst = math.max(0, math.min(100, (pd.thirst or 100) + deltaTInt))

                    MySQL.Async.execute(
                      'UPDATE users SET hunger=@hunger, thirst=@thirst WHERE identifier=@identifier',
                      { ['@hunger']=newHunger, ['@thirst']=newThirst, ['@identifier']=pd.identifier }
                    )

                    -- renvoie au client son nouvel état
                    TriggerClientEvent('warni:updateHud', s, {
                        money  = pd.money or 0,
                        hunger = newHunger,
                        thirst = newThirst
                    })
                end
            end)
        end
    end
end)
