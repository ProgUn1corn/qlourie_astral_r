-- The hybrid controller publishes its selected maps before refreshing these buttons.
local M = {}
local selectors = {
  {kind = "kit", label = "E-KIT", reading = "astralHybridKitMap", color = "BDC8CD"},
  {kind = "regen", label = "E-REGEN", reading = "astralHybridRegenMap", color = "69D4F2"},
  {kind = "boost", label = "E-BOOST", reading = "astralHybridBoostMap", color = "FFAB6C"},
}

function M.update()
  local e = electrics.values
  if not playerInfo.anyPlayerSeated or e.astralHybridFitted ~= 1 then return end
  for _, selector in ipairs(selectors) do
    local index = e[selector.reading]
    local id = "astral_hybrid_" .. selector.kind
    extensions.ui_simplePowertrainControl.setButton(id, selector.label .. " " .. index,
      id .. "_" .. index, selector.color, nil,
      string.format("controller.getControllerSafe('astralHybrid').cycleMap('%s')", selector.kind))
  end
end

return M
