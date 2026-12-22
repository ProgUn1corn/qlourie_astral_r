local M = {}
local sampleVersion = 12
local run
local lastStatus = "Idle"
local avToRPM, psiToBar = 30 / math.pi, 0.06894757293178
local header = "time_s,segment,gear,engine_map,als,launch,split_active,ignition_cut,engine_rpm,turbo_rpm,turbo_target_rpm,"
  .. "throttle_input,brake_input,requested_throttle,throttle_plate,throttle_area,ambient_abs_bar,throttle_inlet_abs_bar,manifold_abs_bar,"
  .. "inlet_gauge_bar,manifold_gauge_bar,boost_target_bar,fi_applied,"
  .. "engine_load,exhaust_coef_before,exhaust_coef_used,wg_open,wg_feedback_bar,wg_map_weight,"
  .. "compressor_g_s,compressor_kw,turbine_nm,shaft_load_nm,friction_nm,"
  .. "throttle_target,throttle_actual,throttle_g_s,inlet_target_bar,manifold_target_bar,"
  .. "compressor_inlet_abs_bar,compressor_map_pr,compressor_map_efficiency,restrictor_limit_g_s,cylinder_g_s,"
  .. "compressor_reverse_g_s,compressor_min_g_s,compressor_max_g_s,windage_nm,throttle_base_area"
  .. ",als_state,als_active,als_weight,als_heat_request,als_heat_kw,als_fuel_kw,exhaust_est_k,fresh_air_g_s,wg_request"
  .. ",launch_state,launch_target_rpm,launch_torque_percent,rev_limiter_active,boost_trim_mbar"
  .. ",launch_preset,handbrake,clutch_ratio,combustion_torque_nm,als_air_ratio,fresh_air_enabled,turbo_version"
  .. ",surge_line_g_s,compressor_surge,als_air_transfer,launch_idle_rpm,launch_idle_cut,ground_speed_kmh,als_coef"
  .. ",solver_dt_s,manifold_peak_abs_bar"

local function line(...)
  local data = {}
  for i = 1, select("#", ...) do
    local x = select(i, ...)
    data[i] = type(x) == "number" and string.format("%.7g", x) or (x or "")
  end
  return table.concat(data, ",") .. "\n"
end

local function sample(r, dt, state, usedExhaust)
  local e, engine = electrics.values, r.engine
  local ambient = powertrain.currentEnvPressure
  local inlet, manifold = e.throttleInletPressurePa, e.manifoldPressurePa
  -- The engine passes its accumulator including the remainder carried into the next step.
  r.time = r.time + engine.fixedStepTime
  local row = line(r.time, r.segment, r.gearbox.gearIndex, e.engineMapNumber, e.engineMapALS,
    (e.launchActive == 1 or e.launchActive == true) and 1 or 0, manifold and 1 or 0, state.ignitionCut and 1 or 0,
    engine.outputAV1 * avToRPM, engine.turbocharger.turboAV * avToRPM, state.targetRPM,
    e.throttle_input, e.brake_input, engine.requestedThrottle, engine.throttle, state.area, ambient * 1e-5,
    inlet and inlet * 1e-5, manifold and manifold * 1e-5,
    inlet and (inlet - ambient) * 1e-5, manifold and (manifold - ambient) * 1e-5,
    e.boostTargetPsi and e.boostTargetPsi * psiToBar, engine.forcedInductionCoef,
    engine.engineLoad, engine.exhaustFlowCoef, usedExhaust,
    state.opening, state.feedbackPa and state.feedbackPa * 1e-5, state.mapWeight,
    state.compressorFlow, state.compressorKW, state.turbine, state.drag, state.friction,
    state.plateTarget, state.plate, state.throttleFlow,
    state.inletTargetPa and state.inletTargetPa * 1e-5, state.manifoldTargetPa and state.manifoldTargetPa * 1e-5,
    manifold and state.compressorInPa * 1e-5, manifold and state.pressureRatio, manifold and state.compressorEta,
    manifold and state.restrictorFlow, manifold and state.engineFlow, manifold and state.reverseFlow,
    manifold and state.minFlow, manifold and state.maxFlow, manifold and state.windage, manifold and state.baseArea,
    e.alsState, (e.alsActive == true or e.alsActive == 1) and 1 or 0, state.alsWeight,
    state.heatDemand, state.heatW * 0.001, state.fuelW * 0.001, state.exhaustK, state.freshFlow, state.command,
    e.launchState, e.launchTargetRPM, e.launchTargetTorquePercent, engine.revLimiterActive and 1 or 0,
    e.boostTrimMbar, e.launchPreset, e.parkingbrake_input, e.clutchRatio, engine.combustionTorque,
    state.extraAirRatio + state.freshAirRatio, v.data.dynamicAntiLag.freshAirValve and 1 or 0, sampleVersion,
    state.surgeFlow, state.surging and 1 or 0, state.airTransfer and 1 or 0,
    engine.launchIdleRPM or 0, engine.launchIdleCut and 1 or 0, obj:getGroundSpeed() * 3.6, e.alsCoef,
    dt, state.manifoldPeakPa * 1e-5)
  assert(r.file:write(row))
  r.rows = r.rows + 1
  if r.rows % 100 == 0 then assert(r.file:flush()) end
end

function M.status()
  if not run then return lastStatus end
  return string.format("Recording %s (%d rows, %.2f s)", run.path, run.rows, run.time)
end

function M.stop()
  if run then
    local r = run
    run = nil
    r.turbo.setAstralSample(nil)
    local ok, err = r.file:close()
    lastStatus = string.format("%s: %s (%d rows, %.2f s)", ok and "Saved" or tostring(err), r.path, r.rows, r.time)
  end
  return M.status()
end

-- Capture the same fixed step as the rotor and intake, including the cut flag used by that step.
local function record(dt, state, usedExhaust)
  local ok, err = pcall(sample, run, dt, state, usedExhaust)
  if not ok then
    lastStatus = "Recording interrupted: " .. tostring(err) .. " / " .. M.stop()
    log("E", "astralTurboCsv", lastStatus)
    guihooks.message("Turbo CSV recording stopped. Check the console for details.", 8, "astralTurboCsv")
  end
end

local function reject(message)
  lastStatus = message
  log("W", "astralTurboCsv", message)
  guihooks.message(message, 8, "astralTurboCsv")
  return message
end

function M.start()
  if run then return M.status() end
  local engine = powertrain.getDevice("mainEngine")
  local turbo = engine and engine.turbocharger
  if not (turbo and turbo.setAstralSample) then
    return reject("Turbo CSV not started. Select a turboFlow configuration and reload the vehicle (Ctrl+R).")
  end
  if turbo.astralSampleVersion ~= sampleVersion then
    return reject("Turbo CSV version mismatch. Reload the vehicle (Ctrl+R), then start recording again.")
  end
  local config = tostring(v.config.partConfigFilename or ""):match("([^/\\]+)%.pc$") or v.data.model or "vehicle"
  local stem = "turbo_" .. config:gsub("[^%w_-]", "_") .. "_" .. os.date("%Y%m%d_%H%M%S") .. "_" .. obj:getID()
  local path, index = stem .. ".csv", 1
  while FS:fileExists(path) do index = index + 1; path = stem .. "_" .. index .. ".csv" end
  local file, err = io.open(path, "w")
  if not file then return tostring(err) end
  local ok, why = file:write(header .. "\n")
  if not ok then file:close(); return tostring(why) end
  run = {file = file, path = path, engine = engine, turbo = turbo, gearbox = powertrain.getDevice("gearbox"),
    rows = 0, time = 0, segment = 1}
  turbo.setAstralSample(record)
  return M.status()
end

function M.onReset()
  if run then run.segment = run.segment + 1 end
end

M.onExtensionUnloaded = M.stop
return M
