local M = {}

-- Vehicle materials have loaded by this hook. Keep the profile out of that
-- unordered scan so it can only bind after its 3D description exists.
function M.onPreVehicleSpawned(_, vehicle)
  if not vehicle or vehicle:getJBeamFilename() ~= "qlourie_astral_r" then return end
  if scenetree.findObject("AstralShiftProfile") then return end

  local description = scenetree.findObject("AstralShift3D")
  if not description then
    log("E", "astralShiftAudio", "Missing AstralShift3D before shift profile registration")
    return
  end

  loadJsonMaterialsFile("/vehicles/qlourie_astral_r/astral_shift_profile.datablocks.json")
  local profile = scenetree.findObject("AstralShiftProfile")
  if not profile then
    log("E", "astralShiftAudio", "Failed to register AstralShiftProfile")
    return
  end

  local bound = profile:getField("description", "")
  if bound ~= description:getName() and tonumber(bound) ~= description:getID() then
    log("E", "astralShiftAudio", "Unexpected shift sound description: " .. tostring(bound))
  else
    log("D", "astralShiftAudio", "AstralShiftProfile bound to AstralShift3D")
  end
end

return M
