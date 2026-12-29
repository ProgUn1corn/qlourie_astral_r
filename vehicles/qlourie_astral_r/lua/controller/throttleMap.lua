-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt
local M = {}

local maps, tMap

local function calculateThrottleMap(x, a, k)
	if k == 0 then return x end
	return (1 - a) * (math.log(1 + k * x) / math.log(1 + k)) + a * x
end

local function selectMap(index)
	tMap = math.max(1, math.min(#maps, math.floor(index or 2)))
end

local function displayState()
	if not maps[tMap] then return end
	guihooks.message({txt = "vehicle.astral.throttle." .. tMap}, 2, "vehicle.throttleMap.map")
end

local function updateGFX()
	local map = maps[tMap]
	local cruise = electrics.values.cruiseControlActive
	if map and (not cruise or cruise == 0) then
		-- Arcade mode swaps the pedals when reversing.
		electrics.values.throttle = calculateThrottleMap(controller.mainController.throttle, map.a, map.k)
		-- print(tMap)
	end
end

local function init(jbeamData)
	maps = jbeamData.maps or {}
	if #maps == 0 then
		log("E", "throttleMap", "Missing ECU throttle maps. Using the original throttle input.")
	end
	selectMap(jbeamData.tMap)
	-- print(tMap)
end

local function setParameters(parameters)
	if parameters.tMap then
		selectMap(parameters.tMap)
		displayState()
	end
end

M.init = init
M.reset = nop
M.updateGFX = updateGFX
M.setParameters = setParameters
M.displayState = displayState

return M
