-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary"}
local engine, config, setting
local armed, elapsed
local names = {[0] = "Off", "Soft", "Medium", "Aggressive"}
local level = 0

-- Called by the turbo at the same fixed step as the shaft and both air volumes.
local function request(dt, s, rpm, shaftRPM, pedal, demand, correctedPump, tempRatio, surgeSpeed, mapEndRPM)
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

  s.overrunHeatW, s.heatCap = 0, 0
  local shaftControl = not launch and setting and setting.overrunHeatW ~= nil
  if armed and correctedPump > 0 then
    local rpmWeight = shaftControl and 1 or speed
    local input = shaftControl and pedal or math.max(pedal, demand)
    weight = rpmWeight * linearScale(input, config.fullEffectThrottle, config.armThrottle, 1, 0)
  end
  local cut = engine.stageLimiterCut or engine.ignitionCutTime > 0
  s.alsAirWeight = weight
  if weight > 0 then
    local coast = v.data.eWasteGate.coastPressureRatio
    local flow = correctedPump / (1 + config.surgeMargin)
    target = math.min(setting.shaftRPM, surgeSpeed(flow * (coast + setting.extraAirRatio)) * tempRatio)
    if not cut then
      local maxHeat = not launch and setting.maxHeatCoef or 1
      local speedError = (target - shaftRPM) / config.speedBandRPM
      alsCoef = weight * clamp(speedError, 0, maxHeat)
      if shaftControl then
        local watts = setting.overrunHeatW
        if setting.overrunHeatW90kPa then
          watts = linearScale(powertrain.currentEnvPressure, 90000, 101325, setting.overrunHeatW90kPa, watts)
        end
        s.overrunHeatW = weight * watts
        s.heatCap = weight * maxHeat
      end
    end
    -- A spinning compressor still needs flow when the shaft no longer needs heat.
    local surgeAir = (s.correctedSurge or 0) / flow - coast
    local burnAir = shaftControl and alsCoef or alsCoef * setting.extraAirRatio
    if shaftControl then
      s.alsAirWeight = linearScale(shaftRPM, config.levels[1].shaftRPM, mapEndRPM, weight, 1)
    end
    extra = math.min(s.alsAirWeight * setting.extraAirRatio, math.max(surgeAir, burnAir))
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
  local throttleShare = not launch and config.throttleAirShare or 0
  local split = config.highSpeedAirShare
  if shaftControl and split then
    throttleShare = linearScale(shaftRPM, split[1], split[2], throttleShare, split[3])
  end
  s.freshAirRatio = config.freshAirValve and extra * (1 - throttleShare) or 0
  s.extraAirRatio = extra - s.freshAirRatio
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
