local M = {type = "auxiliary"}
local engine
local avToRPM = 30 / math.pi

function M.init()
  engine = powertrain.getDevice("mainEngine")
  obj:queueGameEngineLua([[
    local hash = FS:hashFileSHA1("/lua/ge/extensions/astralOnboardAudio.lua")
    if not extensions.astralOnboardAudio or extensions.astralOnboardAudio.sourceHash ~= hash then
      extensions.reload("astralOnboardAudio")
      extensions.astralOnboardAudio.sourceHash = hash
    end
  ]])
end

function M.updateGFX()
  if not engine or not playerInfo.anyPlayerSeated then return end
  local e = electrics.values
  obj:queueGameEngineLua(string.format("extensions.astralOnboardAudio.sample(%d,%.3f,%.17g,%.17g,false)",
    obj:getID(), engine.outputAV1 * avToRPM, e.throttle_input or 0, e.brake_input or 0))
end

return M
