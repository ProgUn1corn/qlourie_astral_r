-- Sample the handbrake before the drivetrain and launch controllers each fixed step.
local M = {type = "auxiliary", defaultOrder = 0}
local releaseThreshold

function M.updateFixedStep()
  local input = electrics.values.parkingbrake_input or 0
  -- A tuning value can round just above its matching pedal input during JBeam serialization.
  if input > 0 and input + 1e-12 >= M.threshold then
    electrics.values.handbrakeRelease = 1
  elseif input <= releaseThreshold + 1e-12 then
    electrics.values.handbrakeRelease = 0
  end
end

function M.reset()
  electrics.values.handbrakeRelease = 0
  M.updateFixedStep()
end

function M.init(data)
  M.threshold = data.threshold
  -- Hold the signal until the lever drops three percentage points below the on threshold.
  releaseThreshold = math.max(0, M.threshold - 0.03)
  M.reset()
end

return M
