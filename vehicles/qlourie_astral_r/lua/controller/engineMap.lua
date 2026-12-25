-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt

-- Adapted from BeamNG's lua/vehicle/controller/driveModes.lua for numbered Road and Stage engine maps.

local M = {}
M.type = "auxiliary"

local rpmToAV = 0.104719755
local avToRPM = 1 / rpmToAV

local mapsById = {}
local mapsByKey = {}
local firstMapId, lastMapId

local activeDriveMode = nil
local roadGearbox, roadShiftEngine
local roadCutTime = 0.200
local shiftPoints, stageShiftPoints
local stageSoftCut, firingAngle, skipFiring
local baseSustainedAfterFireCoef, overrunAfterFireCoef
local preCutTorqueLimit
local netTorqueLimit
local idleRamp

local simpleControlButtons, signalButtons = {}, {}

local stateData
local stateDataNameActiveMode

local function updateSimpleControlButton(button)
  local active
  if not button.color then
    active = activeDriveMode ~= nil and activeDriveMode.mapId ~= firstMapId
  end
  local color = button.off and button.offColor or button.color
  extensions.ui_simplePowertrainControl.setButton(button.id, button.uiName, button.icon, color, nil, button.onClick, nil, active)
end

local function setSimpleControlButton(id, buttonUIName, icon, color, offColor, offColorElectric, onClick, remove)
  if remove then
    simpleControlButtons[id], signalButtons[id] = nil, nil
    extensions.ui_simplePowertrainControl.setButton(id, nil, nil, nil, nil, nil, true)
    return
  end
  local button = {
    id = id, uiName = buttonUIName, icon = icon, color = color,
    offColor = offColor or "343434", offColorElectric = offColorElectric, off = false,
    onClick = onClick or string.format("controller.getController(%q).nextDriveMode()", M.name)
  }
  simpleControlButtons[id] = button
  signalButtons[id] = offColorElectric and button or nil
  updateSimpleControlButton(button)
end

local function updateSimpleControlButtons()
  for _, buttonData in pairs(simpleControlButtons) do
    updateSimpleControlButton(buttonData)
  end
end

local function releaseStageCut(engine)
  if preCutTorqueLimit then
    engine.maxTorqueLimit = preCutTorqueLimit
    preCutTorqueLimit = nil
  end
  engine.stageLimiterCut = false
end

local function checkRevLimiter(engine, engineAV, throttle, dt)
  -- The stock limiter also cuts on the step that clears revLimiterActive.
  local wasActive = engine.revLimiterActive
  local limited = engine:astralStockLimiter(engineAV, throttle, dt)
  return limited, wasActive or engine.revLimiterActive
end

-- combustionEngine caps gross torque before friction and load-dependent engine braking.
local function grossTorqueLimit(engine, engineAV)
  if not netTorqueLimit then return math.huge end
  local friction = engine.friction * engine.wearFrictionCoef * engine.damageFrictionCoef
    + engine.dynamicFriction * engine.wearDynamicFrictionCoef * engine.damageDynamicFrictionCoef * math.abs(engineAV)
  local torque = (engine.torqueCurve[math.floor(engineAV * avToRPM)] or 0) * engine.intakeAirDensityCoef
  local fullLoad = (torque - friction) * engine.outputTorqueState
  local limit = netTorqueLimit + friction
  if limit >= fullLoad then return limit end
  local brake = engine.engineBrakeTorque
  return limit + brake * (fullLoad - limit) / (fullLoad + brake)
end

local function applyMapLimiter(engine, engineAV, throttle, dt)
  local limited, cut = checkRevLimiter(engine, engineAV, throttle, dt)
  if cut and electrics.values.launchArmed == 1 then
    engine.maxTorqueLimit = 0
    return throttle
  end
  engine.maxTorqueLimit = grossTorqueLimit(engine, engineAV)
  return limited
end

local function applyIgnitionLimiter(engine, engineAV, throttle, dt)
  local limited, cut = checkRevLimiter(engine, engineAV, throttle, dt)
  local stage = not engine.isTempRevLimiterActive and electrics.values.launchTorqueActive ~= 1
  engine.sustainedAfterFireCoef = baseSustainedAfterFireCoef
  if engine.astralLaunchIdle then return engine.astralLaunchIdle(engineAV, throttle, dt, limited, cut) end

  local chance = stageSoftCut and stageSoftCut[math.floor(engineAV / rpmToAV)]
  if chance and chance > 0 and stage and not cut and throttle > 0 and engine.ignitionCutTime <= 0 then
    -- One firing opportunity per half turn on the four-cylinder engine.
    firingAngle = firingAngle - engineAV * dt
    if firingAngle <= 0 then
      firingAngle = firingAngle + math.pi
      skipFiring = math.random() < chance
    end
    cut = skipFiring
  else
    firingAngle = 0
  end
  if not (stage and cut) then
    if engine.stageLimiterCut then releaseStageCut(engine) end
    if stage and engine.ignitionCutTime <= 0 then
      local alsFuel = baseSustainedAfterFireCoef * engine.turbocharger.alsHeatRatio
      if overrunAfterFireCoef then
        engine.sustainedAfterFireCoef = overrunAfterFireCoef * (electrics.values.manifoldPressurePa or 0) / powertrain.currentEnvPressure
        -- ALS supplies fuel per second, independently of the engine's residual fuel timer.
        if engine.instantEngineLoad <= 0 then
          engine.sustainedAfterFireFuel = engine.sustainedAfterFireFuel + alsFuel * engine.maxAV
        end
      else
        engine.sustainedAfterFireCoef = alsFuel
      end
    end
    return limited
  end

  -- BeamNG routes cutIgnition through the gearbox afterfire cooldown.
  preCutTorqueLimit = preCutTorqueLimit or engine.maxTorqueLimit
  engine.maxTorqueLimit = 0
  engine.stageLimiterCut = true
  return throttle
end

-- Re-engage in the first half of the cut. The pedal can always open the clutch further.
local function updateRoadClutch()
  local engagement = linearScale(roadShiftEngine.ignitionCutTime, roadCutTime, roadCutTime * 0.5, 0, 1)
  local ratio = math.min(engagement, controller.mainController.clutchRatio)
  electrics.values.clutchRatio, electrics.values.clutch = ratio, 1 - ratio
  if engagement >= 1 then roadShiftEngine = nil end
end

local function updateFixedStep(dt)
  if roadShiftEngine then updateRoadClutch() end
  if not idleRamp then return end
  local engine = idleRamp.engine
  local step = idleRamp.rate * dt
  engine.idleAV = clamp(idleRamp.target, engine.idleAV - step, engine.idleAV + step)
  if engine.idleAV == idleRamp.target then idleRamp = nil end
end

local function applyDriveMode(mode, restoring)
  local isRoad = mode.mapId == 0
  roadGearbox = isRoad and powertrain.getDevice("gearbox") or nil
  if restoring or not isRoad then roadShiftEngine = nil end
  for _, setting in pairs(mode.settings) do
    if setting.type == "engine" then
      local engine = powertrain.getDevice(setting.name)
      if engine then
        local engineData = v.data[setting.name] or {}
        local maxRPM = setting.maxRPM or engine.maxRPM
        local target = (setting.idleRPM or engine.idleRPM) * rpmToAV
        local rate = engineData.mapIdleRPMPerSecond
        if not restoring and rate and rate > 0 and engine.idleAV ~= target then
          idleRamp = {engine = engine, target = target, rate = rate * rpmToAV}
        else
          idleRamp = nil
          engine.idleAV = target
        end
        engine.revLimiterAV = maxRPM * rpmToAV
        electrics.values.engineMapRevLimit = maxRPM
        if mode.torquePercent then
          netTorqueLimit = mode.torquePercent < 100 and engine.maxTorque * mode.torquePercent / 100 or nil
          engine.astralStockLimiter = engine.astralStockLimiter or engine.applyRevLimiter
          engine.applyRevLimiter = applyMapLimiter
        elseif engine.astralStockLimiter then
          firingAngle = 0
          releaseStageCut(engine)
          baseSustainedAfterFireCoef = engineData.sustainedAfterFireCoef or 0
          overrunAfterFireCoef = engineData.overrunAfterFireCoef
          engine.sustainedAfterFireCoef = baseSustainedAfterFireCoef
          engine.applyRevLimiter = isRoad and engine.astralStockLimiter or applyIgnitionLimiter
        end
        if shiftPoints then
          local scale = roadGearbox and maxRPM / engine.maxRPM or 1
          for gear = 1, #stageShiftPoints do
            shiftPoints[gear].highShiftUpAV = stageShiftPoints[gear].highShiftUpAV * scale
            shiftPoints[gear].highShiftDownAV = stageShiftPoints[gear].highShiftDownAV * scale
            if roadGearbox and gear > 1 then
              -- Leave room for RPM to drop during the Road upshift cut before asking for a downshift.
              local afterUpshift = shiftPoints[gear - 1].highShiftUpAV * roadGearbox.gearRatios[gear] / roadGearbox.gearRatios[gear - 1]
              shiftPoints[gear].highShiftDownAV = math.min(shiftPoints[gear].highShiftDownAV, afterUpshift * 0.95)
            end
          end
        end

        -- Shift afterfire uses the same fuel as instant lift-off afterfire.
        engine.instantAfterFireCoef = isRoad and 0 or engineData.instantAfterFireCoef or 0
        engine.sustainedAfterFireTime = isRoad and 0 or engineData.sustainedAfterFireTime or 1.5
        if engineData.sustainedAfterFireDelay then
          engine.sustainedAfterFireFuelDelay.delay = engineData.sustainedAfterFireDelay
        end
        if isRoad then
          engine.sustainedAfterFireTimer = 0
        end
        -- Stage fuel already in the exhaust can still trigger a sound after the MAP change.
        for _, outlet in pairs(engine.thermals.exhaustEndNodes) do
          outlet.astralAfterFireAudioCoef = outlet.astralAfterFireAudioCoef or outlet.afterFireAudioCoef
          outlet.afterFireAudioCoef = isRoad and 0 or outlet.astralAfterFireAudioCoef
        end
        local roughnessAV = (setting.idleRPMRoughness or engineData.idleRPMRoughness or 50) * rpmToAV
        if roughnessAV ~= engine.idleAVReadErrorRange then
          local rate = engineData.idleRPMRoughnessRate or roughnessAV * 2
          engine.idleAVReadErrorRange = roughnessAV
          engine.idleAVReadErrorRangeHalf = roughnessAV * 0.5
          engine.idleAVReadErrorSmoother = newTemporalSmoothing(rate, rate)
          engine.idleAVReadError = 0
        end
      end
    elseif setting.type == "simpleControlButton" then
      setSimpleControlButton(setting.buttonId, setting.uiName or mode.label, setting.icon, setting.color, setting.offColor, setting.offColorElectric, setting.onClick, setting.remove)
    elseif setting.type == "controller" then
      local receiver = controller.getController(setting.controllerName)
      if receiver and receiver.setParameters then
        receiver.setParameters(setting)
      end
    end
  end
end

local function updateGFX(dt)
  -- The stock sequential controller requests its cut before the gearbox engages the next gear.
  if roadGearbox and roadGearbox.targetGearIndex then
    roadShiftEngine = nil
    if roadGearbox.gearIndex > 0 and roadGearbox.targetGearIndex > roadGearbox.gearIndex and controller.mainController.throttle > 0 then
      local engine = powertrain.getDevice("mainEngine")
      engine:cutIgnition(roadCutTime)
      if engine.ignitionCoef > 0 then roadShiftEngine = engine end
    end
  end
  -- The main controller republishes the pedal ratio every graphics frame.
  if roadShiftEngine then updateRoadClutch() end

  for _, button in pairs(signalButtons) do
    local off = (electrics.values[button.offColorElectric] or 0) >= 1
    if off ~= button.off then
      button.off = off
      updateSimpleControlButton(button)
    end
  end
end

local function getDriveModeData(idOrKey)
  return mapsById[idOrKey] or mapsByKey[idOrKey]
end

local function setDriveMode(idOrKey, silent, restoring)
  local mode = getDriveModeData(idOrKey)
  if mode then
    activeDriveMode = mode
    applyDriveMode(mode, restoring)

    local als = mode.settings.dynamicAntiLag
    electrics.values.engineMapNumber = mode.mapId + 1
    electrics.values.engineMapName = mode.name
    electrics.values.engineMapALS = als and als.ALS or -1
    if not silent then
      local message = {txt = "ui.astral.engineMap.notice." .. (als and als.ALS or "none"), context = {map = mode.label}}
      guihooks.message(message, 5, "vehicle.astral.engineMap", "engine")
    end
    return true
  end
end

local function selectMapNumber(number)
  if setDriveMode(number - 1) then
    controller.getControllerSafe("gauge").displayPopupMessage("map", nil, 1.6)
  end
end

local function cycleDriveMode(direction)
  if not activeDriveMode then return end

  local nextId = direction == 1 and firstMapId or lastMapId
  local nearestDistance = math.huge
  for id in pairs(mapsById) do
    local distance = (id - activeDriveMode.mapId) * direction
    if distance > 0 and distance < nearestDistance then
      nextId = id
      nearestDistance = distance
    end
  end
  selectMapNumber(nextId + 1)
end

local function nextDriveMode()
  cycleDriveMode(1)
end

local function previousDriveMode()
  cycleDriveMode(-1)
end

local function getCurrentDriveModeKey()
  if activeDriveMode then
    return activeDriveMode.key
  end
end

local function resetLastStage()
  if activeDriveMode then
    setDriveMode(activeDriveMode.mapId, false, true)
  end
end

local function serialize()
  if activeDriveMode then
    return {mapId = activeDriveMode.mapId}
  end
end

local function deserialize(data)
  if data then
    setDriveMode(data.mapId or data.activeDriveModeKey, false, true)
  end
end

local function getState()
  if activeDriveMode then
    stateData[stateDataNameActiveMode] = activeDriveMode.mapId
  end
  return stateData
end

local function setState(data)
  if not data then
    return
  end

  local mode = getDriveModeData(data[stateDataNameActiveMode] or data.driveModesActiveMode)
  if mode and mode ~= activeDriveMode then
    setDriveMode(mode.mapId, true)
  end
end

local function addSettings(settings, rows)
  for _, setting in ipairs(tableFromHeaderTable(rows or {}) or {}) do
    settings[setting.key or setting.controllerName or setting.type] = setting
  end
end

local function init(jbeamData)
  stateData = {}
  stateDataNameActiveMode = M.name .. "ActiveMode"
  stageSoftCut = jbeamData.stageSoftCut and createCurve(jbeamData.stageSoftCut)

  if jbeamData.stageIgnitionLimiter then
    local engine = powertrain.getDevice("mainEngine")
    if engine.turbocharger.isExisting and (engine.revLimiterType == "timeBased" or engine.revLimiterType == "rpmDrop") then
      engine.astralStockLimiter = engine.astralStockLimiter or engine.applyRevLimiter
      engine.astralReleaseStageCut = releaseStageCut
    end
  end

  local defaultSettings = {}
  addSettings(defaultSettings, jbeamData.defaultSettings)

  local modeData = {}
  for k, v in pairs(jbeamData) do
    if k:sub(1, #"modes") == "modes" then
      tableMergeRecursive(modeData, v)
    end
  end

  mapsById, mapsByKey = {}, {}
  firstMapId, lastMapId = nil, nil
  activeDriveMode = nil
  for key, mode in pairs(modeData) do
    local id = mode.mapId
    if type(id) ~= "number" or id < 0 or id % 1 ~= 0 or mapsById[id] then
      error(string.format("Engine map '%s' requires a unique non-negative integer mapId, got %s", key, tostring(id)))
    end

    local map = {
      mapId = id,
      key = key,
      name = mode.name,
      torquePercent = mode.torquePercent and clamp(mode.torquePercent, 0, 100),
      label = string.format("MAP %d: %s", id + 1, mode.name),
      settings = deepcopy(defaultSettings)
    }
    mapsById[id] = map
    mapsByKey[key] = map
    firstMapId = math.min(firstMapId or id, id)
    lastMapId = math.max(lastMapId or id, id)

    addSettings(map.settings, mode.settings)
  end
end

local function initLastStage()
  local gearbox = powertrain.getDevice("gearbox")
  shiftPoints = gearbox and gearbox.arcadeShiftPoints
  stageShiftPoints = shiftPoints and deepcopy(shiftPoints)
  setDriveMode(firstMapId, false, true)
end

M.init = init
M.reset = nop -- Keep the selected map for resetLastStage; without reset, BeamNG calls init again.
M.resetLastStage = resetLastStage
M.initLastStage = initLastStage
M.updateFixedStep = updateFixedStep
M.updateGFX = updateGFX
M.serialize = serialize
M.deserialize = deserialize

M.getState = getState
M.setState = setState

M.nextDriveMode = nextDriveMode
M.previousDriveMode = previousDriveMode
M.setDriveMode = setDriveMode
M.selectMapNumber = selectMapNumber
M.getCurrentDriveModeKey = getCurrentDriveModeKey
M.getDriveModeData = getDriveModeData

M.updateSimpleControlButtons = updateSimpleControlButtons
M.setSimpleControlButton = setSimpleControlButton

return M
