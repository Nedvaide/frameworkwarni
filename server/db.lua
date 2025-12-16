Warni = Warni or {}
Warni.DB = Warni.DB or {}

-- Wrappers mysql-async
function Warni.DB.fetchAll(query, params, cb)
  MySQL.Async.fetchAll(query, params or {}, cb)
end

function Warni.DB.fetchScalar(query, params, cb)
  MySQL.Async.fetchScalar(query, params or {}, cb)
end

function Warni.DB.execute(query, params, cb)
  MySQL.Async.execute(query, params or {}, cb or function() end)
end
