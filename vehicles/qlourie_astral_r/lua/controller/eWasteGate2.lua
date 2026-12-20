-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary"}
local avToRPM = 30 / math.pi
local mbarToPsi = 0.0145037738
local engine, config, mapOffsetPsi, trimIndex
local firstDemand, firstArea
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

local function fullBoostPsi(launch)
  local e = electrics.values
  local rpm = engine.outputAV1 * avToRPM
  local target = (config.baseBoostPsi + mapOffsetPsi) * interpolate(config.fullThrottleBoostByRPM, rpm)
  if not launch and config.maxManifoldRatioByRPM then
    -- Reduced air density can move a low-flow operating point across the surge line.
    local ratio = interpolate(config.maxManifoldRatioByRPM, rpm)
    target = math.min(target, (ratio - 1) * powertrain.currentEnvPressure / paPerPsi)
  end
  local trim = config.boostTrimStepsMbar[trimIndex]
  target = math.max(0, target - (launch and 0 or trim * mbarToPsi))

  if not launch and target > config.freeRevBoostPsi then
    local engagement = e.gearIndex == 0 and 0 or (e.clutchRatio or 1)
    local rolling = linearScale(math.abs(obj:getGroundSpeed()), 0.5, 4, 0, 1)
    target = config.freeRevBoostPsi + (target - config.freeRevBoostPsi) * math.max(engagement, rolling)
  end

  e.boostTrimMbar = trim
  return target
end

-- Gauge pressure requests. At partial load allow vacuum behind the throttle.
local function pressureTargets(demand, openLoss, s)
  local ambient = powertrain.currentEnvPressure
  local full = fullBoostPsi(s.launchControl) * paPerPsi
  local fraction = interpolate(config.targetBoostCoef, demand)
  local boost = full * fraction
  local drop = (ambient + full) * openLoss * fraction
  local overrunAbs = config.partLoadPressureRatio * ambient
  local manifold = boost - (ambient - overrunAbs) * (1 - demand)
  if demand < firstDemand then
    -- Join the first load point by demand for MAP and by projected plate area for airflow.
    local extra = config.coastPressureRatio * ambient - overrunAbs
    manifold = manifold + extra * (1 - demand / firstDemand)
    local area = 1 - math.cos(demand * math.pi * 0.5)
    overrunAbs = overrunAbs + extra * (1 - area / firstArea)
  end
  local extra = s.extraAirRatio * ambient
  s.inletCeilingPa = full + (ambient + full) * openLoss
  return boost + drop, manifold + extra, drop, overrunAbs + extra
end

local function regulate(dt, inlet, manifold, demand, s)
  local ambient = powertrain.currentEnvPressure
  local inletTarget, manifoldTarget = s.inletTargetPa, s.manifoldTargetPa
  -- Favor the inlet sensor while excess pressure is trapped ahead of the throttle.
  local excessDrop = inlet - manifold - (inletTarget - manifoldTarget)
  local weight = linearScale(manifoldTarget, 0, 30000, 0, 1) * linearScale(excessDrop, 2000, 10000, 1, 0)
  local feedback = inlet + weight * (manifold - inlet) - ambient
  local target = inletTarget + weight * (manifoldTarget - inletTarget)
  local errorBar = (feedback - target) * 1e-5
  -- Two-step exhaust energy needs its own bypass feedforward. Do not carry its integral into first gear.
  local bypass = s.launch and config.launchBypassByRPM or config.bypassByRPM
  local base = interpolate(bypass, engine.outputAV1 * avToRPM) * demand
  local derivative = weight * (s.chargeRate or 0) * 1e-5
  local command = clamp(base + 1.1 * errorBar + 0.045 * derivative + integral, 0, 1)
  if s.alsWeight > 0 then
    -- Shaft control replaces boost tracking on overrun, with the full-load pressure as a ceiling.
    local relief = clamp(1.1 * (inlet - ambient - s.inletCeilingPa) * 1e-5, 0, 1)
    command = command + s.alsWeight * (relief - command)
  end
  if s.launch or manifoldTarget <= 0 or s.alsWeight > 0 then
    integral = 0
  elseif not s.ignitionCut then
    local travel = errorBar > 0 and 1 - command or command
    integral = integral + 6 * travel * errorBar * dt
  end
  electrics.values.boostTargetPsi = target / paPerPsi
  return command, feedback, weight
end

local function setParameters(parameters)
  mapOffsetPsi = parameters.mapOffsetPsi
end

local function changeBoostTrim(direction)
  trimIndex = clamp(trimIndex + direction, 1, #config.boostTrimStepsMbar)
  controller.getControllerSafe("gauge").displayPopupMessage("boost", nil, 1.6)
  guihooks.message(string.format("BOOST LEVEL: %d mbar", -config.boostTrimStepsMbar[trimIndex]), 2, "vehicle.boost.trim")
end

local function reset()
  engine = powertrain.getDevice("mainEngine")
  integral = 0
  engine.turbocharger.pressureTargets = pressureTargets
  engine.turbocharger.regulate = regulate
  engine.turbocharger.wastegateRate = config.wastegateRate
  electrics.values.boostTargetPsi = 0
  electrics.values.boostTargetTurboRPM = 0
  electrics.values.boostTrimMbar = config.boostTrimStepsMbar[trimIndex]
end

local function init(jbeamData)
  config = jbeamData
  firstDemand = config.targetBoostCoef[2][1]
  firstArea = 1 - math.cos(firstDemand * math.pi * 0.5)
  mapOffsetPsi, trimIndex = 0, 1
  reset()
end

M.init = init
M.reset = reset
M.setParameters = setParameters
M.changeBoostTrim = changeBoostTrim

return M
