-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {type = "auxiliary", defaultOrder = 0}

local rpmToAV = 0.104719755
local stoppedSpeed = 0.5 -- m/s
local exitSpeed = 10 / 3.6 -- m/s
local releaseWindow = 1 -- s to complete the pedal handoff
local timeBelowLimit, timeStopped = 0, 0
local engine, presets, electricsName
local previousTorqueLimit
local presetIndex = 1
local allowed = false
local state = "off"
local handbrakeThreshold
local idleThrottle, idleCutProbability, baseIdleAV
local firingAngle, skipFiring, skipInjection, firingLimit

local function handbrakeActive()
  local input = electrics.values.parkingbrake_input or 0
  return input > 0 and input >= handbrakeThreshold
end

local function resetCycle()
  firingAngle = 0
  engine.launchIdleRPM = nil
end

-- cutIgnition would signal a gearbox cut to the exhaust.
local function setLaunchIgnition(cut)
  if cut then
    firingLimit = firingLimit or engine.maxTorqueLimit
    engine.maxTorqueLimit = 0
  elseif firingLimit then
    engine.maxTorqueLimit = firingLimit
    firingLimit = nil
  end
  engine.launchIdleCut = cut
end

local function cycleIgnition(av, dt, demand)
  firingAngle = firingAngle - av * dt
  if firingAngle <= 0 then
    -- One firing opportunity every half revolution on a four-stroke inline four.
    firingAngle = firingAngle + math.pi
    local targetAV = engine.idleAV
    if demand > 0 then targetAV = targetAV + (engine.tempRevLimiterAV - targetAV) * demand end
    engine.launchIdleRPM = targetAV / rpmToAV
    -- Fuel cut above the target leaves no unburnt charge for the exhaust.
    skipInjection = av > targetAV
    skipFiring = skipInjection or (av >= baseIdleAV and math.random() < idleCutProbability * (1 - demand))
  end
  return skipFiring, skipInjection
end

local function applyLaunchIdle(av, throttle, dt, limited, limiterCut)
  local e = electrics.values
  local canCycle = e.gearIndex == 0 or (e.clutchRatio or 1) < 1
  local demand = engine.requestedThrottle
  local leaveIdle = state == "standby" and (demand > 0 or engine.revLimiterIgnitionCut)
  if leaveIdle or (not canCycle and state ~= "ready") or engine.ignitionCoef <= 0 or engine.isStalled or engine.isDisabled or not engine.hasFuel then
    resetCycle()
    setLaunchIgnition(false)
    return limited
  end
  -- Before the handbrake engages, skip firings at idle without adding throttle or launch heat.
  if state == "standby" then
    local cut = cycleIgnition(av, dt, 0)
    setLaunchIgnition(cut)
    return limited
  end
  if state == "ready" then
    setLaunchIgnition(limiterCut)
    return throttle
  end

  local cut, fuelCut = false, false
  if demand < 1 then
    cut, fuelCut = cycleIgnition(av, dt, math.max(demand, idleThrottle))
    throttle = math.max(throttle, idleThrottle)
  else
    resetCycle()
  end
  setLaunchIgnition(cut or limiterCut)
  if engine.launchIdleCut and not fuelCut and engine.ignitionCutTime <= 0 then
    engine.launchLateBurnTime = engine.launchLateBurnTime + dt
  end
  return throttle
end

local function showPresetMessage(key)
  local preset = presets[presetIndex]
  if not preset.torquePercent then key = key .. "RPM" end
  guihooks.message({txt = key, context = {preset = presetIndex, rpm = preset.rpm, torque = preset.torquePercent}}, 2, "vehicle.astral.launch")
end

local function updateSimpleControlButtons()
  local preset = presets[presetIndex]
  local label = string.format("LC %d  %d RPM", presetIndex, preset.rpm)
  if preset.torquePercent then label = label .. string.format("  TQ %d%%", preset.torquePercent) end
  extensions.ui_simplePowertrainControl.setButton(
    "astralLaunchPreset", label, "astral_launch_" .. presetIndex, state ~= "off" and "FF2701" or "343434", nil,
    "controller.getControllerSafe('launchControl').nextPreset()"
  )
end

local stockSounds, soundEngine
local function updateLaunchSounds(device, dt)
  -- Keep the stock mix and smoothing, but account for heat released after the power stroke.
  soundEngine.instantEngineLoad = math.max(device.instantEngineLoad, device.turbocharger.launchExhaustLoad or 0)
  stockSounds(soundEngine, dt)
end

local function setState(nextState)
  setLaunchIgnition(false)
  local selected = nextState ~= "off"
  local armed = nextState == "armed" or nextState == "ready"
  local wasArmed = state == "armed" or state == "ready"
  local preset = presets[presetIndex]
  local limitTorque = preset.torquePercent and (armed or nextState == "releasing" or nextState == "launching")
  if idleThrottle and armed and not wasArmed and engine.updateSounds then
    stockSounds = engine.updateSounds
    soundEngine = setmetatable({}, {__index = engine})
    engine.updateSounds = updateLaunchSounds
  elseif not armed and stockSounds then
    engine.updateSounds = stockSounds
    stockSounds, soundEngine = nil, nil
  end
  if armed and not wasArmed then
    if engine.resetProgressiveLimiter then engine:resetProgressiveLimiter() end
    engine:setTempRevLimiter(preset.rpm * rpmToAV)
  elseif wasArmed and not armed then
    if not preset.torquePercent and engine.tempRevLimiterAV < engine.revLimiterAV then
      engine.revLimiterActive = false
    end
    engine:resetTempRevLimiter()
  end
  if limitTorque and preset.torquePercent < 100 and not previousTorqueLimit then
    previousTorqueLimit = engine.maxTorqueLimit
    engine.maxTorqueLimit = math.min(previousTorqueLimit, engine.maxTorque * preset.torquePercent / 100)
  elseif not limitTorque and previousTorqueLimit then
    engine.maxTorqueLimit = previousTorqueLimit
    previousTorqueLimit = nil
  end
  state = nextState
  engine.astralLaunchIdle = idleThrottle and (state == "standby" or armed) and applyLaunchIdle or nil
  engine.launchLateBurnTime = state == "armed" and idleThrottle and 0 or nil
  resetCycle()
  timeBelowLimit, timeStopped = 0, 0
  electrics.values.launchState = state
  electrics.values.launchArmed = armed and 1 or 0
  electrics.values.launchActive = armed and 1 or 0
  electrics.values.launchTorqueActive = limitTorque and 1 or 0
  electrics.values.launchTargetRPM = selected and preset.rpm or 0
  electrics.values.launchTargetTorquePercent = preset.torquePercent and (selected and preset.torquePercent or 0)
  electrics.values[electricsName] = armed and 1 or 0
  updateSimpleControlButtons()
  if state == "armed" then
    showPresetMessage("vehicle.astral.launch.active")
  elseif state == "standby" then
    guihooks.message({txt = handbrakeThreshold == 0 and "vehicle.astral.launch.pullHandbrake" or "vehicle.astral.launch.standby", context = {preset = presetIndex, threshold = string.format("%g", handbrakeThreshold * 100)}}, 2, "vehicle.astral.launch")
  elseif state == "ready" then
    guihooks.message({txt = "vehicle.astral.launch.ready", context = {preset = presetIndex}}, 2, "vehicle.astral.launch")
  end
end

local function toggleLaunch()
  if state ~= "off" then
    setState("off")
    guihooks.message("vehicle.astral.launch.cancelled", 2, "vehicle.astral.launch")
    return
  end

  if not allowed or not engine then
    guihooks.message("vehicle.astral.launch.unavailable", 2, "vehicle.astral.launch")
    return
  end
  if math.abs(obj:getGroundSpeed()) > stoppedSpeed then
    guihooks.message("vehicle.astral.launch.stopVehicle", 2, "vehicle.astral.launch")
    return
  end

  setState(handbrakeActive() and "armed" or "standby")
end

local function selectPreset(index)
  if state ~= "off" then
    guihooks.message("vehicle.astral.launch.cancelToSelect", 2, "vehicle.astral.launch")
    return
  end
  local preset = presets[index]
  if not preset then return end
  presetIndex = index
  electrics.values.launchPreset = index
  updateSimpleControlButtons()
  controller.getControllerSafe("gauge").displayPopupMessage("launchPreset", nil, 1.6)
  showPresetMessage("vehicle.astral.launch.preset")
end

local function updateFixedStep(dt)
  if state == "off" then return end
  local speed = math.abs(obj:getGroundSpeed())
  if speed >= exitSpeed then
    setState("off")
    return
  end
  local handbrake = handbrakeActive()
  local stopped = speed <= stoppedSpeed
  if state == "ready" and not handbrake then
    if presets[presetIndex].torquePercent then
      setState(stopped and "releasing" or "launching")
    else
      setState("off")
    end
  elseif state == "releasing" then
    if handbrake then
      setState(stopped and "armed" or "off")
    elseif not stopped then
      setState("launching")
    else
      timeStopped = timeStopped + dt
      if timeStopped >= releaseWindow then setState("off") end
    end
  elseif state == "launching" then
    if stopped and handbrake then
      setState("armed")
    else
      timeStopped = stopped and timeStopped + dt or 0
      if timeStopped >= releaseWindow then setState("off") end
    end
  elseif not stopped then
    setState("off")
  elseif state == "standby" then
    if handbrake then setState("armed") end
  elseif not handbrake then
    setState("standby")
  elseif idleThrottle and engine.requestedThrottle < 1 then
    if state == "ready" then setState("armed") end
  elseif engine.outputAV1 >= engine.tempRevLimiterAV or (engine.revLimiterActive and engine.tempRevLimiterAV <= engine.revLimiterAV) then
    timeBelowLimit = 0
    if state ~= "ready" then setState("ready") end
  elseif state == "ready" then
    timeBelowLimit = timeBelowLimit + dt
    if timeBelowLimit >= releaseWindow then setState("armed") end
  end
end

local function setParameters(parameters)
  allowed = parameters.isAllowed
  if state ~= "off" and not allowed then
    setState("off")
  end
end

local function reset()
  previousTorqueLimit, firingLimit = nil, nil
  allowed = false
  setState("off")
  electrics.values.launchPreset = presetIndex
end

local function init(jbeamData)
  local release = v.data.variables and v.data.variables["$hbRelease"]
  handbrakeThreshold = release and release.val or 0.4
  engine = powertrain.getDevice(jbeamData.engineName or "mainEngine")
  electricsName = jbeamData.electricsName or "twoStep"
  presets = jbeamData.presets
  idleThrottle = jbeamData.cyclicIdleThrottle
  idleCutProbability = jbeamData.cyclicIdleCutProbability
  baseIdleAV = idleThrottle and engine.idleRPM * rpmToAV
  for _, preset in ipairs(presets) do
    if preset.torquePercent then preset.torquePercent = clamp(preset.torquePercent, 0, 100) end
  end
  presetIndex = 1
  reset()
end

local function serialize()
  return {presetIndex = presetIndex}
end

local function deserialize(data)
  if not data then return end
  if presets[data.presetIndex] then
    presetIndex = data.presetIndex
  elseif data.rpm then
    for i, preset in ipairs(presets) do
      if preset.rpm == data.rpm then
        presetIndex = i
        break
      end
    end
  end
  setState("off")
  electrics.values.launchPreset = presetIndex
end

M.init = init
M.reset = reset
M.updateFixedStep = updateFixedStep
M.setParameters = setParameters
M.toggleLaunch = toggleLaunch
M.nextPreset = function() selectPreset(presetIndex % #presets + 1) end
M.previousPreset = function() selectPreset((presetIndex - 2) % #presets + 1) end
M.selectPreset = selectPreset
M.updateSimpleControlButtons = updateSimpleControlButtons
M.serialize = serialize
M.deserialize = deserialize

return M
