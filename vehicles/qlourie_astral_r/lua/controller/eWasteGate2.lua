-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary"}
local avToRPM = 30 / math.pi
local engine, config, mapBoostPsi
local trimIndex, trimPa
local integral = 0
local paPerPsi = 6894.757293178

local function interpolate(points, input)
  for i = 2, #points do
    local upper = points[i]
    if input <= upper[1] then
      local lower = points[i - 1]
      return linearScale(input, lower[1], upper[1], lower[2], upper[2])
    end
  end
  return points[#points][2]
end

local function fullBoostPa(launch, ambient, rpm, tempRatio)
  local e = electrics.values
  local target = engine.turbocharger.getFullLoadBoostPa(rpm, ambient, mapBoostPsi)
  if not launch and config.maxManifoldRatioByRPM then
    -- At a given pressure ratio, corrected cylinder flow scales with RPM and sqrt(inlet temperature).
    local ratio = interpolate(config.maxManifoldRatioByRPM, rpm * tempRatio)
    target = math.min(target, (ratio - 1) * ambient)
  end
  target = math.max(0, target - (launch and 0 or trimPa))

  local freeRev = config.freeRevBoostPsi * paPerPsi
  if not launch and target > freeRev then
    local engagement = e.gearIndex == 0 and 0 or (e.clutchRatio or 1)
    local rolling = linearScale(math.abs(obj:getGroundSpeed()), 0.5, 4, 0, 1)
    target = freeRev + (target - freeRev) * math.max(engagement, rolling)
  end

  return target
end

-- Gauge pressure requests. At partial load allow vacuum behind the throttle.
local function pressureTargets(demand, openLoss, s, rpm, tempRatio)
  local ambient = powertrain.currentEnvPressure
  local full = fullBoostPa(s.launchControl, ambient, rpm, tempRatio)
  local fraction = interpolate(config.targetBoostCoef, demand)
  local boost = full * fraction
  local drop = (ambient + full) * openLoss * fraction
  local overrunAbs = config.coastPressureRatio * ambient
  local manifold = boost - (ambient - overrunAbs) * (1 - demand)
  local extra = s.extraAirRatio * ambient
  s.inletCeilingPa = full + (ambient + full) * openLoss
  return boost + drop, manifold + extra, overrunAbs + extra
end

local function regulate(dt, inlet, manifold, demand, s)
  local ambient = powertrain.currentEnvPressure
  local inletTarget, manifoldTarget = s.inletTargetPa, s.manifoldTargetPa
  -- The more the throttle isolates the manifold, the more we rely on inlet pressure.
  local weight = s.area or s.baseArea
  local feedback = inlet + weight * (manifold - inlet) - ambient
  local target = inletTarget + weight * (manifoldTarget - inletTarget)
  local errorBar = (feedback - target) * 1e-5
  -- Opening the gate also unloads the charge pipe when the throttle takes over.
  if config.maxManifoldPressurePa and inlet > ambient + s.inletCeilingPa then
    errorBar = math.max(errorBar, (inlet - ambient - s.inletCeilingPa) * 1e-5)
  end
  -- Two-step exhaust energy needs its own bypass feedforward. Do not carry its integral into first gear.
  local bypass = s.launch and config.launchBypassByRPM or config.bypassByRPM
  local base = interpolate(bypass, engine.outputAV1 * avToRPM) * demand
  local derivative = weight * (s.chargeRate or 0) * 1e-5
  local command = clamp(base + 1.1 * errorBar + 0.045 * derivative + integral, 0, 1)
  local airWeight = math.max(s.alsAirWeight, s.tipInWeight)
  if airWeight > 0 or s.gateLimit then
    -- Shaft control replaces boost tracking on overrun, with the full-load pressure as a ceiling.
    local relief = clamp(1.1 * (inlet - ambient - s.inletCeilingPa) * 1e-5, 0, 1)
    command = command + airWeight * (relief - command)
    -- Keep overboost relief available. Release control as soon as the requested opening fits.
    if s.gateLimit then
      local limit = math.max(s.gateLimit, relief)
      if command > limit then
        command = limit
      else
        s.gateLimit = nil
      end
    end
  end
  if s.launch or manifoldTarget <= 0 or s.alsWeight > 0 then
    integral = 0
  elseif not s.ignitionCut and not s.gateLimit then
    -- Avoid accumulating an opening request while the gate cannot follow it.
    local travel = errorBar > 0 and 1 - command or command
    integral = integral + 6 * travel * errorBar * dt
  end
  electrics.values.boostTargetPsi = target / paPerPsi
  return command, feedback, weight
end

local function setParameters(parameters)
  mapBoostPsi = parameters.mapBoostPsi
end

local function setBoostTrim(index)
  trimIndex = clamp(index, 1, #config.boostTrimStepsMbar)
  local trim = config.boostTrimStepsMbar[trimIndex]
  trimPa = trim * 100
  electrics.values.boostTrimMbar = trim
end

local function changeBoostTrim(direction)
  setBoostTrim(trimIndex + direction)
  controller.getControllerSafe("gauge").displayPopupMessage("boost", nil, 1.6)
  guihooks.message({txt = "vehicle.astral.boost.trim", context = {trim = -electrics.values.boostTrimMbar}}, 2, "vehicle.boost.trim")
end

local function reset()
  engine = powertrain.getDevice("mainEngine")
  integral = 0
  engine.turbocharger.pressureTargets = pressureTargets
  engine.turbocharger.regulate = regulate
  engine.turbocharger.wastegateRate = config.wastegateRate
  electrics.values.boostTargetPsi = 0
  setBoostTrim(trimIndex)
end

local function init(jbeamData)
  config = jbeamData
  mapBoostPsi, trimIndex = nil, 1
  reset()
end

M.init = init
M.reset = reset
M.setParameters = setParameters
M.changeBoostTrim = changeBoostTrim

return M
