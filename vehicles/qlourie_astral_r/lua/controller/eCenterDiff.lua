-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this
-- file, You can obtain one at http://beamng.com/bCDDL-1.1.txt
local M = {}
M.type = "auxilliary"
M.relevantDevice = "transfercase"

-- math
local abs = math.abs
local min = math.min

local transfercase = nil
local transferType

-- common values
local minLockCoef
local lockRange
local basePreload
local clutchRatioSmoother
local handbrakeThreshold

-- active values
local preloadMultiplier
local steeringLockCut
local speedMapFactor
local throttleTravel
local throttleStart
local brakeTravel
local brakeStart
local lbThreshold
local lbThrottleGain
local lbBrakeGain
local coastStart

local blendDuration = 0.020
local mapNames = {"coast", "throttle", "brake"}
local mapWeights = {coast = 0, throttle = 0, brake = 0}
local mapBlendFrom = {coast = 0, throttle = 0, brake = 0}
local mapTarget
local mapBlendElapsed = 0
local throttleMidpoints, brakeMidpoints
local throttleMap, brakeMap
local throttleCurve, brakeCurve = {}, {}

local function clamp(value, min, max)
	return math.min(math.max(value, min), max)
end

local function steerLock(steer, speed)
    local normalSteer = abs(steer) ^ 0.74
    local clampSpeed = clamp(speed, 0, 140)
    local contributionSteer = clamp(lockRange * normalSteer * (1 - steeringLockCut), 0, 1)
    local speedFactor = clamp(1 - 0.9 * (clampSpeed / 140) * speedMapFactor, 0.1, 1)
    return contributionSteer * speedFactor
end

local function normalizePedal(input, start, travel)
    local span = (1 - start) * travel
    return clamp((input - start) / span, 0, 1)
end

local function calculateBrakeGain(input, exponent, steeringCut)
	local position = normalizePedal(input, brakeStart, brakeTravel)
	local gain = clamp(minLockCoef + lockRange * (1 - (1 - position) ^ exponent) - steeringCut, 0, 1)
	return gain, basePreload * preloadMultiplier * gain, position
end

local function applyLeftFoot(gain, preloadAdj, lbInput, lbGain)
	local lbInputNorm = clamp((lbInput - lbThreshold) / (1 - lbThreshold), 0, 1)
	gain = gain - lbInputNorm ^ 1.3 * lbGain * 0.4
	preloadAdj = preloadAdj - lbInputNorm ^ 0.8 * preloadAdj * lbGain
	return clamp(gain, 0, 1), clamp(preloadAdj, 0, basePreload * preloadMultiplier)
end

local function blendWeight(elapsed)
	local t = elapsed / blendDuration
	return t * t * (3 - 2 * t)
end

local function setExponent(curve, target, immediate)
	if immediate then
		curve.value = target
		curve.elapsed = blendDuration
	elseif target ~= curve.target then
		curve.from = curve.value
		curve.elapsed = 0
	end
	curve.target = target
end

local function updateExponent(curve, dt)
	if curve.elapsed < blendDuration then
		curve.elapsed = min(curve.elapsed + dt, blendDuration)
		curve.value = lerp(curve.from, curve.target, blendWeight(curve.elapsed))
	end
	return curve.value
end

local function applyMaps(throttle, brake, immediate)
	throttleMap = clamp(throttle, 1, #throttleMidpoints)
	brakeMap = clamp(brake, 1, #brakeMidpoints)
	-- The JBeam values specify the curve output at half pedal travel.
	setExponent(throttleCurve, math.log(throttleMidpoints[throttleMap]) / math.log(0.5), immediate)
	setExponent(brakeCurve, math.log(1 - brakeMidpoints[brakeMap]) / math.log(0.5), immediate)

	local e = electrics.values
	e.centerDiffThrottleMap, e.centerDiffBrakeMap = throttleMap, brakeMap
	e.centerDiffThrottleExponent, e.centerDiffBrakeExponent = throttleCurve.value, brakeCurve.value
end

local function updateSimpleControlButtons()
	if not playerInfo.anyPlayerSeated then return end
	local setButton = extensions.ui_simplePowertrainControl.setButton
	setButton("astral_diff_throttle", "Center Diff THR " .. throttleMap, "astral_diff_throttle_" .. throttleMap,
		"FFAB6C", nil, string.format("controller.getControllerSafe('activeCenterDiff').setParameters({throttleMap=%d})", throttleMap % #throttleMidpoints + 1))
	setButton("astral_diff_brake", "Center Diff BRAKE " .. brakeMap, "astral_diff_brake_" .. brakeMap,
		"69D4F2", nil, string.format("controller.getControllerSafe('activeCenterDiff').setParameters({brakeMap=%d})", brakeMap % #brakeMidpoints + 1))
end

local function setParameters(parameters)
	local oldThrottle, oldBrake = throttleMap, brakeMap
	applyMaps(parameters.throttleMap or throttleMap + (parameters.throttleStep or 0),
		parameters.brakeMap or brakeMap + (parameters.brakeStep or 0))
	if throttleMap == oldThrottle and brakeMap == oldBrake then return end

	local side = throttleMap ~= oldThrottle and "throttle" or "brake"
	updateSimpleControlButtons()
	controller.getControllerSafe("gauge").displayPopupMessage("centerDiff", side, 1.6)
	guihooks.message({txt = "vehicle.astral.centerDiff.map", context = {throttle = throttleMap, brake = brakeMap}}, 1.6, "vehicle.astral.centerDiff")
end

local function updateMapWeights(activeMap, dt)
	if not mapTarget then
		mapTarget = activeMap
		mapBlendElapsed = blendDuration
		for _, name in ipairs(mapNames) do
			mapWeights[name] = name == activeMap and 1 or 0
			mapBlendFrom[name] = mapWeights[name]
		end
		return
	end

	if activeMap ~= mapTarget then
		mapTarget = activeMap
		mapBlendElapsed = 0
		for _, name in ipairs(mapNames) do
			mapBlendFrom[name] = mapWeights[name]
		end
	end

	if mapBlendElapsed < blendDuration then
		mapBlendElapsed = min(mapBlendElapsed + dt, blendDuration)
		local blend = blendWeight(mapBlendElapsed)
		for _, name in ipairs(mapNames) do
			local target = name == mapTarget and 1 or 0
			mapWeights[name] = lerp(mapBlendFrom[name], target, blend)
		end
	end
end

local function updateFixedStep(dt)
	if transferType == "active" then
		-- Get input value
		local throttle = electrics.values['throttle_input'] or 0
		local brake = electrics.values.brake_input or 0
		local handbrake = electrics.values.parkingbrake_input or 0
		local steer = electrics.values['steering_input'] or 0
		local speed = (electrics.values.wheelspeed or 0) * 3.6

		-- Calculate steering lock map using steering and speed
		local xLockCoef = steerLock(steer, speed)
		-- print(xLockCoef)

		local activeMap
		if throttle <= coastStart and brake <= coastStart then
			activeMap = "coast"
		elseif throttle > brake then
			activeMap = "throttle"
		else
			activeMap = "brake"
		end

		local coastGain = minLockCoef
		local small = basePreload * (1 - xLockCoef)
		local throttleExponent = updateExponent(throttleCurve, dt)
		local brakeExponent = updateExponent(brakeCurve, dt)
		local throttlePosition = normalizePedal(throttle, throttleStart, throttleTravel)
		local throttleGain = clamp(minLockCoef + lockRange * throttlePosition ^ throttleExponent - xLockCoef, 0, 1)
		local throttlePreload = small
		local brakeGain, brakePreload, brakePosition = calculateBrakeGain(brake, brakeExponent, xLockCoef)

		-- Apply each candidate's left-foot modifier before blending modes
		if throttle > coastStart and brake > coastStart then
			throttleGain, throttlePreload = applyLeftFoot(throttleGain, throttlePreload, brake, lbBrakeGain)
			brakeGain, brakePreload = applyLeftFoot(brakeGain, brakePreload, throttle, lbThrottleGain)
		end
		if handbrake > coastStart then
			activeMap = "brake"
			local handbrakeGain, handbrakePreload, handbrakePosition = calculateBrakeGain(handbrake, brakeExponent, xLockCoef)
			brakeGain = math.max(brakeGain, handbrakeGain)
			brakePreload = math.max(brakePreload, handbrakePreload)
			brakePosition = math.max(brakePosition, handbrakePosition)
		end
		updateMapWeights(activeMap, dt)

		local newLockCoef = mapWeights.coast * coastGain + mapWeights.throttle * throttleGain + mapWeights.brake * brakeGain
		local newPreload = mapWeights.coast * small + mapWeights.throttle * throttlePreload + mapWeights.brake * brakePreload
		newLockCoef = clamp(newLockCoef, 0, 1)
		newPreload = clamp(newPreload, 0, basePreload * preloadMultiplier)

		transfercase.lsdLockCoef = newLockCoef * 0.499
		transfercase.lsdRevLockCoef = transfercase.lsdLockCoef
		transfercase.lsdPreload = newPreload
		local e = electrics.values
		e.centerDiffThrottleExponent, e.centerDiffBrakeExponent = throttleExponent, brakeExponent
		e.centerDiffThrottlePosition, e.centerDiffBrakePosition = throttlePosition, brakePosition
		e.centerDiffSteeringCut = xLockCoef
		e.centerDiffMapTarget, e.centerDiffGain = activeMap, newLockCoef

	elseif transferType == "passive" then
		local input = electrics.values.parkingbrake_input or 0
		local handbrake = input > 0 and input >= handbrakeThreshold
		local clutchRatio = clutchRatioSmoother:get(handbrake and 0 or 1, dt)
		local clutchOverride = clamp(1 - clutchRatio ^ 1.2, 0, 1)

		local clutchInput = electrics.values['clutch_input'] or 0
		local autoClutch = clutchInput <= 0.01 and clutchOverride >= 0.01
		electrics.values.clutchOverride = autoClutch and clutchOverride or nil
	end
end

local function reset()
	mapTarget = nil
	mapBlendElapsed = 0
	if throttleMap then applyMaps(throttleMap, brakeMap, true) end
end

local function init(jbeamData)
	transfercase = powertrain.getDevice(jbeamData.transfercaseName)
	transferType = transfercase and jbeamData.transferType

	-- Get tuning data for active
	if transferType == "active" then
		minLockCoef = jbeamData.lockMap.minLockCoef or 0.1
		lockRange = 1 - minLockCoef
		steeringLockCut = jbeamData.lockMap.steeringLockCut or 0.4
		speedMapFactor = jbeamData.lockMap.speedMapFactor or 0.54
		throttleStart = jbeamData.lockMap.throttleStart or 0.15
		throttleTravel = jbeamData.lockMap.throttleTravel or 0.80
		brakeStart = jbeamData.lockMap.brakeStart or 0.15
		brakeTravel = jbeamData.lockMap.brakeTravel or 0.80
		lbThreshold = jbeamData.lockMap.lbThreshold or 0.10
		lbThrottleGain = jbeamData.lockMap.lbThrottleGain or 1
		lbBrakeGain = jbeamData.lockMap.lbBrakeGain or 1
		coastStart = jbeamData.lockMap.coastStart or 0.05
		basePreload = jbeamData.lockMap.basePreload or (20 * transfercase.gearRatio)
		preloadMultiplier = jbeamData.lockMap.preloadMultiplier or 25
		local lockMap = jbeamData.lockMap
		throttleMidpoints, brakeMidpoints = lockMap.throttleMidpoints, lockMap.brakeMidpoints
		throttleMap, brakeMap = lockMap.defaultThrottleMap, lockMap.defaultBrakeMap

		M.setParameters = setParameters
		M.updateSimpleControlButtons = updateSimpleControlButtons
		M.serialize = function()
			return {throttleMap = throttleMap, brakeMap = brakeMap}
		end
		M.deserialize = function(data)
			applyMaps(data.throttleMap or throttleMap, data.brakeMap or brakeMap, true)
			updateSimpleControlButtons()
		end
	elseif transferType == "passive" then
		local release = v.data.variables and v.data.variables["$hbRelease"]
		handbrakeThreshold = release and release.val or 0.4
		clutchRatioSmoother = newTemporalSmoothingNonLinear(24, 16, 1)
	end
	reset()
end

M.init = init
M.reset = reset
M.updateFixedStep = updateFixedStep

return M
