Warni = Warni or {}
Warni.Players = Warni.Players or {}

local function ensureUserRow(identifier, cb)
  Warni.DB.fetchAll('SELECT * FROM users WHERE identifier=@id LIMIT 1', {["@id"]=identifier}, function(r)
    if r and r[1] then
      cb(r[1], false)
      return
    end

    local s = Config.DefaultSpawn
    Warni.DB.execute([[
      INSERT INTO users (identifier, money, bank, job, x, y, z, heading, bodytype)
      VALUES (@id, @money, @bank, @job, @x, @y, @z, @h, @bodytype)
    ]], {
      ["@id"]=identifier,
      ["@money"]=Config.StartingMoney,
      ["@bank"]=Config.StartingBank,
      ["@job"]="unemployed",
      ["@x"]=s.x, ["@y"]=s.y, ["@z"]=s.z, ["@h"]=s.h,
      ["@bodytype"]=0
    }, function()
      Warni.DB.fetchAll('SELECT * FROM users WHERE identifier=@id LIMIT 1', {["@id"]=identifier}, function(r2)
        cb(r2 and r2[1] or nil, true)
      end)
    end)
  end)
end

function Warni.LoadPlayer(src, cb)
  local identifier = Warni.GetIdentifier(src)
  if not identifier then
    cb(false, "no_identifier")
    return
  end

  ensureUserRow(identifier, function(row)
    if not row then
      cb(false, "db_error")
      return
    end

    Warni.Players[src] = {
      src = src,
      identifier = identifier,
      money = tonumber(row.money) or 0,
      bank  = tonumber(row.bank)  or 0,
      job   = row.job or 'unemployed',
      pos   = {
        x = tonumber(row.x) or Config.DefaultSpawn.x,
        y = tonumber(row.y) or Config.DefaultSpawn.y,
        z = tonumber(row.z) or Config.DefaultSpawn.z,
        h = tonumber(row.heading) or Config.DefaultSpawn.h
      },
      bodytype = tonumber(row.bodytype) or 0,
    }

    cb(true, Warni.Players[src])
  end)
end

function Warni.GetPlayer(src) return Warni.Players[src] end

function Warni.SavePlayerPos(src, x,y,z,h)
  local p = Warni.Players[src]
  if not p then return end
  p.pos = {x=x,y=y,z=z,h=h}
  Warni.DB.execute('UPDATE users SET x=@x,y=@y,z=@z,heading=@h WHERE identifier=@id', {
    ["@x"]=x, ["@y"]=y, ["@z"]=z, ["@h"]=h, ["@id"]=p.identifier
  })
end

exports('GetPlayer', function(src) return Warni.GetPlayer(src) end)
exports('LoadPlayer', function(src, cb) return Warni.LoadPlayer(src, cb) end)
