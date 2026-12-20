-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {isExisting = true, turboAV = 0, astralSampleVersion = 6}
local min, max, floor = math.min, math.max, math.floor
local avToRPM, rpmToAV, psiToPa = 30 / math.pi, math.pi / 30, 6894.757293178
local engine, spec, pressureCurve, exhaustCurve, efficiency, maxRPM
local inlet, manifold, opening, massFlow, pressureFilter, cutFilter
local wear, frictionDamage, turbineHealth
local flutter, flutterTimer, lastLoad, spin, whineSound, hissSound, flutterSound
local onSample
local state = {}
local compressorMap, filling, fullLoad, fullLoadEnd, legacyMaxRPM
local manifoldLitres, pipeLitres, chargeRT, closedArea, fullFlow, throat
local impellerRadius, turbineRadius, turbineCapacity, turbinePeak, bestSpeedRatio
local exhaustRise, exhaustCp = 0, 1150

local function blend(a, b, t) return a + (b - a) * t end

-- Smooth shut-off head below surge. Reverse flow sees the backflow resistance of the impeller.
local function compressor(speed, flow)
  local i = 2
  while i < #compressorMap and speed > compressorMap[i][1] do i = i + 1 end
  local a, b = compressorMap[i - 1], compressorMap[i]
  local t = min(1, (speed - a[1]) / (b[1] - a[1]))
  if i == 2 then t = t * t end
  local surge, peak = blend(a[2], b[2], t), blend(a[3], b[3], t)
  local eta = blend(a[8], b[8], t)
  if flow < surge then
    local x = surge > 0 and max(flow, 0) / surge or 0
    local headLoss = 0.26 * min(1, ((peak - 1) / 1.35)^2)
    local pr = 1 + (peak - 1) * (1 - headLoss * (1 - x * x * (3 - 2 * x)))
    return pr + 0.00012 * min(flow, 0)^2, eta, pr
  end
  local mid, prMid = blend(a[4], b[4], t), blend(a[5], b[5], t)
  local etaMid = blend(a[9], b[9], t)
  if flow < mid then
    local x = (flow - surge) / (mid - surge)
    local pr = blend(peak, prMid, x * x)
    return pr, blend(eta, etaMid, x), pr
  end
  local edge = blend(a[6], b[6], t)
  local x = (flow - mid) / (edge - mid)
  local pr = blend(prMid, blend(a[7], b[7], t), min(x, 1)^2)
  return pr - 0.000025 * max(flow - edge, 0)^2, blend(etaMid, blend(a[10], b[10], t), min(x, 1)^2), pr
end

-- Solve q = valve * sqrt(pDown * (pUp - pDown)) with both pressures at the end of the step.
local function valveFlow(up, down, a, b, valve)
  local limit = valve * up / (2 + valve * a)
  if down + b * limit <= limit / valve then return limit end
  local drop = up - down
  local c = 1 / valve^2 + b * (a + b)
  local d = (a + b) * down - b * drop
  return (math.sqrt(d*d + 4*c*down*drop) - d) / (2*c)
end

local function throttleValve(dt, demand, u, m, requestedFlow, baseArea)
  local area = 1 - (1 - baseArea) * math.cos(demand * math.pi * 0.5)
  if u > m then
    local pressureHead = 2*m < u and 0.5*u or math.sqrt(m * (u - m))
    area = min(area, requestedFlow / (fullFlow * pressureHead))
  end
  local target = math.acos(clamp((1 - area) / (1 - closedArea), 0, 1)) * 2 / math.pi
  local last = state.plate or target
  -- Engine demand already follows these rates. Apply them to charge-control overrides too.
  local travel = engine.throttleSmoother[target > last] * dt
  state.plateTarget = target
  state.plate = last + clamp(target - last, -travel, travel)
  -- Average the projected opening over the plate's angular sweep this step.
  local halfSweep = (state.plate - last) * math.pi * 0.25
  local meanCos = math.cos((state.plate + last) * math.pi * 0.25)
  if halfSweep ~= 0 then meanCos = meanCos * math.sin(halfSweep) / halfSweep end
  state.area = 1 - (1 - closedArea) * meanCos
  return fullFlow * state.area
end

-- Wheel speed ratio approximation for the turbine. Use charge passing through the engine.
local function turbineTorque(flow, temperature, ambient, av)
  local corrected = flow * math.sqrt(temperature / 288.15) * 101325 / ambient
  local expansion = math.sqrt(1 + (corrected / turbineCapacity)^2)
  local jet = math.sqrt(2 * exhaustCp * temperature * (1 - expansion^(-0.25)))
  return flow * turbineRadius * (turbinePeak / bestSpeedRatio) * (jet - av * turbineRadius / (2 * bestSpeedRatio))
end

local function intake(dt, ambient, rpm, load)
  local pump = rpm * spec.displacementLitres * (filling[rpm] or 0) / 120
  local demand, pedal = clamp(engine.throttle, 0, 1), clamp(engine.requestedThrottle, 0, 1)
  local airT = powertrain.currentEnvTemperature
  local tempRatio = math.sqrt(airT / 302.78)
  local correctedPump = pump * 96180 * tempRatio / chargeRT
  M.requestALS(dt, state, rpm, M.turboAV * avToRPM, pedal, demand, correctedPump, tempRatio, compressorMap)
  if state.launchControl then demand = max(demand, pedal) end
  local drop, overrunAbs
  state.inletTargetPa, state.manifoldTargetPa, drop, overrunAbs = M.pressureTargets(demand, (pump / fullFlow)^2, state)
  if not inlet then inlet, manifold = ambient, ambient end
  -- Size the overrun opening for choked flow at the current charge-pipe pressure.
  local idleRPM = max(engine.idleAV, engine.idleAVOverwrite) * avToRPM
  local overrunArea = 2 * pump * overrunAbs / (fullFlow * inlet)
  state.baseArea = linearScale(rpm - idleRPM, 300, 800, closedArea, max(closedArea, overrunArea))
  local requested = pump * (ambient + state.manifoldTargetPa + drop)
  local nextManifold = (manifold * manifoldLitres + requested * dt) / (manifoldLitres + dt * pump)
  local valve = throttleValve(dt, demand, inlet, nextManifold, requested, state.baseArea)
  local command
  command, state.feedbackPa, state.mapWeight = M.regulate(dt, inlet, manifold, demand, state)
  -- Open the gate across the last speed band. Never overwrite the integrated shaft speed.
  command = max(command, linearScale(M.turboAV * avToRPM, compressorMap[#compressorMap][1], maxRPM, 0, 1))
  state.command = command
  local sonic = throat * ambient / math.sqrt(airT)
  local baseT = spec.chargeTemperatureK + exhaustRise * load * (exhaustCurve[rpm] or 0)
  local windCold = spec.backPressureCoef * impellerRadius^5 / (287 * airT)
  local windHot = spec.backPressureCoef * turbineRadius^5 * ambient / 287
  local av = M.turboAV
  local freshRequest = state.freshAirRatio * ambient * pump / (chargeRT * 1000)
  local freshSum, heatSum, exhaustSum = 0, 0, 0
  local exhaustT = baseT
  local heatLimitK = state.launch and spec.launchExhaustK or spec.alsMaxTemperatureK
  local steps = max(1, floor(dt * 2000 + 0.5))
  local h = dt / steps
  local a, b = h / pipeLitres, h / (manifoldLitres + h * pump)
  local flowSum, throttleSum, watts, reverse, cylSum = 0, 0, 0, 0, 0
  local torqueSum, dragSum, bearingSum, windSum = 0, 0, 0, 0
  local p1, pr, eta, minFlow, maxFlow = ambient, 1, 0, massFlow, massFlow

  for i = 1, steps do
    local ratio = massFlow / sonic
    p1 = ambient * (1 - 0.045 * ratio * math.abs(ratio))
    local corrected = massFlow * 1000 * tempRatio * 96180 / p1
    local workRatio
    pr, eta, workRatio = compressor(av * avToRPM / tempRatio, corrected)
    -- Duct momentum and the restrictor sonic limit. Pressure losses reverse with flow.
    local dp = p1 * pr - inlet - 4000 * ratio * math.abs(ratio)
    massFlow = min(sonic, massFlow + h * spec.ductAreaOverLength * dp)
    local fresh = 0
    if freshRequest > 0 and inlet > ambient then
      -- A fresh-air valve feeds the exhaust directly. Limit delivery by available pressure head.
      local capacity = turbineCapacity * math.sqrt((inlet^2 - ambient^2) * 288.15 / exhaustT) / 101325
      fresh = min(freshRequest, max(0, capacity - pump * manifold / (chargeRT * 1000)))
    end
    local up = inlet + a * (massFlow - fresh) * chargeRT * 1000
    local down = manifold * (1 - b * pump)
    local flow = up >= down and valveFlow(up, down, a, b, valve) or -valveFlow(down, up, b, a, valve)
    inlet, manifold = up - a * flow, down + b * flow
    local cyl = pump * manifold / (chargeRT * 1000)

    -- Off-map estimate of impeller work during backflow, excluding passive duct losses.
    local workFlow = massFlow >= 0 and massFlow or -0.16 * massFlow
    local power = workFlow * 1005 * airT * (workRatio^(2/7) - 1) / eta
    local exhaustFlow = cyl + fresh
    local heat = 0
    exhaustT = baseT
    if (state.heatDemand > 0 or fresh > 0) and exhaustFlow > 0 then
      local mixedT = baseT + (spec.chargeTemperatureK - baseT) * fresh / exhaustFlow
      heat = state.heatDemand * min(spec.maxAntilagPower, exhaustFlow * exhaustCp * max(0, heatLimitK - mixedT))
      exhaustT = mixedT + heat / (exhaustFlow * exhaustCp)
    end
    local wind = (windCold * p1 + windHot / exhaustT) * av^2
    local drag = (av > 0 and power / av or 0) + wind
    local friction = spec.frictionCoef * av * wear * frictionDamage
    opening = opening + clamp(command - opening, -M.wastegateRate * h, M.wastegateRate * h)
    local turbine = turbineTorque(exhaustFlow * (1 - opening), exhaustT, ambient, av) * turbineHealth
    av = max(0, av + h * (turbine - drag - friction) / spec.inertia)
    flowSum, throttleSum = flowSum + massFlow, throttleSum + flow
    heatSum, freshSum, exhaustSum = heatSum + heat, freshSum + fresh, exhaustSum + exhaustT
    torqueSum, dragSum, bearingSum = torqueSum + turbine, dragSum + drag, bearingSum + friction
    watts, windSum, cylSum = watts + power, windSum + wind, cylSum + cyl
    reverse, minFlow, maxFlow = reverse - min(massFlow, 0), min(minFlow, massFlow), max(maxFlow, massFlow)
  end
  M.turboAV = av
  state.compressorKW, state.compressorFlow = watts * 0.001 / steps, flowSum * 1000 / steps
  state.throttleFlow, state.engineFlow = throttleSum / (chargeRT * steps), cylSum * 1000 / steps
  state.turbine, state.drag, state.friction = torqueSum / steps, dragSum / steps, bearingSum / steps
  state.freshFlow, state.heatW, state.exhaustK = freshSum * 1000 / steps, heatSum / steps, exhaustSum / steps
  state.chargeRate = (state.compressorFlow - state.engineFlow - state.freshFlow) * chargeRT / (pipeLitres + manifoldLitres)
  state.compressorInPa, state.pressureRatio, state.compressorEta = p1, pr, eta
  state.reverseFlow, state.restrictorFlow = reverse * 1000 / steps, sonic * 1000
  state.minFlow, state.maxFlow, state.windage = minFlow * 1000, maxFlow * 1000, windSum / steps
end

local function updateFixedStep(dt)
  local e = electrics.values
  local ambient = powertrain.currentEnvPressure
  local rpm = floor(max(engine.outputAV1 * avToRPM, 0))
  local load = e.launchActive == 1 and engine.engineLoad or engine.exhaustFlowCoef
  -- combustionEngine consumes a one-step ignition cut before calling updateFixedStep.
  state.ignitionCut = engine.ignitionCutTime > 0 or engine.stageLimiterCut
  if state.ignitionCut or engine.isStalled or engine.ignitionCoef <= 0 or engine.isDisabled or not engine.hasFuel then load = 0 end
  intake(dt, ambient, rpm, load)
  state.heatFraction = spec.maxAntilagPower > 0 and state.heatW / spec.maxAntilagPower or 0
  state.fuelW = state.heatW / spec.alsHeatEfficiency
  engine.spentEnergy = engine.spentEnergy + state.fuelW * dt
  -- Four-stroke pumping work saved by the extra overrun opening, per radian of crank travel.
  local pumping = ambient * state.extraAirRatio * spec.displacementLitres * 0.001 / (4 * math.pi)
  M.applyALS(state, pumping)

  -- The old shaft-to-boost curve is a CSV reference only.
  local raw = pressureCurve[min(legacyMaxRPM, floor(M.turboAV * avToRPM))] * psiToPa
  local filtered = pressureFilter:getUncapped(raw, dt)
  local gain = 0.0000087 * (efficiency[rpm] or 0)
  local gauge = manifold - ambient
  -- Stock engine torque already includes throttling. Keep only the turbo's own low-speed loss.
  local applied = max(gauge, min(0, inlet - ambient))
  engine.forcedInductionCoef = 1 + gain * applied
  e.turboBoost = gauge / psiToPa
  e.throttleInletPressurePa, e.manifoldPressurePa = inlet, manifold
  e.nativeBoostPsi = filtered / psiToPa
  state.opening = opening
  if onSample then onSample(dt, 1 + gain * filtered, state, load) end
end

local function updateGFX(dt)
  local e, heat = electrics.values, engine.thermals
  local temp = heat.exhaustTemperature + heat.oilTemperature + (heat.coolantTemperature or 0)
  state.hot = temp > spec.damageThresholdTemperature
  if state.hot then
    frictionDamage = frictionDamage + 0.001 * dt * (temp - spec.damageThresholdTemperature)
    damageTracker.setDamage("engine", "turbochargerHot", true)
  end

  local load = max(engine.instantEngineLoad, state.heatFraction)
  local cut = cutFilter:getUncapped((engine.ignitionCutTime > 0 or engine.stageLimiterCut) and 1 or 0, dt)
  local shouldFlutter = (load < 0.05 or lastLoad - load > 0.3 or max(engine.requestedThrottle, state.heatFraction) <= 0)
    and engine.revLimiterWasActiveTimer > 0.1 and cut <= 0
  flutterTimer = max(0, flutterTimer - dt)
  if shouldFlutter and not flutter and flutterTimer == 0 then
    local level = clamp(((inlet or powertrain.currentEnvPressure) - powertrain.currentEnvPressure) / (spec.wastegateStart * psiToPa), 0, 1) * spec.turboSizeCoef
    flutterSound = flutterSound or obj:createSFXSource2(spec.flutterSoundFileName, "AudioDefaultLoop3D", "Flutter", engine.engineNodeID, 0)
    obj:setVolumePitchCT(flutterSound, level, 1, spec.flutterSoundVolumeCoef, 0)
    obj:cutSFX(flutterSound)
    obj:playSFX(flutterSound)
    flutterTimer = 0.5
  elseif flutter and not shouldFlutter and flutterSound then
    obj:stopSFX(flutterSound)
  end
  flutter, lastLoad = shouldFlutter, engine.instantEngineLoad

  local rpm = M.turboAV * avToRPM
  spin = spin + rpm * dt
  e.turboRPM, e.turboRpmRatio, e.turboSpin = rpm, 580 * rpm / maxRPM, (spin * 0.1) % 360
  if streams.willSend("forcedInductionInfo") then
    gui.send("forcedInductionInfo", {
      rpm = rpm, coef = engine.forcedInductionCoef, turboTemp = temp, antilagCoef = state.heatFraction,
      boost = e.turboBoost * psiToPa * 0.001, maxBoost = spec.wastegateLimit * psiToPa * 0.001,
      exhaustPower = state.turbine * 100, friction = state.friction * 100, backpressure = state.drag * 100,
      bovEngaged = 0, wastegateFactor = 1 - opening
    })
  end
end

local function initSounds()
  local node = engine.engineNodeID
  whineSound = obj:createSFXSource(spec.whineLoopEvent, "AudioDefaultLoop3D", "TurboWhine", node)
  hissSound = obj:createSFXSource(spec.hissLoopEvent, "AudioDefaultLoop3D", "TurboHiss", node)
  engine:setSoundLocation("turbochargerwhine", "Turbo Whine", {node})
  engine:setSoundLocation("turbochargerhiss", "Turbo Hiss", {node})
end

local function updateSounds()
  if not whineSound or not hissSound then return end
  local speed = M.turboAV * 0.01 * rpmToAV
  obj:setVolumePitch(whineSound, speed * spec.whineVolumePer10kRPM, speed * spec.whinePitchPer10kRPM)
  obj:setVolumePitch(hissSound, max(0, (inlet or powertrain.currentEnvPressure) - powertrain.currentEnvPressure) / psiToPa * spec.hissVolumePerPSI, 1)
end

local function reset()
  local e = electrics.values
  M.turboAV, opening, spin = 0, 1, 0
  pressureFilter:reset()
  cutFilter:reset()
  flutter, flutterTimer, lastLoad = false, 0, 0
  wear, frictionDamage, turbineHealth = 1, 1, 1
  state = {heatFraction = 0, turbine = 0, friction = 0, drag = 0}
  inlet, manifold, massFlow = nil, nil, 0
  e.turboBoost, e.turboBoostMax = 0, spec.wastegateLimit
  e.turboRPM, e.turboRpmRatio, e.turboSpin = 0, 0, 0
  e.throttleInletPressurePa, e.manifoldPressurePa, e.nativeBoostPsi = nil, nil, nil
  damageTracker.setDamage("engine", "turbochargerHot", false)
  damageTracker.setDamage("engine", "turbochargerDamaged", false)
end

local function init(device, data)
  engine, spec = device, data
  compressorMap, filling = spec.compressorMap, createCurve(spec.volumetricEfficiency)
  local boost = v.data.eWasteGate.fullThrottleBoostByRPM
  fullLoad, fullLoadEnd = createCurve(boost), boost[#boost][2]
  manifoldLitres, pipeLitres = spec.manifoldLitres, spec.chargePipeLitres
  closedArea, chargeRT = spec.closedThrottleArea, 287 * spec.chargeTemperatureK
  fullFlow = math.pi * (spec.throttleBoreMm * 0.0005)^2 * spec.throttleCd * math.sqrt(2 * chargeRT) * 1000
  throat = math.pi * (spec.restrictorMm * 0.0005)^2 * spec.restrictorCd * math.sqrt(1.4 / 287) * (2 / 2.4)^3
  exhaustRise = spec.maxExhaustPower / (exhaustCp * throat * 101325 / math.sqrt(288.15))
  impellerRadius, turbineRadius = spec.impellerRadiusMm * 0.001, spec.turbineRadiusMm * 0.001
  turbineCapacity, turbinePeak, bestSpeedRatio = spec.turbineCapacity, spec.turbinePeakEfficiency, spec.turbineSpeedRatio
  maxRPM = spec.maxTurboRPM
  legacyMaxRPM = spec.pressurePSI[#spec.pressurePSI][1]
  pressureCurve = createCurve(spec.pressurePSI, true)
  local exhaust, gain = {}, {}
  for i, row in ipairs(spec.engineDef) do
    exhaust[i], gain[i] = {row[1], min(row[3], 1)}, {row[1], row[2]}
  end
  exhaustCurve, efficiency = createCurve(exhaust), createCurve(gain)
  pressureFilter = newTemporalSmoothing(200 * psiToPa, spec.pressureRatePSI * psiToPa)
  cutFilter = newTemporalSmoothing(1, 10)
  reset()
end

-- Static power graph uses the nominal full-load MAP, never the transient shaft speed.
function M.getTorqueCoefs()
  local coefs = {}
  for rpm in pairs(engine.torqueCurve) do
    if type(rpm) == "number" and rpm <= engine.maxRPM then
      local psi = spec.wastegateStart * (fullLoad[rpm] or fullLoadEnd)
      coefs[rpm] = 1 + 0.0000087 * psiToPa * psi * (efficiency[rpm] or 0)
    end
  end
  return coefs
end

function M.applyDeformGroupDamage(amount)
  local damage = clamp(amount / 0.01, 0, 1) * (spec.deformGroupDamageScaleCoef or 1)
  frictionDamage = frictionDamage + damage
  turbineHealth = max(0, turbineHealth - 0.1 * damage)
  damageTracker.setDamage("engine", "inductionSystemDamaged", true, true)
end

function M.setPartCondition(odometer, integrity)
  wear = linearScale(odometer, 30000000, 1000000000, 1, 2)
  if type(integrity) == "number" then
    frictionDamage = linearScale(integrity, 1, 0, 1, 20)
    turbineHealth = linearScale(integrity, 1, 0, 1, 0.2)
  else
    frictionDamage = integrity.damageFrictionCoef or 1
    turbineHealth = integrity.damageExhaustPowerCoef or 1
  end
end

function M.getPartCondition()
  local integrity = min(linearScale(frictionDamage, 1, 20, 1, 0), linearScale(turbineHealth, 1, 0.2, 1, 0))
  return integrity, {damageFrictionCoef = frictionDamage, damageExhaustPowerCoef = turbineHealth}
end

M.setAntilagCoef = nop -- Native engine callback. Exhaust heat is already included above.
function M.setAstralSample(callback) onSample = callback end
M.init, M.reset = init, reset
M.updateFixedStep, M.updateGFX = updateFixedStep, updateGFX
M.initSounds, M.resetSounds, M.updateSounds = initSounds, nop, updateSounds
return M
