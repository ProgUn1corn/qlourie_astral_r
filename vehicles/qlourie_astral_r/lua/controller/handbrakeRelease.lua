-- Sample the handbrake before the drivetrain and launch controllers each fixed step.
local M = {type = "auxiliary", defaultOrder = 0}

function M.updateFixedStep()
  local input = electrics.values.parkingbrake_input or 0
  -- A tuning value can round just above its matching pedal input during JBeam serialization.
  electrics.values.handbrakeRelease = input > 0 and input + 1e-12 >= M.threshold and 1 or 0
end

function M.init(data)
  M.threshold = data.threshold
  M.updateFixedStep()
end

M.reset = M.updateFixedStep
return M
