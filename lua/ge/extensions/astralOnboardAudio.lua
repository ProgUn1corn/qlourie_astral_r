local M = {}
local pulleyRatio = 2.11
local sampleAlternatorRPM = 8329 * 60 / 36
local fadeRPM, fullThrottleHoldSeconds = 6500, 1
local minSpeed = 1.8 / 3.6
local fadeInSeconds, fadeOutSeconds = 0.24, 0.24
-- BeamNG takes the rate toward zero first.
local whineSmoother = newTemporalSmoothing(1 / fadeOutSeconds, 1 / fadeInSeconds)
local vehicleId, cameraName, cameraNode, gain
local emitter
local rpm, replay
local brakeDown, whineActive, fadeOutAt = false, false, nil
local simTime = 0
local flutter, flutterReported

local function clearFlutter()
  if flutter and flutter.sound and simObjectExists(flutter.sound) then flutter.sound:delete() end
  flutter = nil
end

-- Replay restores source parameters but can miss the FMOD event restart.
function M.replayFlutter(id, level)
  if level <= 0 or core_replay.getState() ~= "playback" then
    clearFlutter()
    return
  end
  if not flutter or flutter.id ~= id then
    clearFlutter()
    local model = core_vehicle_manager.getVehicleData(id)
    local data = model and model.vdata
    local engine = data and data.mainEngine
    local turbo = engine and data[engine.turbocharger]
    local node = engine and engine.torqueReactionNodes_nodes and engine.torqueReactionNodes_nodes[1]
    if not turbo or not turbo.flutterSoundFileName or type(node) ~= "number" or node < 0 then return end
    flutter = {id = id, node = node, event = turbo.flutterSoundFileName, color = turbo.flutterSoundVolumeCoef}
  end
  flutter.level = level
end

local function updateFlutter()
  local vehicle = be:getObjectByID(flutter.id)
  if not vehicle or core_replay.getState() ~= "playback" then
    clearFlutter()
    return
  end
  local sound = flutter.sound
  if sound and not simObjectExists(sound) then sound, flutter.sound = nil, nil end
  if core_replay.state.paused then
    if sound then
      sound:delete()
      flutter.sound = nil
    end
    return
  end
  local position = vehicle:getPosition() + vehicle:getNodePosition(flutter.node)
  if not sound then
    sound = Sim.upcast(createObject("SFXEmitter"))
    sound.canSave = false
    sound.playOnAdd = false
    sound.is3D = true
    sound:setTransform(MatrixF(true))
    sound:setField("track", 0, flutter.event)
    sound:setField("sourceGroup", 0, "AudioChannelPower")
    sound:registerObject("AstralFlutter_" .. Engine.generateUUID())
  end
  sound:setPosition(position)
  sound:setVolumePitchCT(flutter.level, 1, flutter.color, 0)
  if not flutter.sound then
    sound:play()
    flutter.sound = sound
    if not flutterReported then
      log("D", "astralOnboardAudio", "Replay flutter start on node " .. flutter.node .. " at " .. core_replay.getPositionSeconds())
      flutterReported = true
    end
  end
end

local function release()
  if emitter and simObjectExists(emitter) then emitter:delete() end
  emitter = nil
end

local function clear()
  release()
  vehicleId, cameraName, cameraNode, gain = nil, nil, nil, nil
  brakeDown, whineActive, fadeOutAt = false, false, nil
  whineSmoother:reset()
  simTime = 0
end

local function bind(id)
  local model = core_vehicle_manager.getVehicleData(id)
  local data = model and model.vdata
  if not data or not data.cameras then return end
  for _, config in pairs(data.controller or {}) do
    if config.fileName == "alternatorWhine" then
      for _, cam in pairs(data.cameras.onboard or {}) do
        if cam.name == config.camera and cam.camNodeID then
          vehicleId, cameraName, cameraNode = id, "onboard." .. cam.name, cam.camNodeID
          gain = 10 ^ (config.gainDb / 20)
          return
        end
      end
    end
  end
end

-- The microphone belongs to the current view, even if another camera recorded the run.
function M.sample(id, engineRPM, throttle, brake, fromReplay)
  if fromReplay ~= (core_replay.getState() == "playback") then return end
  if id ~= vehicleId then
    clear()
    bind(id)
    if fromReplay then simTime = core_replay.getPositionSeconds() end
  end
  rpm, replay = math.abs(engineRPM), fromReplay
  brakeDown = brake > 0
  if brakeDown then
    whineActive, fadeOutAt = true, nil
  elseif throttle > 0 and rpm >= fadeRPM then
    whineActive, fadeOutAt = false, nil
  elseif whineActive and throttle >= 1 then
    fadeOutAt = fadeOutAt or simTime + fullThrottleHoldSeconds
  else
    fadeOutAt = nil
  end
end

local function createEmitter(position)
  local sound = Sim.upcast(createObject("SFXEmitter"))
  sound.canSave = false
  sound:setTransform(MatrixF(true))
  sound:setField("filename", 0, "art/sound/engine/alternator_whine_6000.wav")
  sound:setField("sourceGroup", 0, "AudioChannelPower")
  sound.is3D = true
  sound.isLooping = true
  sound.playOnAdd = false
  sound.volume = 0
  sound:registerObject("AstralOnboard_" .. Engine.generateUUID())
  sound:setPosition(position)
  sound:play()
  return sound
end

function M.onPreRender(_, dtSim)
  if flutter then updateFlutter() end
  if not vehicleId then return end
  local now = replay and core_replay.getPositionSeconds() or simTime + dtSim
  local elapsed = now - simTime
  if elapsed < 0 then
    whineSmoother:reset()
    whineActive, fadeOutAt = brakeDown, nil
    elapsed = 0
  elseif fadeOutAt and now >= fadeOutAt then
    elapsed = now - fadeOutAt
    whineActive, fadeOutAt = false, nil
  end
  simTime = now

  local vehicle = be:getPlayerVehicle(0)
  local currentVehicle = vehicle and vehicle:getID() == vehicleId
  local audible = whineActive and currentVehicle and vehicle:getVelocity():length() > minSpeed
  local level = whineSmoother:get(audible and 1 or 0, elapsed)
  if not currentVehicle or core_camera.getActiveCamName(0) ~= cameraName then
    if emitter then release() end
    return
  end
  local position = vehicle:getPosition() + vehicle:getNodePosition(cameraNode)
  if not emitter then
    emitter = createEmitter(position)
  else
    emitter:setPosition(position)
  end
  local pitch = rpm * pulleyRatio / sampleAlternatorRPM
  local volume = gain * (rpm / 6000) * level
  local muted = replay and core_replay.state.paused
  emitter:setVolumePitchCT(muted and 0 or volume, pitch > 0 and pitch or 1, 0, 0)
end

function M.onReplayCoreEvent(event)
  if event.event == "playbackStarted" or event.event == "playbackStopped" or event.event == "loadedFileChanged" then
    flutterReported = nil
    clearFlutter()
    clear()
  end
end

function M.onVehicleDestroyed(id)
  if flutter and id == flutter.id then clearFlutter() end
  if id == vehicleId then clear() end
end

M.onVehicleSpawned = M.onVehicleDestroyed
function M.onClientEndMission()
  clearFlutter()
  clear()
end
M.onExtensionUnloaded = M.onClientEndMission
return M
