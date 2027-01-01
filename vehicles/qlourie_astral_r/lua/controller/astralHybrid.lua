-- Rally1 P3 hybrid. Torque is in rotor Nm, work in J, pack power positive on discharge.
local M = {type = "auxiliary"}
local sequential = require("controller/vehicleController/shiftLogic/sequentialGearbox")
local motor, battery, engine, clutch, gearbox
local motorLimits, roadMaps, regenInputs, energyCounters, releaseEnergy, stageLimits
local frontBrakeBarAtFullPedal
local handbrakeThreshold
local maxShaftPowerW
local stageMaps
local maps = {}
local validJ, budgetJ, deployedJ, releaseCount, startBoost, startUsed, forceNeedsLift
local wasStage, stageMapsLocked, dcPower, state, regenCounting
local kitLockRemaining = 0
local evClutchSource, savedStarterDisabled, restartTimer
local rpmPerAV = 30 / math.pi
local boostFadeRPM = 200
local roadStates = {"ice", "hybrid", "ev"}

local function stageMode()
  return (electrics.values.engineMapNumber or 1) > 1
end

local function highSOCBoostAvailable()
  return not forceNeedsLift and battery.remainingRatio >= stageLimits.stageMaxRegenSOC
end

local function releaseStatus()
  if not wasStage then return nil end
  if not stageMaps[maps.kit].kitEnabled or state == "off" or battery.storedEnergy <= 0 then return "off" end
  if dcPower > 0 and (state == "boost" or state == "start") then return state end
  if budgetJ > 0 or highSOCBoostAvailable() then return "ready" end
  return "wait"
end

local function publish()
  local e = electrics.values
  e.astralHybridFitted = motor and battery and 1 or 0
  if e.astralHybridFitted == 0 then return end
  e.astralHybridSOC = battery.remainingRatio
  e.astralHybridEnergyKWh = battery.storedEnergy / 3600000
  e.astralHybridCapacityKWh = battery.capacity
  e.astralHybridPowerKW = dcPower / 1000
  e.astralHybridState = state
  e.astralHybridDriveMode = wasStage and (stageMaps[maps.kit].kitEnabled and "hybrid" or "ice") or roadStates[maps.kit]
  e.astralHybridReleaseStatus = releaseStatus()
  e.astralHybridReleaseCount = releaseCount
  e.astralHybridKitLockSeconds = math.ceil(kitLockRemaining)
  e.astralHybridRegenCounting = regenCounting and dcPower < 0 and 1 or 0
  e.astralHybridValidRegenKJ = validJ / 1000
  e.astralHybridRegenTargetKJ = energyCounters.validRegenKJ
  e.astralHybridBudgetKJ = budgetJ / 1000
  e.astralHybridBudgetLimitKJ = startBoost and releaseEnergy.startBoostBudgetKJ or releaseEnergy.stageBoostBudgetKJ
  e.astralHybridDeployKJ = deployedJ / 1000
  e.astralHybridKitMap = maps.kit
  e.astralHybridRegenMap = maps.regen
  e.astralHybridBoostMap = maps.boost
end

local selectors = {
  {kind = "kit", label = "KIT", color = "BDC8CD"},
  {kind = "regen", label = "REG", color = "69D4F2"},
  {kind = "boost", label = "BST", color = "FFAB6C"},
}

function M.updateSimpleControlButtons()
  if not playerInfo.anyPlayerSeated or electrics.values.astralHybridFitted ~= 1 then return end
  for _, selector in ipairs(selectors) do
    local index = maps[selector.kind]
    local id = "astral_hybrid_" .. selector.kind
    extensions.ui_simplePowertrainControl.setButton(id, selector.label .. " " .. index,
      id .. "_" .. index, selector.color, nil,
      string.format("controller.getControllerSafe('astralHybrid').cycleMap('%s')", selector.kind))
  end
end

function M.setMap(kind, index)
  if not maps[kind] or type(index) ~= "number" or index < 1 or index > 3 or index % 1 ~= 0 then return end
  if maps[kind] == index then return end
  if stageMode() then
    if kind ~= "kit" and stageMapsLocked then return end
    if kind == "kit" then
      if stageMaps[index].kitEnabled and kitLockRemaining > 0 then return end
      if stageMapsLocked and stageMaps[maps.kit].kitEnabled and not stageMaps[index].kitEnabled then
        kitLockRemaining = stageLimits.stageKitDisableSeconds
      end
    end
  end
  maps[kind] = index
  publish()
  M.updateSimpleControlButtons()
  if electrics.values.astralHybridFitted == 1 then
    controller.getControllerSafe("gauge").displayPopupMessage(kind == "kit" and "hybridKit" or "hybridMaps", kind, 1.6)
  end
end

function M.changeMap(kind, direction)
  if maps[kind] then M.setMap(kind, clamp(maps[kind] + direction, 1, 3)) end
end

function M.cycleMap(kind)
  if maps[kind] then M.setMap(kind, maps[kind] % 3 + 1) end
end

-- The recorder reads these at physics rate. Keep the original allowance after it closes.
local allowanceId, allowanceKind, allowanceKJ = 0, nil, 0

function M.getReleaseTelemetry()
  return allowanceId, allowanceKind, allowanceKJ, deployedJ, budgetJ
end

local function grant(kJ, firstAcceleration)
  allowanceId = allowanceId + 1
  allowanceKind = firstAcceleration and "launch" or "stage"
  allowanceKJ = kJ
  budgetJ, deployedJ = kJ * 1000, 0
  startBoost = firstAcceleration
end

local function clearStage()
  validJ, budgetJ, deployedJ, releaseCount = 0, 0, 0, 0
  startBoost, startUsed, forceNeedsLift = false, false, false
  stageMapsLocked = false
end

local function stageEvents(e, released)
  if e.launchState == "launching" and not released and gearbox.gearIndex > 0 and not startUsed then
    grant(releaseEnergy.startBoostBudgetKJ, true)
    startUsed = true
  end
  if startBoost and released then startBoost, budgetJ = false, 0 end
  if budgetJ <= 0 and not released and highSOCBoostAvailable() then
    grant(releaseEnergy.stageBoostBudgetKJ, false)
  end
end

local function countRegen(joules)
  local before = validJ
  validJ = math.min(validJ + joules, energyCounters.validRegenKJ * 1000)
  if before < energyCounters.cancelBoostRegenKJ * 1000 and validJ >= energyCounters.cancelBoostRegenKJ * 1000 then
    budgetJ, startBoost = 0, false
  end
  if before < energyCounters.validRegenKJ * 1000 and validJ >= energyCounters.validRegenKJ * 1000 then
    grant(releaseEnergy.stageBoostBudgetKJ, false)
  end
end

local function countDeploy(joules)
  local before = deployedJ
  if before == 0 and joules > 0 then releaseCount = releaseCount + 1 end
  budgetJ = budgetJ - joules
  deployedJ = before + joules
  local resetJ = energyCounters.resetRegenDeployKJ * 1000
  if before <= resetJ and deployedJ > resetJ then validJ = 0 end
  if budgetJ < 1 then
    budgetJ, startBoost, forceNeedsLift = 0, false, true
  end
end

local function regenTorqueNm(speed, brake, stage, dt)
  local rpm = speed * rpmPerAV
  if rpm < 30 then return 0 end
  local wattsPerNm = speed * motorLimits.efficiency
  local torque = motorLimits.motorTorqueNm
  local maxKW = motorLimits.maxRegenKW
  if stage then
    local limitNm = math.min(torque, maxKW * 1000 / wattsPerNm)
    torque = math.min(regenInputs.stageLiftTorqueNm, limitNm)
    local availableNm = limitNm - torque
    local gain = regenInputs.stageBrakeGain * stageMaps[maps.regen].regenBrakeCoef
    if gain > 0 and availableNm > 0 then
      -- Apply the digressive curve only to the extra torque requested by the service brakes.
      local wheelBrakeNm = 0
      for _, wheel in pairs(wheels.wheels) do
        wheelBrakeNm = wheelBrakeNm + wheel.desiredMainBrakingTorque
      end
      local requestedNm = wheelBrakeNm / motor.rotorToWheelRatio * gain
      local ratio = requestedNm / availableNm
      torque = torque + requestedNm / math.sqrt(1 + ratio * ratio)
    end
  else
    maxKW = math.min(maxKW, roadMaps.roadCoastKW + (roadMaps.roadBrakeKW - roadMaps.roadCoastKW) * brake)
  end
  local fade = math.min(1, rpm / regenInputs.regenFadeMotorRPM)
  local ceiling = battery.energyCapacity * (stage and stageLimits.stageMaxRegenSOC or 1)
  local roomW = math.max(0, (ceiling - battery.storedEnergy) / dt)
  return math.min(torque * fade, math.min(maxKW * 1000, roomW) / wattsPerNm)
end

local function propel(av, dt, requestedNm, direction, stage, roadEV)
  local speed = math.abs(av)
  if battery.storedEnergy <= 0 or speed * rpmPerAV >= motorLimits.maxMotorRPM then return 0 end
  if not roadEV and av * direction < -1 then return 0 end
  local availableJ = stage and math.min(battery.storedEnergy, budgetJ) or battery.storedEnergy
  -- Cap Road EV discharge after pedal blending to preserve the zero-torque point.
  local powerLimitW = roadEV and av * direction > 0 and maxShaftPowerW * 0.5 or maxShaftPowerW
  local shaftLimitW = math.min(powerLimitW, availableJ * motorLimits.efficiency / dt)
  local torque = math.min(requestedNm, shaftLimitW / math.max(speed, 0.01)) * direction
  local shaftW = torque * av
  local driveW = math.max(0, shaftW)
  if roadEV and shaftW < 0 then
    -- Torque still points in the selected direction while the wheels roll against it.
    dcPower = -math.min(-shaftW * motorLimits.efficiency, math.min(roadMaps.roadBrakeKW, motorLimits.maxRegenKW) * 1000, (battery.energyCapacity - battery.storedEnergy) / dt)
  else
    dcPower = driveW / motorLimits.efficiency
  end
  battery:setStoredEnergy(clamp(battery.storedEnergy - dcPower * dt, 0, battery.energyCapacity))
  if stage then
    state = startBoost and "start" or "boost"
    countDeploy(dcPower * dt)
  end
  return torque
end

local function requestMotorTorque(av, dt)
  local e = electrics.values
  local stage = stageMode()
  if stage ~= wasStage then
    clearStage()
    wasStage = stage
    -- A Road selection cannot re-enable the kit on early return to Stage.
    if stage and kitLockRemaining > 0 and stageMaps[maps.kit].kitEnabled then
      maps.kit = 1
      publish()
      M.updateSimpleControlButtons()
    end
  end
  kitLockRemaining = math.max(0, kitLockRemaining - dt)
  local throttle, brake = e.throttle_input or 0, e.brake_input or 0
  if controller.mainController.isArcadeSwitched then throttle, brake = brake, throttle end
  dcPower, regenCounting = 0, false
  if stage then
    local released = throttle <= 0 or brake > 0
    if released then forceNeedsLift = false end
    if e.launchState == "launching" or math.abs(e.wheelspeed or 0) > 1 then stageMapsLocked = true end
    if not stageMaps[maps.kit].kitEnabled then
      if budgetJ > 0 and not released then forceNeedsLift = true end
      validJ, budgetJ, deployedJ = 0, 0, 0
      startBoost = false
      if e.launchState == "launching" then startUsed = true end
      state = "off"
      return 0
    end
    if e.launchState == "standby" or e.launchState == "armed" or e.launchState == "ready" or e.launchState == "releasing" then
      state = "standby"
      return 0
    end
    stageEvents(e, released)
    state = budgetJ > 0 and "ready" or "standby"
  else
    state = roadStates[maps.kit]
  end
  if (e.ignitionLevel or 0) < 2 then state = "off"; return 0 end
  local handbrake = e.parkingbrake_input or 0
  if (handbrake > 0 and handbrake >= handbrakeThreshold) or (e.parkingbrake or 0) > 0.05 then return 0 end
  if state == "ice" then return 0 end

  local speed = math.abs(av)
  local liftOffNm = regenTorqueNm(speed, brake, stage, dt)
  local gear = gearbox.gearIndex
  local direction = gear < 0 and -1 or 1
  local roadEV = state == "ev"
  local blendCoef = (stage or roadEV) and 1 or roadMaps.roadTorqueCoef
  local powerLimitNm = maxShaftPowerW / math.max(speed, 0.01)
  local blendNm = math.min(motorLimits.motorTorqueNm * blendCoef, powerLimitNm)
  local driveNm, regenNm = throttle * blendNm, (1 - throttle) * liftOffNm
  -- While rolling against the selected EV direction, both torques oppose the roll.
  local netNm = driveNm - regenNm
  if roadEV and av * direction < 0 and driveNm > 0 then netNm = driveNm + regenNm end
  -- Keep float pedal round-off at cancellation out of the Stage deployment counter.
  if math.abs(netNm) < 0.01 then return 0 end
  if netNm < 0 then
    local torque = av < 0 and -netNm or netNm
    dcPower, state = torque * av * motorLimits.efficiency, "regen"
    local joules = -dcPower * dt
    battery:setStoredEnergy(battery.storedEnergy + joules)
    -- These limits gate the Stage counter only. All recovered energy still charges the battery.
    if stage and throttle < 0.30 and brake * frontBrakeBarAtFullPedal > regenInputs.regenFrontBrakeBar then
      regenCounting = true
      countRegen(joules)
    end
    return torque
  end
  if not stage and not roadEV then return 0 end
  if stage then
    local limitAV = math.min(engine.revLimiterAV, engine.tempRevLimiterAV)
    local rpmToLimit = (limitAV - engine.outputAV1) * rpmPerAV
    if gear <= 0 or budgetJ <= 0 or engine.revLimiterActive or rpmToLimit <= 0 then return 0 end
    -- Scale only the positive pedal range, retaining the full-throttle torque and power limits.
    if not startBoost then
      local boostNm = math.min(motorLimits.motorTorqueNm * stageMaps[maps.boost].boostTorqueCoef, powerLimitNm)
      if boostNm == 0 then return 0 end
      netNm = netNm * (boostNm / blendNm)
    end
    -- Fade positive assist before the cut so the MGU cannot keep driving the crank through it.
    netNm = netNm * math.min(1, rpmToLimit / boostFadeRPM)
  end
  return propel(av, dt, netNm, direction, stage, roadEV)
end

local function updateEngine(dt)
  -- Only the EV selection owns the clutch input. Keep ignition and all vehicle electronics live.
  local on = (electrics.values.ignitionLevel or 0) >= 2
  if not stageMode() and roadStates[maps.kit] == "ev" then
    if not evClutchSource then
      evClutchSource, savedStarterDisabled = clutch.electricsClutchRatioName, engine.starterDisabled
      clutch.electricsClutchRatioName = "astralHybridClutch"
      electrics.values.astralHybridClutch = 0
      restartTimer = 0
    end
    engine.starterDisabled = true
    -- Realistic shifting otherwise asks the driver to restart the intentionally stopped ICE.
    if sequential.timer then sequential.timer.stalledEngineMessageTimer = 2 end
    if engine.ignitionCoef ~= 0 or engine.starterEngagedCoef ~= 0 then engine:setIgnition(0) end
  elseif evClutchSource then
    clutch.electricsClutchRatioName, evClutchSource = evClutchSource, nil
    if not engine.isDisabled then engine.starterDisabled = savedStarterDisabled end
    if on and not engine.starterDisabled and not engine.isDisabled then
      engine:setIgnition(1)
      if engine.outputAV1 < engine.idleAV * 0.7 then
        engine:activateStarter()
        restartTimer = 2
      end
    end
  elseif restartTimer > 0 then
    restartTimer = math.max(0, restartTimer - dt)
    if not on or engine.outputAV1 > engine.starterMaxAV * 1.1 or restartTimer == 0 then
      if engine.starterEngagedCoef > 0 then engine:deactivateStarter() end
      restartTimer = 0
    end
  end
end

function M.updateGFX(dt)
  if not motor or not battery then return end
  updateEngine(dt)
  if motor.isBroken or motor.isPhysicallyDisconnected then dcPower, state = 0, "off" end
  publish()
end

local function connect()
  local release = v.data.variables and v.data.variables["$hbRelease"]
  handbrakeThreshold = release and release.val or 0.4
  frontBrakeBarAtFullPedal = require("astralBrakePressure")(v.data)
  motor, battery = powertrain.getDevice("hybridMotor"), energyStorage.getStorage("astralHybridBattery")
  engine, gearbox, clutch = powertrain.getDevice("mainEngine"), powertrain.getDevice("gearbox"), powertrain.getDevice("clutch")
  if not motor or not battery or not engine or not gearbox or not clutch then
    motor = nil
    log("E", "astralHybrid", "Rally1 hybrid requires the MGU, battery, engine, gearbox and clutch")
    publish()
    return
  end
  -- Test Equipment is also available on cars without the rear driveline.
  if not motor.isPropulsed or #powertrain.getChildWheels(motor) == 0 then
    motor.requestMotorTorque = nil
    motor = nil
    publish()
    return
  end
  -- A soft reset reuses the native device. Restore its normal clutch input first.
  if evClutchSource then clutch.electricsClutchRatioName = evClutchSource end
  evClutchSource, restartTimer = nil, 0
  kitLockRemaining = 0
  clearStage()
  dcPower, state, wasStage = 0, "standby", stageMode()
  motor.requestMotorTorque = requestMotorTorque
  updateEngine(0)
  publish()
  M.updateSimpleControlButtons()
end

function M.init(data)
  motorLimits = tableFromHeaderTable(data.motorLimits)[1]
  maxShaftPowerW = motorLimits.maxDischargeKW * 1000 * motorLimits.efficiency
  roadMaps = tableFromHeaderTable(data.roadMaps)[1]
  regenInputs = tableFromHeaderTable(data.regenInputs)[1]
  energyCounters = tableFromHeaderTable(data.energyCounters)[1]
  releaseEnergy = tableFromHeaderTable(data.releaseEnergy)[1]
  stageLimits = tableFromHeaderTable(data.stageLimits)[1]
  maps = tableFromHeaderTable(data.defaultMaps)[1]
  stageMaps = {}
  for _, row in ipairs(tableFromHeaderTable(data.stageMaps)) do
    row.kitEnabled = row.kitEnabled == 1
    stageMaps[row.map] = row
  end
end

M.initLastStage = connect
M.reset = nop
M.resetLastStage = connect
return M
