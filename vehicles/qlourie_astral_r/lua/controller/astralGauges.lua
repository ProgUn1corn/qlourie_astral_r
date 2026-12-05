-- Sends the visible Astral dash readings after multiShiftLights has updated the lamps.
local M = {type = "auxiliary"}
local readings = require("astralDashReadings")
local view = {}

local modeTitle, modeColor = "STAGE", "BBBBBB"
local overlay, overlayUntil, overlaySide
local imperial, hasCodriverDisplay
local codriverPage
local driverReadingsHz, codriverHz = 30, 15
local driverData, lastDriverReadingsTick
local lastCodriverTick, lastCodriverPage
local brakeSplit, brakeSlope, frontPressureGain, rearPressureGain
local lastTick, lastFrame, lastCodriverFrame
local testClock, mapPressedAt

local function reset()
  view = {lightTheme = view.lightTheme}
  electrics.values.astralDashView = view
  overlay, overlayUntil, overlaySide = nil, 0, nil
  codriverPage = "codriver"
  driverData, lastDriverReadingsTick = {}, -1
  lastCodriverTick, lastCodriverPage = -1, nil
  mapPressedAt = nil
  lastTick, lastFrame, lastCodriverFrame = -1, nil, nil
end

local function init(jbeamData)
  imperial = settings.getValue("uiUnitLength") == "imperial"
  hasCodriverDisplay = jbeamData.hasCodriverDisplay
  if hasCodriverDisplay then
    local tuning = v.data.variables
    local bias = tuning["$brakeBias"]
    local cylinders = v.data.components.brakes
    -- All four service brakes use the same pedal curve, resolved by the wheel system.
    brakeSplit, brakeSlope = 1, 1
    for _, wheel in pairs(wheels.wheels) do
      if wheel.brakeTorque > 0 then
        brakeSplit, brakeSlope = wheel.brakeInputSplit, wheel.brakeSplitCoef
        break
      end
    end
    -- Both bars use front circuit pressure at full pedal as their reference.
    frontPressureGain, rearPressureGain = 0, 0
    if bias and cylinders and cylinders.multiplierMC_F then
      local fullPedalForce = brakeSplit + (1 - brakeSplit) * brakeSlope
      frontPressureGain = 1 / fullPedalForce
      rearPressureGain = frontPressureGain * (1 - bias.val) * (cylinders.multiplierMC_R or 0)
        / (bias.val * cylinders.multiplierMC_F)
    end
  end
  -- Ctrl+R rebuilds the vehicle while the shared GE renderer can stay loaded.
  obj:queueGameEngineLua([[
    local path = "/lua/ge/extensions/astralNativeDash.lua"
    local hash = FS:hashFileSHA1(path)
    if not extensions.isExtensionLoaded("astralNativeDash") or extensions.astralNativeDash.sourceHash ~= hash then
      extensions.reload("astralNativeDash")
      extensions.astralNativeDash.sourceHash = hash
      log("I", "astralNativeDash", "Loaded " .. FS:getFileRealPath(path) .. " (" .. hash .. ")")
    end
  ]])
  reset()
end

local function displayPopupMessage(name, detail, duration)
  if name == "map" or name == "boost" or name == "launchPreset" or name == "centerDiff" or name == "hybridKit" or name == "hybridMaps" then
    -- serialize() keeps ten significant digits for numbers, which rounds Unix time to seconds.
    mapPressedAt = name == "map" and testClock and string.format("%.6f", testClock()) or nil
    overlaySide = (name == "centerDiff" or name == "hybridMaps") and detail or nil
    overlay, overlayUntil = name, os.clockhp() + duration
    return name
  end
end

local function setParameters(parameters)
  if parameters.modeName then
    -- Rally maps share the STAGE header; RX maps use their own names.
    modeTitle = parameters.modeName:match("^Stage ") and "STAGE" or parameters.modeName:upper()
  end
  if parameters.modeColor then modeColor = parameters.modeColor end
end

local function cyclePages()
  if hasCodriverDisplay then
    codriverPage = codriverPage == "codriver" and "brakes" or "codriver"
  end
end

local function updateGFX()
  if not playerInfo.anyPlayerSeated then return end
  local now = os.clockhp()
  local tick = math.floor(now * 60)
  if tick == lastTick then return end
  lastTick = tick
  local sampledAt = testClock and testClock()

  local e = electrics.values
  local map = e.engineMapNumber or 0
  local powered = (e.ignitionLevel or 0) > 0
  local active = powered and map > 0
  local launch = e.launchState == "standby" or e.launchState == "releasing" or e.launchArmed == 1
  if not active or launch or now >= overlayUntil then overlay = nil end
  local page = not active and "off" or launch and "launch" or overlay or (map == 1 and "road" or "stage")
  if driverData.page ~= page then
    driverData, lastDriverReadingsTick = {page = page}, -1
  end
  -- Record the visible pages alongside the telemetry so a replay seek restores the same screens.
  view.page, view.modeTitle, view.color, view.imperial = page, modeTitle, modeColor, imperial
  view.side = page == overlay and overlaySide or nil
  view.codriverPage = hasCodriverDisplay and (powered and codriverPage or "off") or nil

  local readingsTick = math.floor(now * driverReadingsHz)
  readings.driver(driverData, e, view, readingsTick ~= lastDriverReadingsTick)
  lastDriverReadingsTick = readingsTick
  if page == "map" then driverData.mapPressedAt = mapPressedAt end

  local sample = serialize(driverData)
  local codriverSample = lastCodriverFrame
  local displayPage = view.codriverPage
  local codriverTick = math.floor(now * codriverHz)
  -- Page and ignition changes bypass the telemetry interval.
  if displayPage and (codriverTick ~= lastCodriverTick or displayPage ~= lastCodriverPage) then
    lastCodriverTick, lastCodriverPage = codriverTick, displayPage
    if displayPage == "brakes" then
      local pedal = e.brake or 0
      local force = math.min(pedal, brakeSplit) + math.max(0, pedal - brakeSplit) * brakeSlope
      view.frontPressure, view.rearPressure = force * frontPressureGain, force * rearPressureGain
    else
      view.frontPressure, view.rearPressure = nil, nil
    end
    codriverSample = serialize(readings.codriver(e, view))
  end

  if sample == lastFrame and codriverSample == lastCodriverFrame then return end
  local stamp = sampledAt and sample ~= lastFrame and string.format(",%.6f", sampledAt) or ""
  obj:queueGameEngineLua(string.format("extensions.astralNativeDash.update(%d,%s,%s%s)", obj:getID(),
    sample ~= lastFrame and sample or "nil", codriverSample ~= lastCodriverFrame and codriverSample or "nil", stamp))
  lastFrame, lastCodriverFrame = sample, codriverSample
end

M.init = init
M.reset = reset
M.cyclePages = cyclePages
function M.toggleTheme()
  view.lightTheme = not view.lightTheme
  lastCodriverTick = -1
end
M.displayPopupMessage = displayPopupMessage
M.setParameters = setParameters
M.updateGFX = updateGFX
function M.setLatencyTest(enabled)
  testClock = enabled and require("socket").gettime or nil
  mapPressedAt, lastFrame = nil, nil
end
return M
