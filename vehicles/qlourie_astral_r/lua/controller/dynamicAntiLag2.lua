-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary"}
local engine, config, setting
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
  local weight, target, extra, alsCoef = 0, 0, 0, 0
  if not stage or speed == 0 then
    armed, elapsed = false, 0
  elseif pedal >= config.armThrottle then
    armed, elapsed = true, 0
  elseif armed then
    elapsed = elapsed + dt
    armed = elapsed < config.timeoutSeconds
  end

  if armed and correctedPump > 0 then
    weight = speed * linearScale(math.max(pedal, demand), config.fullEffectThrottle, config.armThrottle, 1, 0)
  end
  local cut = engine.stageLimiterCut or engine.ignitionCutTime > 0
  if weight > 0 then
    local coast = v.data.eWasteGate.coastPressureRatio
    local flow = correctedPump / (1 + config.surgeMargin)
    target = math.min(setting.shaftRPM, surgeSpeed(map, flow * (coast + setting.extraAirRatio)) * tempRatio)
    if not cut then alsCoef = weight * clamp((target - shaftRPM) / config.speedBandRPM, 0, 1) end
    -- A spinning compressor still needs flow when the shaft no longer needs heat.
    local surgeAir = (s.correctedSurge or 0) / flow - coast
    extra = math.min(weight * setting.extraAirRatio, math.max(surgeAir, alsCoef * setting.extraAirRatio))
  end

  local heat = alsCoef
  local lateBurn = engine.launchLateBurnTime or 0
  if launch and not s.hot and not cut then
    if lateBurn > 0 then heat = speed * math.min(lateBurn / dt, 1)
    elseif e.launchState == "ready" then heat = speed * pedal end
  end
  if lateBurn > 0 then engine.launchLateBurnTime = 0 end

  s.allowTransfer = armed and pedal > config.fullEffectThrottle and not s.ignitionCut
  s.launch, s.alsWeight, s.heatDemand = launch, weight, heat
  e.alsCoef = alsCoef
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

local function reset()
  armed, elapsed = false, 0
  engine.turbocharger.requestALS = request
  engine:setAntilagCoef(0)
  local e = electrics.values
  e.alsCoef = 0
  e.alsActive, e.alsState, e.stageAlsTargetRPM, e.boostTargetTurboRPM = false, "off", 0, 0
end

function M.init(data)
  config = data
  engine = powertrain.getDevice(data.controlledEngine or "mainEngine")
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
