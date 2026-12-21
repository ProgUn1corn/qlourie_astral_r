-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary"}
local engine, config, setting
local baseInstant, baseSustained
local armed, elapsed
local names = {[0] = "Off", "Soft", "Medium", "Aggressive"}
local level = 0

-- Invert the surge line at the planned overrun flow. Only the ECU aim is limited.
local function surgeSpeed(map, flow)
  for i = 2, #map do
    local a, b = map[i - 1], map[i]
    if flow <= b[2] then return linearScale(flow, a[2], b[2], a[1], b[1]) end
  end
  return map[#map][1]
end

-- Called by the turbo at the same fixed step as the shaft and both air volumes.
local function request(dt, s, rpm, shaftRPM, pedal, demand, correctedPump, tempRatio, map)
  local e = electrics.values
  local running = engine.ignitionCoef > 0 and not engine.isStalled and not engine.isDisabled and engine.hasFuel
  local launch = running and (e.launchActive == 1 or e.launchActive == true)
  s.launchControl = running and e.launchTorqueActive == 1
  local moving = e.gearIndex ~= 0 and math.abs(obj:getGroundSpeed()) > 0.5
  local stage = running and not s.hot and setting and e.engineMapNumber ~= 1 and moving and not s.launchControl and e.launchState ~= "standby"
  local speed = config.startRPM and linearScale(rpm, config.startRPM, config.fullEffectRPM, 0, 1) or 0
  local weight, target, extra, heat = 0, 0, 0, 0
  if not stage or speed == 0 then
    armed, elapsed = false, 0
  elseif pedal >= config.armThrottle then
    armed, elapsed = true, 0
  elseif armed then
    elapsed = elapsed + dt
    armed = elapsed < config.timeoutSeconds
  end

  if armed then weight = speed * linearScale(math.max(pedal, demand), config.fullEffectThrottle, config.armThrottle, 1, 0) end
  if weight > 0 then
    extra = setting.extraAirRatio * weight
    local flow = correctedPump * (v.data.eWasteGate.coastPressureRatio + extra)
    target = math.min(setting.shaftRPM, surgeSpeed(map, flow / (1 + config.surgeMargin)) * tempRatio)
    heat = weight * clamp(config.heatFeedForward + (target - shaftRPM) / config.speedBandRPM, 0, 1)
  elseif launch and not s.hot and e.launchState == "ready" then
    -- The two-step leaves air available for late combustion even during torque cuts.
    heat = speed * pedal
  end
  -- Average late burns and fuelled spark cuts over the turbo step instead of sampling one cylinder.
  if engine.launchLateBurnTime and engine.launchLateBurnTime > 0 then
    if launch and not s.hot then heat = speed * math.min(engine.launchLateBurnTime / dt, 1) end
    engine.launchLateBurnTime = 0
  end
  if engine.stageLimiterCut or engine.ignitionCutTime > 0 then heat = 0 end

  s.allowTransfer = armed and pedal > config.fullEffectThrottle and not s.ignitionCut
  s.launch, s.alsWeight, s.heatDemand = launch, weight, heat
  s.extraAirRatio = config.freshAirValve and 0 or extra
  s.freshAirRatio = config.freshAirValve and extra or 0
  s.targetRPM = target
  e.stageAlsTargetRPM, e.boostTargetTurboRPM = s.targetRPM, s.targetRPM
  if s.hot then e.alsState = "hot"
  elseif launch then e.alsState = "launch"
  elseif weight > 0 then e.alsState = "overrun"
  elseif armed then e.alsState = "armed"
  else e.alsState = setting and "idle" or "off" end
end

local function apply(s, pumpingTorque)
  local intensity = s.heatFraction
  electrics.values.alsActive = intensity > 0
  -- Native antiLagCoef reduces engine braking. Only air passing through the cylinders does this.
  engine:setAntilagCoef(engine.engineBrakeTorque > 0 and pumpingTorque / engine.engineBrakeTorque or 0)
  if engine.instantAfterFireCoef > 0 then
    engine.instantAfterFireCoef = baseInstant * (1 + 19 * intensity)
  end
  engine.sustainedAfterFireCoef = baseSustained * (1 + 19 * intensity)
end

local function reset()
  armed, elapsed = false, 0
  engine.turbocharger.requestALS, engine.turbocharger.applyALS = request, apply
  engine:setAntilagCoef(0)
  engine.sustainedAfterFireCoef = baseSustained
  local e = electrics.values
  e.alsActive, e.alsState, e.stageAlsTargetRPM, e.boostTargetTurboRPM = false, "off", 0, 0
end

function M.init(data)
  config = data
  engine = powertrain.getDevice(data.controlledEngine or "mainEngine")
  local dataEngine = v.data[engine.name]
  baseInstant, baseSustained = dataEngine.instantAfterFireCoef or 0, dataEngine.sustainedAfterFireCoef or 0
  reset()
end

function M.displayState()
  guihooks.message("ALS: " .. names[level], 2, "vehicle.ALS.map")
end

function M.setParameters(parameters)
  level = parameters.ALS
  setting = config.levels[level]
  if not setting then armed, elapsed = false, 0 end
  M.displayState()
end

M.reset = reset
return M
