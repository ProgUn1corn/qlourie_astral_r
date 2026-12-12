-- P3 motor reduction coupled to the rear differential pinion, downstream of PEAL.
local shaft = require("powertrain/shaft")
local M = {}
local avToRPM = 30 / math.pi

local function updateSounds(device, dt)
  local active = not device.isBroken and not device.isPhysicallyDisconnected and device.mode == "connected"
  local speed = math.abs(device.motorAV)
  local rpm = device.soundRPMSmoother:get(speed * avToRPM, dt)
  local ratedTorque = math.min(device.soundTorqueNm, device.soundPowerW / math.max(speed, 0.01))
  local load = device.soundLoadSmoother:get(math.min(1, math.abs(device.appliedMotorTorque) / ratedTorque), dt)
  -- The physical output is the pinion. The blend needs the rotor RPM.
  local frequency = sounds.hzToFMODHz(rpm * 6 / 120)
  if device.motorSoundID then
    obj:setEngineSound(device.motorSoundID, rpm, load, frequency, active and speed > 0 and 1 or 0)
  end
  if device.roadEVSoundID then
    local e = electrics.values
    local volume = 0
    if active and (e.ignitionLevel or 0) >= 2 and e.astralHybridDriveMode == "ev" and e.astralHybridFitted == 1 then
      local kmh = math.abs(e.wheelspeed or 0) * 3.6
      volume = math.min(1, kmh) * linearScale(kmh, device.roadEVFadeStartKmh, device.roadEVFadeEndKmh, 1, 0)
    end
    obj:setEngineSound(device.roadEVSoundID, rpm, load, frequency, volume)
  end
end

local function resetSounds(device)
  if not device.updateSounds then return end
  device.soundRPMSmoother:reset()
  device.soundLoadSmoother:reset()
  if device.motorSoundID then obj:setEngineSound(device.motorSoundID, 0, 0, 0, 0) end
  if device.roadEVSoundID then obj:setEngineSound(device.roadEVSoundID, 0, 0, 0, 0) end
end

local function initBlend(cfg, id)
  if not cfg or not cfg.sampleName then return end
  local node = cfg.soundNode_nodes and cfg.soundNode_nodes[1]
  if type(node) ~= "number" or not v.data.nodes[node] then return end
  id = id or powertrain.getEngineSoundID()
  local blend = (cfg.sampleFolder or "art/sound/blends/") .. cfg.sampleName .. ".sfxBlend2D.json"
  local offLoad, onLoad = cfg.offLoadGain or 1, cfg.onLoadGain or 1
  local params = {main_gain = cfg.mainGain or 0, offLoadGain = offLoad, onLoadGain = onLoad,
    eq_a_freq = sounds.hzToFMODHz(cfg.lowCutFreq or 20), eq_b_freq = sounds.hzToFMODHz(cfg.highCutFreq or 10000), muffled = 0.5}
  obj:queueGameEngineLua(string.format("core_sounds.initEngineSound(%d,%d,%q,{%d},%f,%f)", objectId, id, blend, node, offLoad, onLoad))
  obj:queueGameEngineLua(string.format("core_sounds.setEngineSoundParameterList(%d,%d,%s)", objectId, id, serialize(params)))
  return id
end

local function initSounds(device, data)
  if sounds.usesOldCustomSounds then return end
  local hybrid = v.data.astralHybrid
  local limits = hybrid and hybrid.motorLimits and tableFromHeaderTable(hybrid.motorLimits)[1]
  if not limits or (limits.motorTorqueNm or 0) <= 0 or (limits.maxDischargeKW or 0) <= 0 then return end
  local cfg = v.data[data.soundConfig] or {}
  local roadCfg = v.data[data.roadEVSoundConfig]
  device.motorSoundID = initBlend(cfg, device.motorSoundID)
  device.roadEVSoundID = initBlend(roadCfg, device.roadEVSoundID)
  if not device.motorSoundID and not device.roadEVSoundID then return end
  if device.roadEVSoundID then
    device.roadEVFadeStartKmh = roadCfg.fadeStartKmh
    device.roadEVFadeEndKmh = roadCfg.fadeEndKmh
  end
  device.soundTorqueNm = limits.motorTorqueNm
  device.soundPowerW = limits.maxDischargeKW * 1000 * limits.efficiency
  device.soundRPMSmoother = newTemporalSmoothingNonLinear(cfg.rpmSmootherInRate or 15, cfg.rpmSmootherOutRate or 25)
  device.soundLoadSmoother = newTemporalSmoothingNonLinear(cfg.loadSmootherInRate or 20, cfg.loadSmootherOutRate or 20)
  device.updateSounds = updateSounds
end

local function resetMotor(device)
  device.motorAV = 0
  device.appliedMotorTorque = 0
  device.shaftPowerW = 0
end

function M.new(data)
  local device = shaft.new(data)
  local shaftTorque = device.torqueUpdate
  local shaftInertia = device.calculateInertia
  local resetShaft = device.reset
  local motorRatio = data.motorGearRatio
  local reflectedInertia = data.rotorInertia * motorRatio * motorRatio
  device.visualType = "electricMotor"
  device.initSounds = initSounds
  device.resetSounds = resetSounds

  device.calculateInertia = function(self)
    shaftInertia(self)
    -- The rotor joins at the shaft output. Keep its reduction out of the through-shaft ratio.
    self.rotorToWheelRatio = motorRatio * self.cumulativeGearRatio / self.gearRatio
    -- Inertias at the common pinion. The reduction applies to the rotor alone.
    self.cumulativeInertia = self.cumulativeInertia + reflectedInertia
    self.invCumulativeInertia = 1 / self.cumulativeInertia
  end

  local function updateTorque(self, dt)
    shaftTorque(self, dt)
    local pinionAV = self.outputAV1
    self.motorAV = pinionAV * motorRatio
    -- The controller limits and books this step against the native battery.
    local motorTorque = self.requestMotorTorque and self.requestMotorTorque(self.motorAV, dt) or 0
    self.appliedMotorTorque = motorTorque
    self.shaftPowerW = motorTorque * self.motorAV

    self.outputTorque1 = self.outputTorque1 + motorTorque * motorRatio
  end

  local function configure(self)
    resetMotor(self)
    if self.mode == "connected" and not self.isPhysicallyDisconnected then
      self.torqueUpdate = updateTorque
    end
  end

  local validateShaft = device.validate
  device.validate = function(self)
    local valid = validateShaft(self)
    configure(self)
    return valid
  end

  device.reset = function(self, jbeamData)
    resetShaft(self, jbeamData)
    configure(self)
  end

  local breakShaft = device.onBreak
  device.onBreak = function(self)
    breakShaft(self)
    resetMotor(self)
  end

  resetMotor(device)
  return device
end

return M
