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

  local function updateTorque(self, dt)
    shaftTorque(self, dt)
    local driveTorque = self.outputTorque1
    local capacity = self.clutchRatio * data.clutchTorque
    local canHold = capacity > 0 and math.abs(driveTorque) <= capacity
    if self.velocityUpdate == shaftVelocity and canHold then return end

    -- Let the prop spin independently. Friction brings the two ends back to the same speed.
    local freeAV = self.inputAV + driveTorque * invShaftInertia * dt
    local syncTorque = (freeAV - self.outputAV1) / (dt * (invShaftInertia + self.invCumulativeInertia))
    self.outputTorque1 = clamp(syncTorque, -capacity, capacity)
    self.inputAV = freeAV - self.outputTorque1 * invShaftInertia * dt
    self.velocityUpdate = canHold and math.abs(syncTorque) <= capacity and shaftVelocity or slippingVelocity
  end

  device.reset = function(self, jbeamData)
    resetShaft(self, jbeamData)
    self.clutchRatio = 1
    if self.mode == "connected" then self.torqueUpdate = updateTorque end
  end
  device.clutchRatio = 1
  device.torqueUpdate = updateTorque
  return device
end

return M
