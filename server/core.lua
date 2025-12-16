Warni = Warni or {}
AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    local src = source
    local identifier = GetPlayerIdentifier(src, 0)

    deferrals.defer()
    deferrals.update("Vérification de votre profil...")

    -- SELECT
    MySQL.Async.fetchAll('SELECT * FROM users WHERE identifier = @identifier', {
        ['@identifier'] = identifier
    }, function(result)
        if result[1] then
            print(("Joueur existant : %s"):format(name))
        else
            print(("Nouveau joueur : %s"):format(name))
            -- INSERT
            MySQL.Async.execute('INSERT INTO users (identifier, money, bank, job) VALUES (@identifier, @money, @bank, @job)', {
                ['@identifier'] = identifier,
                ['@money'] = Config.StartingMoney,
                ['@bank'] = 5000,
                ['@job'] = 'unemployed'
            })
        end
        deferrals.done()
    end)
end)
