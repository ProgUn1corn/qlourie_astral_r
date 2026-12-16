local M = {}
local run
local function row(event, releaseFields)
  local r, e = run, electrics.values
  local net = r.used - r.regen
  local perKm = r.metres > 0 and string.format("%.3f", net / (3.6 * r.metres)) or ""
  local ok, err = r.file:write(string.format(
    "%s,%.4f,%.5f,%.4f,%.4f,%.6f,%.6f,%.6f,%s,%d,%d,%d,%d,%.1f,%s\n",
    event, r.time, r.metres / 1000, 100 * r.startJ / r.capacity, 100 * r.lastJ / r.capacity,
    r.used / 3600000, r.regen / 3600000, net / 3600000, perKm,
    e.engineMapNumber or 0, e.astralHybridKitMap or 0, e.astralHybridRegenMap or 0,
    e.astralHybridBoostMap or 0, r.stageKJ, releaseFields or ",,,,,,,"))
  if ok then ok, err = r.file:flush() end
  if not ok then
    log("E", "astralHybridCsv", "Recording interrupted: " .. tostring(err))
    r.file:close()
    run = nil
  end
  return ok
end

local function finishRelease(r, reason)
  local a = r.allowance
  if not a then return true end
  r.allowance = nil
  local full = a.limitKJ * 1000 - a.usedJ < 1
  local result
  if full then result = "full"
  elseif reason ~= "closed" then result = "open_at_" .. reason
  elseif a.usedJ == 0 then result = "unused"
  else result = "partial" end
  return row("release", string.format("%d,%s,%.4f,%.3f,%.6f,%.6f,%s,%s",
    a.id, a.kind, a.fromTime, a.limitKJ, a.usedJ / 1000, (a.usedJ - a.beforeJ) / 1000,
    full and "1" or (reason == "closed" and "0" or ""), result))
end

local function observeRelease(r, starting)
  local id, kind, limitKJ, usedJ, remainingJ = r.hybrid.getReleaseTelemetry()
  if id ~= r.lastId then
    if not finishRelease(r, "closed") then return false end
    r.lastId = id
    if kind and (not starting or remainingJ > 0) then
      r.allowance = {id = id, kind = kind, limitKJ = limitKJ, fromTime = r.time,
        beforeJ = starting and usedJ or 0, usedJ = usedJ}
    end
  end
  if r.allowance then
    -- Kit off / mode changes can clear the controller's counter on the closing tick.
    r.allowance.usedJ = math.max(r.allowance.usedJ, usedJ)
    if remainingJ <= 0 then return finishRelease(r, "closed") end
  end
  return true
end

function M.status()
  return run and ("Recording " .. run.path) or "Idle"
end

function M.start()
  if run then return M.status() end
  local battery = energyStorage.getStorage("astralHybridBattery")
  if not battery or electrics.values.astralHybridFitted ~= 1 then return "Select the Rally1 hybrid vehicle first" end
  local hybrid = controller.getController("astralHybrid")
  if not hybrid or not hybrid.getReleaseTelemetry then return "Reload the vehicle to enable per-boost telemetry" end
  local stem = "hybrid_stage_" .. os.date("%Y%m%d_%H%M%S") .. "_" .. obj:getID()
  local path, index = stem .. ".csv", 1
  while FS:fileExists(path) do
    index = index + 1
    path = stem .. "_" .. index .. ".csv"
  end
  local file, err = io.open(path, "w")
  if not file then return tostring(err) end
  local ok
  ok, err = file:write("event,time_s,distance_km,start_soc_pct,soc_pct,discharged_kwh,recovered_kwh,net_used_kwh,net_wh_per_km,engine_map,kit_map,regen_map,boost_map,stage_budget_kj,allowance_id,release_kind,observed_from_s,limit_kj,deployed_kj,in_recording_kj,fully_used,result\n")
  if not ok then file:close(); return tostring(err) end
  local config = v.data.astralHybrid.releaseEnergy
  run = {hybrid = hybrid, battery = battery, capacity = battery.energyCapacity, startJ = battery.storedEnergy,
    lastJ = battery.storedEnergy, stageKJ = tableFromHeaderTable(config)[1].stageBoostBudgetKJ,
    used = 0, regen = 0, time = 0, metres = 0, nextRow = 1, file = file, path = path}
  if not row("start") then return "Could not write " .. path end
  observeRelease(run, true)
  enablePhysicsStepHook()
  return M.status()
end

function M.onPhysicsStep(dt)
  local r = run
  if not r then return end
  local energy = r.battery.storedEnergy
  local change = energy - r.lastJ
  if change > 0 then r.regen = r.regen + change else r.used = r.used - change end
  r.lastJ = energy
  r.time = r.time + dt
  r.metres = r.metres + obj:getVelocity():length() * dt
  if not observeRelease(r) then return end
  if r.time + 1e-8 >= r.nextRow then
    r.nextRow = math.floor(r.time + 1e-8) + 1
    row("sample")
  end
end

local function finish(event)
  local r = run
  if not r then return "Idle" end
  if not finishRelease(r, event) then return "Could not finish " .. r.path end
  if not row(event) then return "Could not finish " .. r.path end
  r.file:close()
  run = nil
  return "Saved " .. r.path
end

function M.stop() return finish("finish") end
function M.onReset() finish("reset") end
function M.onExtensionUnloaded() finish("unload") end
return M
