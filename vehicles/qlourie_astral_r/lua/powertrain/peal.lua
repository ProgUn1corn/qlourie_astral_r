-- BeamNG shaft with a variable-capacity clutch at the rear differential input.
local shaft = require("powertrain/shaft")
local M = {}

local function slippingVelocity(device)
  device.parent[device.parentOutputAVName] = device.inputAV
end

function M.new(data)
  local device = shaft.new(data)
  device.visualType = "shaft"
  local shaftVelocity, shaftTorque, resetShaft = device.velocityUpdate, device.torqueUpdate, device.reset
  local invShaftInertia = 1 / data.shaftInertia
  local clutchRatioSmoother = newTemporalSmoothingNonLinear(32, 8, 1)
  local release = v.data.variables and v.data.variables["$hbRelease"]
  local handbrakeThreshold = release and release.val or 0.4

  local function updateTorque(self, dt)
    shaftTorque(self, dt)
    local driveTorque = self.outputTorque1
    local capacity = self.clutchRatio * data.clutchTorque
    local input = electrics.values.parkingbrake_input or 0
    local handbrake = input > 0 and input >= handbrakeThreshold
    self.clutchRatio = clutchRatioSmoother:get(handbrake and 0 or 1, dt)
    local canHold = capacity > 0 and math.abs(driveTorque) <= capacity
    if self.velocityUpdate == shaftVelocity and canHold then return end

    local freeAV = self.inputAV + driveTorque * invShaftInertia * dt
    local syncTorque = (freeAV - self.outputAV1) / (dt * (invShaftInertia + self.invCumulativeInertia))
    self.outputTorque1 = clamp(syncTorque, -capacity, capacity)
    self.inputAV = freeAV - self.outputTorque1 * invShaftInertia * dt
    self.velocityUpdate = canHold and math.abs(syncTorque) <= capacity and shaftVelocity or slippingVelocity
  end

  device.reset = function(self, jbeamData)
    resetShaft(self, jbeamData)
    clutchRatioSmoother:set(1)
    self.clutchRatio = 1
    if self.mode == "connected" then self.torqueUpdate = updateTorque end
  end
  device.clutchRatio = 1
  device.torqueUpdate = updateTorque
  return device
end

return M
