-- Live and recorded electrics share one 30 Hz dashboard frame.
local M = {refreshHz = 30}

function M.isLaunchPage(state)
  return state == "standby" or state == "armed" or state == "ready"
end

local function displaySpeed(e, view)
  return math.floor(math.abs(e.wheelspeed or 0) * (view.imperial and 2.236936 or 3.6) + 0.5)
end

local function hybridBar(e, page)
  if page == "off" or e.astralHybridFitted ~= 1 or (e.engineMapNumber or 0) <= 1 then return end
  local status = e.astralHybridReleaseStatus
  if not status or status == "off" then return end
  local color, energy, limit
  if status == "wait" then
    color, energy, limit = "regen", e.astralHybridValidRegenKJ, e.astralHybridRegenTargetKJ
  else
    color = status == "ready" and "regen" or "deploy"
    energy, limit = e.astralHybridBudgetKJ, e.astralHybridBudgetLimitKJ
    -- The HUD shows a full allowance when high SOC arms the next release.
    if status == "ready" and energy == 0 then energy = limit end
  end
  if energy and limit and limit > 0 then return color, math.min(1, math.max(0, energy / limit)) end
end

local function driver(e, view)
  local page = view.page
  local data = {page = page}
  data.lightTheme = page ~= "off" and view.lightTheme or nil
  data.hybridLamp, data.hybridFill = hybridBar(e, page)
  if page == "stage" or page == "road" then
    local fitted = e.astralHybridFitted == 1
    data.hybridKit = fitted and e.astralHybridKitMap or nil
    data.gear, data.rpm = e.gearIndex or 0, math.floor((e.rpm or 0) + 0.5)
    data.modeTitle, data.map, data.color = view.modeTitle, e.engineMapNumber or 0, view.color
    if page == "stage" then
      data.hybridRegen = fitted and e.astralHybridRegenMap or nil
      data.hybridBoost = fitted and e.astralHybridBoostMap or nil
      data.blue, data.yellow, data.red = e.led0 == 1, e.led1 == 1, e.led2 == 1
      data.centerDiffThrottleMap, data.centerDiffBrakeMap = e.centerDiffThrottleMap, e.centerDiffBrakeMap
    else
      data.rpmLimit = e.engineMapRevLimit
      data.hybridSOC = fitted and e.astralHybridSOC and math.floor(e.astralHybridSOC * 100 + 0.5) or nil
      data.speed, data.imperial = displaySpeed(e, view), view.imperial
      data.coolant = math.floor((e.watertemp or 0) + 0.5)
      data.fuel = string.format("%.1f", e.fuelVolume or 0)
    end
    -- A hidden turn signal must not trigger a redraw under the shift bands.
    if not data.blue then
      data.signal_L, data.signal_R = e.signal_L == 1, e.signal_R == 1
      data.lowbeam, data.highbeam = e.lowbeam == 1, e.highbeam == 1
    end
  elseif page == "launch" then
    data.state = e.launchState
    data.preset, data.torquePercent, data.limit = e.launchPreset, e.launchTargetTorquePercent, e.launchTargetRPM
  elseif page == "map" then
    data.map = e.engineMapNumber
  elseif page == "boost" then
    data.trim = e.boostTrimMbar
  elseif page == "launchPreset" then
    data.preset = e.launchPreset
  elseif page == "centerDiff" then
    data.left, data.right, data.side = e.centerDiffThrottleMap, e.centerDiffBrakeMap, view.side
  elseif page == "hybridMaps" then
    data.left, data.right, data.side = e.astralHybridBoostMap, e.astralHybridRegenMap, view.side
  elseif page == "hybridKit" then
    data.kit = e.astralHybridKitMap
  end
  return data
end

local function codriver(e, view)
  local data = {page = view.codriverPage}
  data.lightTheme = data.page ~= "off" and view.lightTheme or nil
  if data.page == "brakes" then
    data.frontPressure, data.rearPressure = view.frontPressure, view.rearPressure
    for _, corner in ipairs({"FL", "FR", "RL", "RR"}) do
      local thermal = e.wheelThermals[corner]
      if thermal then data[corner] = math.floor(thermal.brakeSurfaceTemperature + 0.5) end
    end
  elseif data.page == "codriver" then
    data.map, data.color = e.engineMapNumber or 0, view.color
    data.speed, data.imperial = displaySpeed(e, view), view.imperial
    data.manifoldBar = e.manifoldPressurePa and string.format("%.2f", e.manifoldPressurePa * 1e-5) or "--"
    data.coolant = e.watertemp and math.floor(e.watertemp + 0.5)
    data.oil = e.oiltemp and math.floor(e.oiltemp + 0.5)
    data.fuel = e.fuelVolume and string.format("%.1f", e.fuelVolume)
  end
  return data
end

function M.frame(e, view)
  return {driver = driver(e, view), codriver = view.codriverPage and codriver(e, view) or nil}
end

return M
