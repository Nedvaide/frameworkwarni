local function getId(src)
  -- prends ta logique license-first (comme ta version fusion) :contentReference[oaicite:1]{index=1}
  for _,v in ipairs(GetPlayerIdentifiers(src)) do
    if v:sub(1,8) == "license:" then return v end
  end
  return GetPlayerIdentifiers(src)[1]
end

function Warni.IsValidJob(job, grade)
  local j = Warni.Jobs[job]
  if not j or not j.enabled then return false end
  grade = tonumber(grade) or 0
  if not j.grades[grade] then return false end
  return true
end

function Warni.SetJob(src, job, grade, reason)
  grade = tonumber(grade) or 0
  if not Warni.IsValidJob(job, grade) then
    TriggerClientEvent("Warni:notify", src, "Job/grade invalide.")
    return false
  end

  local id = getId(src); if not id then return false end

  -- cooldown job change (10 min)
  MySQL.Async.fetchScalar("SELECT last_job_change FROM users WHERE identifier=@id", {["@id"]=id}, function(last)
    local now = os.time()
    last = tonumber(last) or 0
    if (now - last) < (10 * 60) then
      TriggerClientEvent("Warni:notify", src, "Tu dois attendre avant de rechanger de job.")
      return
    end

    MySQL.Async.execute([[
      UPDATE users SET job=@job, job_grade=@g, last_job_change=@t WHERE identifier=@id
    ]], {["@job"]=job, ["@g"]=grade, ["@t"]=now, ["@id"]=id})

    local j = Warni.Jobs[job]
    local gr = j.grades[grade]
    TriggerClientEvent("Warni:notify", src,
      ("Nouveau job: %s - %s"):format(j.label, gr.label))
  end)

  return true
end
