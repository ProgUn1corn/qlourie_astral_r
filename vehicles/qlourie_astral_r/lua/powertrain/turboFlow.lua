-- This Source Code Form is subject to the terms of the bCDDL, v. 1.1.
-- If a copy of the bCDDL was not distributed with this file,
-- you can obtain one at http://beamng.com/bCDDL-1.1.txt

local M = {isExisting = true, turboAV = 0, astralSampleVersion = 12}
local min, max, floor = math.min, math.max, math.floor
local avToRPM, rpmToAV, psiToPa = 30 / math.pi, math.pi / 30, 6894.757293178
local standardPa = 101325

local restrictorCd, throttleCd = 0.985, 0.51
local chargeTemperatureK, exhaustCp = 320, 1150
local chargeRT = 287 * chargeTemperatureK
local turbinePeakEfficiency, turbineSpeedRatio = 0.70, 0.68
local alsMaxTemperatureK, alsHeatEfficiency = 1270, 0.65

local engine, spec, exhaustCurve, efficiency, maxRPM, baseBoostPa
local inlet, manifold, opening, massFlow, previousDP
local wear, frictionDamage, turbineHealth
local spin, whineSound, hissSound, flutterSound
local flutterGain = 10^(3 / 20)
local flutterPeriod, flutterSamples, lastInlet, flutterLevel, flutterPeak, flutterPlaying
local onSample
local state = {}
local compressorMap, filling, fullLoad, fullLoadEnd
local maxManifoldPa, boostReservePa
local manifoldLitres, pipeLitres, displacementLitres, closedArea, fullFlow, throat
local turbineRadius, turbineCapacity, exhaustJPerKg, coldWindage, hotWindage

local function blend(a, b, t) return a + (b - a) * t end

-- Columns 1 and 2 are corrected shaft speed and surge flow, respectively.
local function compressorSegment(value, column)
  local i = 2
  while i < #compressorMap and value > compressorMap[i][column] do i = i + 1 end
  local a, b = compressorMap[i - 1], compressorMap[i]
  return a, b, linearScale(value, a[column], b[column], 0, 1), i == 2
end

local function surgeSpeed(flow)
  local a, b, t, first = compressorSegment(flow, 2)
  return blend(a[1], b[1], first and math.sqrt(t) or t)
end

-- Smooth shut-off head below surge. Reverse flow sees the backflow resistance of the impeller.
local function compressor(speed, flow)
  local a, b, t, first = compressorSegment(speed, 1)
  if first then t = t * t end
  local surge, peak = blend(a[2], b[2], t), blend(a[3], b[3], t)
  local peakEta = blend(a[8], b[8], t)
  local surgeEta = 0.86 * peakEta
  if flow < surge then
    local x = surge > 0 and max(flow, 0) / surge or 0
    local headLoss = 0.26 * min(1, ((peak - 1) / 1.35)^2)
    local pr = 1 + (peak - 1) * (1 - headLoss * (1 - x * x * (3 - 2 * x)))
    return pr + 0.00012 * min(flow, 0)^2, surgeEta, pr, surge
  end
  local mid, prMid = blend(a[4], b[4], t), blend(a[5], b[5], t)
  if flow < mid then
    local x = (flow - surge) / (mid - surge)
    local pr = blend(peak, prMid, x * x)
    return pr, blend(surgeEta, peakEta, x), pr, surge
  end
  local edge = blend(a[6], b[6], t)
  local x2 = min((flow - mid) / (edge - mid), 1)^2
  local pr = blend(prMid, blend(a[7], b[7], t), x2)
  return pr - 0.000025 * max(flow - edge, 0)^2, peakEta * (1 - 0.23 * x2), pr, surge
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

local function flowArea(u, m, flow)
  local pressureHead = 2*m < u and 0.5*u or math.sqrt(m * (u - m))
  return flow / (fullFlow * pressureHead)
end

local function ratedBoostPa(ambient)
  if maxManifoldPa then return max(0, maxManifoldPa - ambient) end
  return baseBoostPa
end

-- Road and RX Wet specify gauge pressure in psi before the full-load RPM curve.
function M.getFullLoadBoostPa(rpm, ambient, mapBoostPsi)
  local rated = ratedBoostPa(ambient)
  local target = (mapBoostPsi and mapBoostPsi * psiToPa or rated) * (fullLoad[rpm] or fullLoadEnd)
  if maxManifoldPa then target = min(target, max(0, rated - boostReservePa)) end
  return target
end

local function torqueCoef(rpm, gauge, ambient)
  -- Stock base torque already scales with density. Apply the rally gain to boost relative to local pressure.
  local calibrated = maxManifoldPa and gauge / ambient * standardPa or gauge
  return 1 + 0.0000087 * calibrated * (efficiency[rpm] or 0)
end

local function throttleValve(dt, area)
  local target = math.acos(clamp((1 - area) / (1 - closedArea), 0, 1)) * 2 / math.pi
  local last = state.plate or target
  -- Use the engine actuator rates for both pedal and charge-control commands.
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

-- Combining the two pressure-ratio square roots changes the expansion exponent to -1/8.
local function turbineTorque(flow, temperature, ambient, av)
  local ratio = flow * 101325 / (ambient * turbineCapacity)
  local jet = math.sqrt(2 * exhaustCp * temperature * (1 - (1 + ratio^2 * temperature / 288.15)^(-0.125)))
  return flow * turbineRadius * (turbinePeakEfficiency / turbineSpeedRatio) * (jet - av * turbineRadius / (2 * turbineSpeedRatio))
end

local function intake(dt, ambient, rpm, load)
  local pump = rpm * displacementLitres * (filling[rpm] or 0) / 120
  local demand, pedal = clamp(engine.throttle, 0, 1), clamp(engine.requestedThrottle, 0, 1)
  local airT = powertrain.currentEnvTemperature
  local tempRatio = math.sqrt(airT / 302.78)
  local correctedPump = pump * 96180 * tempRatio / chargeRT
  local mapEndRPM = compressorMap[#compressorMap][1]
  M.requestALS(dt, state, rpm, M.turboAV * avToRPM, pedal, correctedPump, tempRatio, surgeSpeed, mapEndRPM)
  -- The physical plate already has its own travel limit. Aim at the ECU request on opening.
  if state.launchControl or (not engine.revLimiterActive and not state.ignitionCut and engine.ignitionCoef > 0) then
    demand = max(demand, pedal)
  end
  local overrunAbs
  state.inletTargetPa, state.manifoldTargetPa, overrunAbs = M.pressureTargets(demand, (pump / fullFlow)^2, state, rpm, tempRatio)
  if not inlet then inlet, manifold = ambient, ambient end
  -- Size the overrun opening for choked flow at the current charge-pipe pressure.
  local idleRPM = max(engine.idleAV, engine.idleAVOverwrite) * avToRPM
  local overrunArea = 2 * pump * overrunAbs / (fullFlow * inlet)
  state.baseArea = linearScale(rpm - idleRPM, 300, 800, closedArea, max(closedArea, overrunArea))
  local requested = pump * (ambient + state.manifoldTargetPa)
  local pedalCos = math.cos(demand * math.pi * 0.5)
  local pedalArea = 1 - (1 - state.baseArea) * pedalCos
  -- Compare the pedal alone with the flow needed by the spinning compressor.
  local handoffArea
  state.tipInWeight = 0
  if state.tipInRatio then
    local areaPerPa = 2 * pump / (fullFlow * inlet)
    local coast = max(closedArea, areaPerPa * (overrunAbs - state.extraAirRatio * ambient))
    local driver = 1 - (1 - coast) * pedalCos
    local needed = areaPerPa * ambient * state.tipInRatio
    if needed > driver and inlet > ambient then
      handoffArea = needed
      -- Keep only the fraction of shaft control the pedal has yet to replace.
      state.tipInWeight = (needed - driver) / (needed - coast)
    else
      state.handoff = false
    end
  end

  -- ALS can hold the plate ahead of the pedal while demand is rising.
  local transferAllowed = state.allowTransfer and state.lastDemand and demand >= state.lastDemand
  state.lastDemand = demand
  local freshRequest = state.freshAirRatio * ambient * pump / (chargeRT * 1000)
  -- Keep bypass flow only until engine throughput replaces it during tip-in.
  local transferFlow
  if transferAllowed and state.freshFlow > freshRequest * 1000 then
    transferFlow = (state.freshFlow + state.engineFlow) * 0.001
  end
  -- The pipe can still be above target after the cylinders take all the bypass flow.
  -- Keep turbine drive until cylinder flow alone clears the compressor surge line.
  local unloading = transferFlow or (freshRequest == 0 and state.gateLimit)
  if transferAllowed and unloading and inlet > ambient + state.inletTargetPa and state.engineFlow > 0 then
    state.gateLimit = max(0, 1 - state.surgeFlow / state.engineFlow)
  else
    state.gateLimit = nil
  end

  local command
  command, state.feedbackPa, state.mapWeight = M.regulate(dt, inlet, manifold, demand, state)
  -- Open the gate across the last speed band. Never overwrite the integrated shaft speed.
  command = max(command, linearScale(M.turboAV * avToRPM, mapEndRPM, maxRPM, 0, 1))
  state.command = command
  local sonic = throat * ambient / math.sqrt(airT)
  local combustionJPerKg = exhaustJPerKg * load * (exhaustCurve[rpm] or 0)
  local windCold = coldWindage / (287 * airT)
  local windHot = hotWindage * ambient / 287
  local av = M.turboAV
  local freshSum, heatSum, exhaustSum, availableSum = 0, 0, 0, 0
  local exhaustT = chargeTemperatureK + combustionJPerKg / exhaustCp
  local heatLimitK = state.launch and spec.launchExhaustK or alsMaxTemperatureK
  local heatLimitJPerKg = exhaustCp * (heatLimitK - chargeTemperatureK)
  local steps = max(1, floor(dt * 2000 + 0.5))
  local h = dt / steps
  local a, b = h / pipeLitres, h / (manifoldLitres + h * pump)
  local flowSum, throttleSum, watts, reverse, cylSum = 0, 0, 0, 0, 0
  local torqueSum, dragSum, bearingSum, windSum = 0, 0, 0, 0
  local p1, pr, eta, surge, minFlow, maxFlow = ambient, 1, 0, 0, massFlow, massFlow
  local peakManifold = 0

  for i = 1, steps do
    local ratio = massFlow / sonic
    p1 = ambient * (1 - 0.045 * ratio * math.abs(ratio))
    local corrected = massFlow * 1000 * tempRatio * 96180 / p1
    local workRatio
    pr, eta, workRatio, surge = compressor(av * avToRPM / tempRatio, corrected)
    -- Duct momentum and the restrictor sonic limit. Pressure losses reverse with flow.
    local dp = p1 * pr - inlet - 4000 * ratio * math.abs(ratio)
    massFlow = min(sonic, massFlow + h * spec.ductAreaOverLength * dp)
    local fresh = 0
    if (freshRequest > 0 or transferFlow) and inlet > ambient then
      -- A fresh-air valve feeds the exhaust directly. Limit delivery by available pressure head.
      local capacity = turbineCapacity * math.sqrt((inlet^2 - ambient^2) * 288.15 / exhaustT) / 101325
      local cylinderFlow = pump * manifold / (chargeRT * 1000)
      local bypass = freshRequest
      if transferFlow then
        bypass = max(bypass, min(state.freshFlow * 0.001, transferFlow - cylinderFlow))
        -- Convert excess pipe pressure to kg/s over this control step, down to the inlet target.
        local excess = min(-dp, inlet - ambient - state.inletTargetPa)
        if excess > 0 then bypass = bypass + excess * pipeLitres / (chargeRT * 1000 * dt) end
      end
      fresh = min(bypass, max(0, capacity - cylinderFlow))
    end
    local up = inlet + a * (massFlow - fresh) * chargeRT * 1000
    local down = manifold * (1 - b * pump)
    -- Invert the same end-of-step pressure balance as valveFlow for the requested cylinder flow.
    local u, m = up - a * requested, down + b * requested
    local area = u > m and min(pedalArea, flowArea(u, m, requested)) or pedalArea
    if handoffArea then area = max(area, handoffArea) end
    local valve = throttleValve(h, area)
    local flow = up >= down and valveFlow(up, down, a, b, valve) or -valveFlow(down, up, b, a, valve)
    inlet, manifold = up - a * flow, down + b * flow
    peakManifold = max(peakManifold, manifold)
    local cyl = pump * manifold / (chargeRT * 1000)

    -- Off-map estimate of impeller work during backflow, excluding passive duct losses.
    local workFlow = massFlow >= 0 and massFlow or -0.16 * massFlow
    local power = workFlow * 1005 * airT * (workRatio^(2/7) - 1) / eta
    local exhaustFlow = cyl + fresh
    -- Fresh air adds mass but carries no combustion heat.
    local combustionW = cyl * combustionJPerKg
    local availableW = min(spec.maxAntilagPower, max(0, exhaustFlow * heatLimitJPerKg - combustionW))
    local heat = state.heatDemand * availableW
    if state.overrunHeatW > 0 then
      heat = max(heat, min(state.overrunHeatW, state.heatCap * availableW))
    end
    exhaustT = chargeTemperatureK + (exhaustFlow > 0 and (combustionW + heat) / (exhaustFlow * exhaustCp) or 0)
    availableSum = availableSum + availableW
    local wind = (windCold * p1 + windHot / exhaustT) * av^2
    local drag = (av > 0 and power / av or 0) + wind
    local friction = spec.frictionCoef * av * wear * frictionDamage
    opening = opening + clamp(command - opening, -M.wastegateRate * h, M.wastegateRate * h)
    local turbine = turbineTorque(exhaustFlow * (1 - opening), exhaustT, ambient, av) * turbineHealth
    local netTorque = turbine - drag - friction
    av = max(0, av + h * netTorque / spec.inertia)

    -- A choked restrictor can hold the flow flat while the manifold refills, with no next trough.
    if massFlow < 0 and inlet > ambient then
      state.surging = true
    elseif state.surging and massFlow > 0 then
      local recovered = massFlow >= sonic and (flow / (chargeRT * 1000) + fresh >= sonic
        or (flow >= pump * manifold and netTorque >= 0))
      if (previousDP < 0 and dp >= 0) or recovered or inlet <= ambient then state.surging = false end
    end
    previousDP = dp
    flowSum, throttleSum = flowSum + massFlow, throttleSum + flow
    heatSum, freshSum, exhaustSum = heatSum + heat, freshSum + fresh, exhaustSum + exhaustT
    torqueSum, dragSum, bearingSum = torqueSum + turbine, dragSum + drag, bearingSum + friction
    watts, windSum, cylSum = watts + power, windSum + wind, cylSum + cyl
    reverse, minFlow, maxFlow = reverse - min(massFlow, 0), min(minFlow, massFlow), max(maxFlow, massFlow)
  end
  if state.overrunHeatW > 0 and availableSum > 0 then
    state.heatDemand = heatSum / availableSum
    electrics.values.alsCoef = state.heatDemand
  end
  M.turboAV = av
  state.manifoldPeakPa = peakManifold
  state.compressorKW, state.compressorFlow = watts * 0.001 / steps, flowSum * 1000 / steps
  state.throttleFlow, state.engineFlow = throttleSum / (chargeRT * steps), cylSum * 1000 / steps
  state.turbine, state.drag, state.friction = torqueSum / steps, dragSum / steps, bearingSum / steps
  state.airTransfer = transferFlow and freshSum / steps > freshRequest
  state.freshFlow, state.heatW, state.exhaustK = freshSum * 1000 / steps, heatSum / steps, exhaustSum / steps
  M.launchExhaustLoad = state.launch and min(1, (cylSum * combustionJPerKg + heatSum) / (steps * spec.maxExhaustPower)) or 0
  state.chargeRate = (state.compressorFlow - state.engineFlow - state.freshFlow) * chargeRT / (pipeLitres + manifoldLitres)
  state.correctedSurge = surge
  state.surgeFlow = surge * p1 / (tempRatio * 96180)
  state.compressorInPa, state.pressureRatio, state.compressorEta = p1, pr, eta
  state.reverseFlow, state.restrictorFlow = reverse * 1000 / steps, sonic * 1000
  state.minFlow, state.maxFlow, state.windage = minFlow * 1000, maxFlow * 1000, windSum / steps
end

local function resetFlutter()
  flutterSamples, lastInlet, flutterLevel, flutterPeak, flutterPlaying = {}, nil, 0, 0, false
  electrics.values.astralFlutter = 0
  if flutterSound then obj:setVolumePitchCT(flutterSound, 0, 1, spec.flutterSoundVolumeCoef, 0) end
end

local function sampleFlutter(dt, ambient)
  local pressureSwing = math.abs(inlet - (lastInlet or inlet))
  lastInlet = inlet
  local surge = state.surging or state.reverseFlow > 0
  if not surge and #flutterSamples == 0 then return end

  local boost = ratedBoostPa(ambient)
  local level = boost > 0 and clamp((inlet - ambient) / boost, 0, 1) or 0
  if not state.surging then
    -- Convert the pressure swing to equivalent pipe flow in g/s.
    local pipeFlow = pressureSwing * pipeLitres / (chargeRT * dt)
    local pulse = math.sqrt(pipeFlow * (state.maxFlow - state.minFlow))
    local deficit = max(0, state.surgeFlow - state.minFlow)
    local strength = state.reverseFlow + min(pulse, deficit)
    level = level * (state.surgeFlow > 0 and min(1, strength / state.surgeFlow) or 0)
  end

  -- Measure RMS over one charge-pipe oscillation, retaining the attack between graphics frames.
  local energy, count = level * level, math.ceil(flutterPeriod / dt)
  for i = #flutterSamples, count, -1 do flutterSamples[i] = nil end
  for i = #flutterSamples, 1, -1 do
    energy = energy + flutterSamples[i]
    flutterSamples[i + 1] = flutterSamples[i]
  end
  flutterSamples[1] = level * level
  if energy == 0 then flutterSamples = {} end
  flutterLevel = max(level, math.sqrt(energy / count))
  flutterPeak = max(flutterPeak, flutterLevel)
end

local function updateFixedStep(dt)
  local e = electrics.values
  local ambient = powertrain.currentEnvPressure
  local rpm = floor(max(engine.outputAV1 * avToRPM, 0))
  -- Trapezoidal step average of combustion load, before the stock exhaust smoother.
  local current = engine.instantEngineLoad
  local load = (current + (state.lastLoad or current)) * 0.5
  state.lastLoad = current
  -- combustionEngine consumes a one-step ignition cut before calling updateFixedStep.
  state.ignitionCut = engine.ignitionCutTime > 0 or engine.revLimiterIgnitionCut or engine.launchIdleCut
  M.lastIgnitionCut = state.ignitionCut
  if state.ignitionCut or engine.isStalled or engine.ignitionCoef <= 0 or engine.isDisabled or not engine.hasFuel then
    load, state.lastLoad = 0, 0
  end
  intake(dt, ambient, rpm, load)
  if flutterSound then sampleFlutter(dt, ambient) end
  state.fuelW = state.heatW / alsHeatEfficiency
  engine.spentEnergy = engine.spentEnergy + state.fuelW * dt
  -- Four-stroke pumping work saved by the extra overrun opening, per radian of crank travel.
  local pumping = ambient * state.extraAirRatio * displacementLitres * 0.001 / (4 * math.pi)
  engine:setAntilagCoef(engine.engineBrakeTorque > 0 and pumping / engine.engineBrakeTorque or 0)
  e.alsActive = e.alsCoef > 0 and state.heatW > 0
  M.alsHeatRatio = e.alsActive and state.heatW / spec.maxAntilagPower or 0

  local gauge = manifold - ambient
  -- Stock engine torque already includes throttling. Keep only the turbo's own low-speed loss.
  local applied = max(gauge, min(0, inlet - ambient))
  engine.forcedInductionCoef = torqueCoef(rpm, applied, ambient)
  e.turboBoost, e.turboBoostMax = gauge / psiToPa, ratedBoostPa(ambient) / psiToPa
  e.throttleInletPressurePa, e.manifoldPressurePa = inlet, manifold
  state.opening = opening
  if onSample then onSample(dt, state, load) end
end

local function updateGFX(dt)
  local e, heat = electrics.values, engine.thermals
  local temp = heat.exhaustTemperature + heat.oilTemperature + (heat.coolantTemperature or 0)
  state.hot = temp > spec.damageThresholdTemperature
  if state.hot then
    frictionDamage = frictionDamage + 0.001 * dt * (temp - spec.damageThresholdTemperature)
    damageTracker.setDamage("engine", "turbochargerHot", true)
  end

  if flutterSound then
    local level = max(flutterPeak, flutterLevel) * spec.turboSizeCoef * flutterGain
    e.astralFlutter = level
    flutterPeak = 0
    if level > 0 or flutterPlaying then
      obj:setVolumePitchCT(flutterSound, level, 1, spec.flutterSoundVolumeCoef, 0)
      if level > 0 and not flutterPlaying then
        obj:cutSFX(flutterSound)
        obj:playSFX(flutterSound)
      end
      flutterPlaying = level > 0
    end
  end

  local rpm = M.turboAV * avToRPM
  spin = spin + rpm * dt
  e.turboRPM, e.turboRpmRatio, e.turboSpin = rpm, 580 * rpm / maxRPM, (spin * 0.1) % 360
  if streams.willSend("forcedInductionInfo") then
    gui.send("forcedInductionInfo", {
      rpm = rpm, coef = engine.forcedInductionCoef, turboTemp = temp, antilagCoef = e.alsCoef,
      boost = e.turboBoost * psiToPa * 0.001, maxBoost = e.turboBoostMax * psiToPa * 0.001,
      exhaustPower = state.turbine * 100, friction = state.friction * 100, backpressure = state.drag * 100,
      bovEngaged = 0, wastegateFactor = 1 - opening
    })
  end
end

local function initSounds()
  local node = engine.engineNodeID
  whineSound = obj:createSFXSource(spec.whineLoopEvent, "AudioDefaultLoop3D", "TurboWhine", node)
  hissSound = obj:createSFXSource(spec.hissLoopEvent, "AudioDefaultLoop3D", "TurboHiss", node)
  flutterSound = obj:createSFXSource2(spec.flutterSoundFileName, "AudioDefaultLoop3D", "Flutter", node, 0)
  flutterPeriod = 2 * math.pi * math.sqrt(pipeLitres * 0.001 / (chargeRT * spec.ductAreaOverLength))
  resetFlutter()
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
  resetFlutter()
  previousDP = 0
  wear, frictionDamage, turbineHealth = 1, 1, 1
  M.launchExhaustLoad, M.lastIgnitionCut = 0, false
  M.alsHeatRatio = 0
  state = {freshFlow = 0, surging = false, turbine = 0, friction = 0, drag = 0}
  inlet, manifold, massFlow = nil, nil, 0
  e.turboBoost, e.turboBoostMax = 0, ratedBoostPa(powertrain.currentEnvPressure) / psiToPa
  e.turboRPM, e.turboRpmRatio, e.turboSpin = 0, 0, 0
  e.throttleInletPressurePa, e.manifoldPressurePa = nil, nil
  damageTracker.setDamage("engine", "turbochargerHot", false)
  damageTracker.setDamage("engine", "turbochargerDamaged", false)
end

local function init(device, data)
  engine, spec = device, data
  displacementLitres = v.data[engine.name].displacementLitres
  compressorMap, filling = spec.compressorMap, createCurve(spec.volumetricEfficiency)
  baseBoostPa = v.data.eWasteGate.baseBoostPsi and v.data.eWasteGate.baseBoostPsi * psiToPa
  maxManifoldPa, boostReservePa = v.data.eWasteGate.maxManifoldPressurePa, v.data.eWasteGate.boostReservePa
  -- Keep the ECU's linear calibration in both the static torque graph and the running engine.
  local boost = v.data.eWasteGate.fullThrottleBoostByRPM
  fullLoad, fullLoadEnd = {}, boost[#boost][2]
  for i = 2, #boost do
    local a, b = boost[i - 1], boost[i]
    for rpm = a[1], b[1] do fullLoad[rpm] = linearScale(rpm, a[1], b[1], a[2], b[2]) end
  end

  manifoldLitres, pipeLitres = spec.manifoldLitres, spec.chargePipeLitres
  closedArea = spec.closedThrottleArea
  fullFlow = math.pi * (spec.throttleBoreMm * 0.0005)^2 * throttleCd * math.sqrt(2 * chargeRT) * 1000
  throat = math.pi * (v.data.components.restrictorMm * 0.0005)^2 * restrictorCd * math.sqrt(1.4 / 287) * (2 / 2.4)^3
  exhaustJPerKg = spec.maxExhaustPower / (throat * 101325 / math.sqrt(288.15))

  turbineRadius, turbineCapacity = spec.turbineRadiusMm * 0.001, spec.turbineCapacity
  coldWindage = spec.backPressureCoef * (spec.impellerRadiusMm * 0.001)^5
  hotWindage = spec.backPressureCoef * turbineRadius^5
  maxRPM = spec.maxTurboRPM

  local exhaust, gain = {}, {}
  for i, row in ipairs(spec.engineDef) do
    exhaust[i], gain[i] = {row[1], min(row[3], 1)}, {row[1], row[2]}
  end
  exhaustCurve, efficiency = createCurve(exhaust), createCurve(gain)
  reset()
end

-- Static power graph uses the nominal full-load MAP, never the transient shaft speed.
function M.getTorqueCoefs()
  local coefs = {}
  for rpm in pairs(engine.torqueCurve) do
    if type(rpm) == "number" and rpm <= engine.maxRPM then
      local gauge = M.getFullLoadBoostPa(rpm, standardPa)
      coefs[rpm] = torqueCoef(rpm, gauge, standardPa)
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
M.initSounds, M.resetSounds, M.updateSounds = initSounds, resetFlutter, updateSounds
return M
