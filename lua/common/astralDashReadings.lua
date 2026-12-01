-- Format live and recorded electrics for the same two Skia displays.
local M = {}

local function displaySpeed(e, view)
  return math.floor(math.abs(e.wheelspeed or 0) * (view.imperial and 2.236936 or 3.6) + 0.5)
end

function M.driver(data, e, view, refreshNumbers)
  local page = data.page
  if page == "stage" or page == "road" then
    if refreshNumbers then
      data.gear, data.rpm = e.gearIndex or 0, math.floor((e.rpm or 0) + 0.5)
      if page == "road" then
        data.speed, data.imperial = displaySpeed(e, view), view.imperial
        data.coolant = math.floor((e.watertemp or 0) + 0.5)
        data.fuel = string.format("%.1f", e.fuelVolume or 0)
        data.signal_L, data.signal_R = e.signal_L == 1, e.signal_R == 1
        data.lowbeam, data.highbeam = e.lowbeam == 1, e.highbeam == 1
      end
    end
    data.map, data.color = e.engineMapNumber or 0, view.color
    if page == "stage" then
      data.modeTitle = view.modeTitle
      data.blue, data.yellow, data.red = e.led0 == 1, e.led1 == 1, e.led2 == 1
    end
  elseif page == "launch" then
    data.state, data.lit = e.launchState, e.launchLight == 1
    data.preset, data.torquePercent, data.limit = e.launchPreset, e.launchTargetTorquePercent, e.launchTargetRPM
  elseif page == "map" then
    data.map = e.engineMapNumber
  elseif page == "boost" then
    data.trim = e.boostTrimMbar
  elseif page == "launchPreset" then
    data.preset = e.launchPreset
  elseif page == "centerDiff" then
    data.throttle, data.brake, data.side = e.centerDiffThrottleMap, e.centerDiffBrakeMap, view.side
  end
  return data
end

function M.codriver(e, view)
  local data = {page = view.codriverPage}
  if data.page == "brakes" then
    data.frontPressure, data.rearPressure = view.frontPressure, view.rearPressure
    for _, corner in ipairs({"FL", "FR", "RL", "RR"}) do
      local thermal = e.wheelThermals[corner]
      if thermal then data[corner] = math.floor(thermal.brakeSurfaceTemperature + 0.5) end
    end
  elseif data.page == "codriver" then
    data.map, data.color = e.engineMapNumber or 0, view.color
    data.speed, data.imperial = displaySpeed(e, view), view.imperial
    data.boost = e.turboBoost and string.format("%.2f", e.turboBoost * 0.06894757) or "--"
    data.coolant = e.watertemp and math.floor(e.watertemp + 0.5)
    data.oil = e.oiltemp and math.floor(e.oiltemp + 0.5)
    data.fuel = e.fuelVolume and string.format("%.1f", e.fuelVolume)
  end
  return data
end

return M
