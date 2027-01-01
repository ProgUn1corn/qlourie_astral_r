-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt

local combustionEngine = require("powertrain/combustionEngine")
local M = {}
local avToRPM = 30 / math.pi

function M.new(data)
  local config = shallowcopy(data)
  config.type = "combustionEngine"
  if config.revLimiterType ~= "progressive" then return combustionEngine.new(config) end

  config.revLimiterType = "timeBased"
  local engine = combustionEngine.new(config)
  if not engine.hasRevLimiter then return engine end

  local timeBased, resetEngine = engine.applyRevLimiter, engine.reset
  local cutChance = createCurve(config.revLimiterCutChanceByRPMBelowLimit)
  local firingAngle, skipFiring = 0, false
  local previousTorqueLimit
  engine.revLimiterType = "progressive"
  engine.revLimiterIgnitionCut = false

  local function setCut(self, cut)
    if cut == self.revLimiterIgnitionCut then return end
    -- cutIgnition would send the exhaust event through the gearbox cooldown.
    if cut then
      previousTorqueLimit = self.maxTorqueLimit
      self.maxTorqueLimit = 0
    else
      self.maxTorqueLimit = previousTorqueLimit
    end
    self.revLimiterIgnitionCut = cut
  end

  function engine:resetProgressiveLimiter()
    firingAngle = 0
    setCut(self, false)
  end

  function engine:reset(jbeamData)
    self:resetProgressiveLimiter()
    resetEngine(self, jbeamData)
  end

  function engine:applyRevLimiter(engineAV, throttle, dt)
    local wasActive = self.revLimiterActive
    local limited = timeBased(self, engineAV, throttle, dt)
    if self.isTempRevLimiterActive or electrics.values.launchTorqueActive == 1 then
      self:resetProgressiveLimiter()
      return limited
    end

    -- The stock limiter still cuts on the step that clears revLimiterActive.
    local cut = wasActive or self.revLimiterActive
    local rpmBelowLimit = math.ceil((self.revLimiterAV - engineAV) * avToRPM)
    local chance = cutChance[rpmBelowLimit]
    if chance and chance > 0 and not cut and throttle > 0 and self.ignitionCutTime <= 0 then
      -- A four-cylinder four-stroke engine fires once per half revolution.
      firingAngle = firingAngle - engineAV * dt
      if firingAngle <= 0 then
        firingAngle = firingAngle + math.pi
        skipFiring = math.random() < chance
      end
      cut = skipFiring
    else
      firingAngle = 0
    end
    setCut(self, cut)
    return throttle
  end

  return engine
end

return M
