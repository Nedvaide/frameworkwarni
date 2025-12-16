local PAY_INTERVAL = 45 * 60

CreateThread(function()
  while true do
    Wait(60 * 1000)
    local now = os.time()

    for _, srcStr in ipairs(GetPlayers()) do
      local src = tonumber(srcStr)
      local id = getId(src)
      if id then
        MySQL.Async.fetchAll("SELECT job, job_grade, last_salary FROM users WHERE identifier=@id LIMIT 1",
          {["@id"]=id},
          function(r)
            if not (r and r[1]) then return end

            local job = r[1].job or "unemployed"
            local grade = tonumber(r[1].job_grade) or 0
            local last = tonumber(r[1].last_salary) or 0

            local j = Warni.Jobs[job]
            local gr = j and j.grades and j.grades[grade]
            local salary = gr and (tonumber(gr.salary) or 0) or 0

            if salary > 0 and (now - last) >= PAY_INTERVAL then
              Warni.AddBank(src, salary) -- ou AddMoney selon ton choix :contentReference[oaicite:3]{index=3}
              MySQL.Async.execute("UPDATE users SET last_salary=@t WHERE identifier=@id",
                {["@t"]=now, ["@id"]=id})
              TriggerClientEvent("Warni:notify", src, ("Salaire: +%d$"):format(salary))
            end
          end)
      end
    end
  end
end)
