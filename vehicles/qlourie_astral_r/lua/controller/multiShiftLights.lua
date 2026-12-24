-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt
-- Based on BeamNG's shiftLights.lua; adds neutral/per-gear RPM targets, offsets and ranges.
-- Array order: neutral, 1st, 2nd, ...; reverse always turns the shift lights off.

local M = {}
M.type = "auxiliary"

local max = math.max
local min = math.min
local floor = math.floor

local lightProfiles = nil
local flashingLEDsOn = nil
local flashingLEDsOff = nil
local inputElectricsName = nil
local flashOnShift = true
local flashDuration = 0
local flashTimer = 0
local flashSwitch = false
local keepLowerLEDsOn = true
local stallWarningEngine = nil

local function asArray(value)
  return type(value) == "table" and value or {value}
end

local function rpmValue(value, fallback)
  if type(value) == "number" and math.abs(value) < math.huge then return value end
  return fallback
end

local function updateGFX(dt)
  local rpm = electrics.values[inputElectricsName] or 0
  local gearIndex = electrics.values.gearIndex or 0
  -- The launch panel uses the neutral lamp threshold even with first gear engaged.
  electrics.values.launchLight = electrics.values.launchActive == 1 and rpm >= lightProfiles[1].maxRPM and 1 or 0

  local profileIndex = min(max(floor(gearIndex) + 1, 1), #lightProfiles)
  local profile = lightProfiles[profileIndex]
  -- Road keeps the stall warning but does not signal upshifts.
  local showShift = gearIndex >= 0 and electrics.values.engineMapNumber ~= 1
  local isOverMaxRPM = showShift and rpm >= profile.maxRPM
  local shiftFlashing = isOverMaxRPM and flashOnShift

  for _, v in ipairs(profile.steps) do
    local lit = showShift and not shiftFlashing and rpm >= v.startRPM
      and (keepLowerLEDsOn or rpm < v.endRPM or isOverMaxRPM)
    electrics.values[v.electricsName] = lit and 1 or 0
  end

  -- Reverse turns off all shift lights; array entry 1 is reserved for neutral.
  if gearIndex < 0 then
    for _, v in ipairs(flashingLEDsOn) do
      electrics.values[v] = 0
    end
    for _, v in ipairs(flashingLEDsOff) do
      electrics.values[v] = 0
    end
    electrics.values.shouldShift = false
    flashTimer = 0
    flashSwitch = false
    return
  end

  electrics.values.shouldShift = isOverMaxRPM

  flashTimer = max(flashTimer - dt, 0)
  if shiftFlashing or (stallWarningEngine and stallWarningEngine.isStalled) then
    if flashTimer <= 0 then
      flashSwitch = not flashSwitch
      flashTimer = flashDuration
    end
    local flashValue = flashSwitch and 1 or 0
    for _, v in ipairs(flashingLEDsOn) do
      electrics.values[v] = flashValue
    end
    for _, v in ipairs(flashingLEDsOff) do
      electrics.values[v] = 1 - flashValue
    end
  else
    flashSwitch = false
  end
end

local function init(jbeamData)
  flashTimer = 0
  flashSwitch = false
  lightProfiles = {}

  local usesDirectRPM = jbeamData.maxRPM ~= nil
  local gearValues = asArray(jbeamData.maxRPM or jbeamData.maxEngineRPMOffset)
  local rpmRanges = asArray(jbeamData.rpmRange)
  local configured = usesDirectRPM or jbeamData.maxEngineRPMOffset ~= nil
  local engine = configured and jbeamData.engineName and powertrain.getDevice(jbeamData.engineName)
  local engineRPM = engine and rpmValue(engine.maxRPM)
  stallWarningEngine = jbeamData.hasStallWarning and (usesDirectRPM or engineRPM) and engine or nil

  inputElectricsName = jbeamData.inputElectricsName or "rpm"
  keepLowerLEDsOn = jbeamData.keepLEDsActive ~= false
  flashOnShift = jbeamData.flashOnShift ~= false
  flashDuration = jbeamData.flashDuration or 0.1

  local steps = jbeamData.outputElectrics or {}
  local stepCount = #steps
  local value = usesDirectRPM and 7000 or 0
  local rpmRange = 3000
  for gearIndex = 1, max(#gearValues, #rpmRanges, 1) do
    value = rpmValue(gearValues[gearIndex], value)
    rpmRange = rpmValue(rpmRanges[gearIndex], rpmRange)
    local maxRPM = value
    if not usesDirectRPM then maxRPM = engineRPM and engineRPM - value or 7000 end
    local minRPM = jbeamData.minRPM or (maxRPM - rpmRange)
    local rpmStep = (maxRPM - minRPM) / max(stepCount, 1)
    local profile = {maxRPM = maxRPM, steps = {}}
    for i = 1, stepCount do
      profile.steps[i] = {startRPM = minRPM + rpmStep * (i - 1), endRPM = minRPM + rpmStep * i, electricsName = steps[i]}
    end
    lightProfiles[gearIndex] = profile
  end

  flashingLEDsOn = jbeamData.flashingOutputElectrics or {}
  flashingLEDsOff = jbeamData.flashingAlternateOutputElectrics or {}
end

M.init = init
M.updateGFX = updateGFX

return M
