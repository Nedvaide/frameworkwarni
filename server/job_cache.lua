Warni = Warni or {}
Warni.Jobs = {}        -- Warni.Jobs[jobName] = {label,type,whitelist,enabled, grades={ [grade]={label,salary} } }

function Warni.LoadJobs(cb)
  Warni.Jobs = {}

  MySQL.Async.fetchAll("SELECT * FROM warni_jobs WHERE enabled=1", {}, function(jobs)
    if not jobs then jobs = {} end

    for _, j in ipairs(jobs) do
      Warni.Jobs[j.name] = {
        label = j.label,
        type = j.type,
        whitelist = (tonumber(j.whitelist) or 0) == 1,
        enabled = (tonumber(j.enabled) or 1) == 1,
        grades = {}
      }
    end

    MySQL.Async.fetchAll("SELECT * FROM warni_job_grades", {}, function(grades)
      if grades then
        for _, g in ipairs(grades) do
          if Warni.Jobs[g.job_name] then
            Warni.Jobs[g.job_name].grades[tonumber(g.grade)] = {
              label = g.label,
              salary = tonumber(g.salary) or 0
            }
          end
        end
      end

      print(("[Warni] Jobs chargés: %d"):format(#jobs))
      if cb then cb(true) end
    end)
  end)
end

AddEventHandler("onResourceStart", function(res)
  if res == GetCurrentResourceName() then
    Warni.LoadJobs()
  end
end)
