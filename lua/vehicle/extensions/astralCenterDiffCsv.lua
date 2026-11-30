local M = {}

local hz = 100
local avToRPM = 60 / (2 * math.pi)
local run

function M.start()
  if run then
    print("Already recording " .. run.path)
    return
  end

  local front = powertrain.getDevice("torsionReactorF")
  local rear = powertrain.getDevice("torsionReactorR")
  local center = powertrain.getDevice("transfercase")
  if not front or not rear or not center or front.parent ~= center or rear.parent ~= center then
    print("Recording needs torsionReactorF and torsionReactorR connected to the center transfercase.")
    return
  end

  local stem = "center_diff_" .. os.date("%Y%m%d_%H%M%S") .. "_" .. obj:getID()
  local path = stem .. ".csv"
  local suffix = 1
  while FS:fileExists(path) do
    suffix = suffix + 1
    path = stem .. "_" .. suffix .. ".csv"
  end
  local header = "time_s,speed_kmh,throttle_input,brake_input,throttle_output,brake_output,steering_input,handbrake_input,"
    .. "torsion_f_rpm,torsion_r_rpm,rear_front_ratio,sync_rear_front_ratio,rear_minus_front_center_rpm,"
    .. "center_input_nm,coupling_nm,coupling_limit_nm,"
    .. "thr_map,brake_map,thr_exponent,brake_exponent,thr_position,brake_position,steering_cut,target_phase,blended_gain,applied_preload_nm\n"
  if not writeFile(path, header) then
    print("Could not create " .. path)
    return
  end

  run = {path = path, front = front, rear = rear, center = center, elapsed = 0, nextTick = 1, rows = {}, count = 0}
  enablePhysicsStepHook()
  print("Recording center differential at " .. hz .. " Hz to " .. path)
end

function M.onPhysicsStep(dt)
  if not run then return end
  run.elapsed = run.elapsed + dt
  local tick = math.floor(run.elapsed * hz + 1e-8)
  if tick < run.nextTick then return end
  run.nextTick = tick + 1

  local front, rear, center = run.front, run.rear, run.center
  local frontRPM = front.outputAV1 * avToRPM
  local rearRPM = rear.outputAV1 * avToRPM
  -- Each reactor input is on the center side of its output gearing.
  local centerDeltaRPM = rearRPM * rear.gearRatio - frontRPM * front.gearRatio
  local ratio = math.abs(frontRPM) >= 1 and string.format("%.6f", rearRPM / frontRPM) or ""
  local torques = ",,"
  if center.mode == "lsd" then
    local transferred = math.abs(center.outputTorque2 - center.inputTorque * center.diffTorqueSplitB)
    local capacity = math.min(center.lockTorque, center.maxDiffAngle ^ 2 * center.lockSpring)
    torques = string.format("%.2f,%.2f,%.2f", center.inputTorque, transferred, capacity)
  end

  local e = electrics.values
  local rotary = ",,,,,,,,,"
  if e.centerDiffMapTarget then
    rotary = string.format("%d,%d,%.6f,%.6f,%.5f,%.5f,%.5f,%s,%.5f,%.2f",
      e.centerDiffThrottleMap, e.centerDiffBrakeMap, e.centerDiffThrottleExponent, e.centerDiffBrakeExponent,
      e.centerDiffThrottlePosition, e.centerDiffBrakePosition, e.centerDiffSteeringCut,
      e.centerDiffMapTarget, e.centerDiffGain, center.lsdPreload)
  end
  run.count = run.count + 1
  run.rows[#run.rows + 1] = string.format("%.4f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%.3f,%s,%.6f,%.3f,%s,%s\n",
    run.elapsed, obj:getVelocity():length() * 3.6, e.throttle_input or 0, e.brake_input or 0,
    e.throttle or 0, e.brake or 0, e.steering_input or 0, e.parkingbrake_input or 0,
    frontRPM, rearRPM, ratio, front.gearRatio / rear.gearRatio, centerDeltaRPM, torques, rotary)
end

local function flushRows()
  if #run.rows == 0 then return true end
  local file, err = io.open(run.path, "a")
  if file then
    local _, writeErr = file:write(table.concat(run.rows))
    local _, closeErr = file:close()
    err = writeErr or closeErr
  end
  if err or not file then
    print("Recording interrupted: " .. run.path .. " (" .. tostring(err) .. ")")
    run = nil
    return false
  end
  run.rows = {}
  return true
end

function M.updateGFX()
  if run and #run.rows >= hz then flushRows() end
end

function M.stop()
  if not run or not flushRows() then return end
  print(string.format("Saved %d samples (%.3f s) to %s", run.count, run.elapsed, run.path))
  run = nil
end

M.onReset = M.stop
M.onExtensionUnloaded = M.stop

return M
