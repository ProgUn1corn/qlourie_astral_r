-- Handbrake control for the PEAL rear driveshaft.
local M = {type = "auxiliary", relevantDevice = "driveshaft"}
local driveshaft
-- Rear clutch release and re-engagement rates.
local clutchRatioSmoother = newTemporalSmoothingNonLinear(32, 8)

local function reset()
  clutchRatioSmoother:set(1)
  driveshaft.clutchRatio = 1
end

function M.init()
  driveshaft = powertrain.getDevice("driveshaft")
  reset()
end

function M.updateWheelsIntermediate(dt)
  driveshaft.clutchRatio = clutchRatioSmoother:get(1 - electrics.values.handbrakeRelease, dt)
end

M.reset = reset
return M
