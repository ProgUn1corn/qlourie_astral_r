-- Build the sheet from the assembled car and the measurements of this exact PC.
local M = {}
local missing = '—'
local format = string.format

local function partName(part)
  local name = part.information and part.information.name
  return type(name) == 'string' and name or ''
end

local function nameContext(part)
  local name = part.information and part.information.name
  return type(name) == 'table' and name.ctx or {}
end

local function quantity(part, unit)
  return tonumber((partName(part):match('^(%d+%.?%d*)%s*' .. unit .. '$')))
end

local function matchingSlot(parts, prefix)
  local found
  for slot, selected in pairs(parts) do
    if selected ~= '' and slot:sub(1, #prefix) == prefix then
      assert(not found, 'Multiple installed parts for ' .. prefix)
      found = slot
    end
  end
  return found
end

local function rawValue(variables, name)
  local var = variables['$' .. name]
  return var and var.val
end

local function displayValue(variables, name)
  local var = variables['$' .. name]
  if not var then return end
  if var.min == var.minDis and var.max == var.maxDis then return var.val end
  local displayed = var.minDis + (var.val - var.min) * (var.maxDis - var.minDis) / (var.max - var.min)
  return tonumber(format('%.7f', displayed))
end

local function rampAngles(part, variables, side)
  local power, coast = partName(part):match('^(%d+)/(%d+)')
  power = rawValue(variables, 'powerRamp_' .. side) or tonumber(power)
  coast = rawValue(variables, 'coastRamp_' .. side) or tonumber(coast)
  if power and coast then return format('%g/%g', power, coast) end
end

local function fixedStopLength(beams, side)
  local left, right
  for _, beam in pairs(beams) do
    if beam.name == 'bumpstop_' .. side .. 'L' then left = beam.boundZone end
    if beam.name == 'bumpstop_' .. side .. 'R' then right = beam.boundZone end
  end
  if left and left == right then return left * 1000 end
end

local function gearLabel(part, model)
  if partName(part) == "WRC" then return "WRC" end
  local set = part.components and part.components.gearSet
  if not set then return partName(part) end
  local prefix = nameContext(part).prefix
  if prefix and not part.partName:match('_' .. model .. '$') then return prefix .. ' Type ' .. set end
  return 'Type ' .. set
end

local function crewNotes(parts, variables)
  local seat, kg = parts.Astral_seat, rawValue(variables, 'driver')
  if seat == 'Astral_seat2' and kg then
    local coDriver = rawValue(variables, 'coDriver') or 80
    return format('车手 %g kg，领航员 %g kg。', kg, coDriver), format('Driver %g kg, co-driver %g kg.', kg, coDriver)
  elseif seat == 'Astral_seat' and kg then
    return format('单座，车手 %g kg。', kg), format('Single seat, driver %g kg.', kg)
  elseif seat == 'Astral_seat2_occupant' then
    return '乘员测试座椅。', 'Occupant test seats.'
  end
end

local function helperRates(vdata)
  local rates = {}
  for _, b in pairs(vdata.beams) do
    -- The helper and its travel stop share the same endpoints.
    if (b.precompressionRange or 0) > 0 and b.beamSpring then
      local a, c = vdata.nodes[b.id1].name or '', vdata.nodes[b.id2].name or ''
      if a > c then a, c = c, a end
      local ax, side = a:match('^([fr])cl1([lr])$')
      if ax and c == ax .. 'he1' .. side then rates[ax .. side] = b.beamSpring / 1000 end
    end
  end
  local function rate(ax)
    if rates[ax .. 'l'] == rates[ax .. 'r'] then return rates[ax .. 'l'] end
  end
  return {F = rate('f'), R = rate('r')}
end

local function shimNotes(result, zh, en)
  local f, r = result.toeStep.F, result.toeStep.R
  if not (f and r and f.rodPerShim and r.rodPerShim) then return end
  local function rod(step, count)
    local n = math.floor(math.abs(step.rodPerShim) * count * 10 + 0.5)
    if n == 0 then return '0' end
    return format('%s%.1f', step.rodPerShim < 0 and '∓' or '±', n / 10)
  end
  local shim = result.variables['$camber_F'].step * 1000
  zh[#zh + 1] = '调整外倾垫片时，加厚看上方符号，减薄看下方符号。'
  en[#en + 1] = 'Use the top sign for thicker shims, the bottom for thinner shims.'
  for n = 1, 2 do
    zh[#zh + 1] = format('外倾垫片 ±%g mm，转向杆前 %s mm，后 %s mm。', shim*n, rod(f,n), rod(r,n))
    en[#en + 1] = format('Camber shim ±%g mm, tie rod F %s mm, R %s mm.', shim*n, rod(f,n), rod(r,n))
  end
end

local function fillMeasurements(result, side, rim, put, zh, en)
  local front = side == 'F'
  local stopped = result.stopped
  local left, right = stopped.wheels[side .. 'L'], stopped.wheels[side .. 'R']
  local function mean(key) return (left[key].mean + right[key].mean) / 2 end
  local toe = rim * (math.sin(math.rad(left.toe_deg.mean)) + math.sin(math.rad(right.toe_deg.mean))) / 2
  local roundedToe = math.floor(math.abs(toe) + 0.5)
  put(4, mean('camber_deg'))
  put(5, math.abs(toe) < 1 and 0 or (toe < 0 and -roundedToe or roundedToe))
  if front then put(6, mean('caster_deg')) end
  put(7, stopped.height_mm[front and 'front' or 'rear'].mean)
  put(8, mean('load_kg'))

  local geometry = result.geometry
  put(11, front and geometry.lengths[1])
  put(12, geometry.lengths[front and 2 or 3])
  put(19, geometry.perches[front and 1 or 2])

  local step = result.toeStep[side]
  if step then
    local degrees = math.abs(step.degrees)
    local mm = math.sin(math.rad(degrees)) * rim
    zh[#zh + 1] = format('%s转向杆 %+.1f mm，单轮向%s变化 %.2f mm（%.3f°）。',
      front and '前' or '后', step.step_mm, step.degrees >= 0 and '内' or '外', mm, degrees)
    en[#en + 1] = format('%s tie rod %+.1f mm, toe changes %.2f mm %s (%.3f°) per wheel.',
      front and 'Front' or 'Rear', step.step_mm, mm, step.degrees >= 0 and 'in' or 'out', degrees)
  end
end

function M.build(result, vdata)
  local parts, variables = result.parts, result.variables
  local model, surface = result.model, result.surface
  local hasHBSAdjuster = model == 'wrc17' or model == 'rally1'
  local springModel = model == 'rally1' and 'wrc17' or model
  local offset = hasHBSAdjuster and 1 or 0
  local cells = {}
  local function put(address, value)
    cells[address] = value and value ~= '' and value or missing
  end
  local function part(slot)
    return vdata.activePartsData[parts[slot]] or {}
  end
  local function raw(name) return rawValue(variables, name) end
  local function display(name) return displayValue(variables, name) end
  local crewZh, crewEn = crewNotes(parts, variables)
  local zh, en = {crewZh}, {crewEn}
  local helpers = helperRates(vdata)
  for _, side in ipairs({'F', 'R'}) do
    local front = side == 'F'
    local column = front and 'D' or 'F'
    local function axle(row, value) put(column .. row, value) end
    local function tune(name) return display(name .. '_' .. side) end
    local function sidePart(name) return part('Astral_' .. name .. '_' .. side) end
    local suspension = sidePart('group')
    axle(10, ({[0] = 'L', [1] = 'H'})[tune('armMount')])
    axle(13, tune('camber'))
    axle(14, tune('bumpsteer'))
    axle(17, quantity(part('Astral_spring_' .. side .. '_' .. springModel .. '_' .. surface), 'N/mm'))
    axle(18, helpers[side])
    local valve = partName(part('Astral_valving_' .. side .. '_' .. surface)):gsub(' Piston$', '')
    local damper = nameContext(suspension).model
    axle(20, damper and valve ~= '' and damper .. ' / ' .. valve)
    local bump, fast, rebound = tune('dampClicks_bump'), display('dampClicks_bump_' .. side .. '_fast'), tune('dampClicks_rebound')
    assert(bump and fast and rebound, 'Missing installed damper settings for ' .. tostring(suspension.partName))
    axle(21, format('%gc%gC%gR', bump, fast, rebound))
    if hasHBSAdjuster then
      axle(22, tune('dampClicks_stop'))
      axle(23, tune('dampPos_hystop'))
    elseif surface == 'tarmac' then
      axle(22, tune('dampPos'))
    else
      axle(22, fixedStopLength(vdata.beams, side))
    end
    axle(23 + offset, tune('dampGas'))

    local bar = sidePart('swaybar')
    local code = (bar.partName or ''):match('^Astral_swaybar_' .. side .. '_([lmh])$')
    local grade = ({l = 1, m = 2, h = 3})[code]
    local position = ({'L', 'M', 'H'})[raw('arbPoint_' .. side)]
    local diameter = quantity(bar, 'mm')
    axle(24 + offset, grade and position and diameter and format('#%d%s / Ø%g mm', grade, position, diameter))
    local slot = matchingSlot(parts, 'tire_' .. side .. '_')
    local tyre = nameContext(part(slot))
    local brand = tyre.type and tyre.type.ctx and tyre.type.ctx.brand
    if brand then brand = brand:match('([^.]+)$'):gsub('^Terrastride ', '') end
    if brand == 'Flux' and not tyre.compound then brand = 'Flux HYB11' end
    axle(26 + offset, brand and (tyre.compound and brand .. ' ' .. tyre.compound or brand))
    local size = slot and slot:match('([^_]+)$')
    axle(27 + offset, tyre.size and size and tyre.size .. ' / ' .. size)
    axle(28 + offset, raw(front and 'frontPSI' or 'rearPSI'))
    if sidePart('ballast').partName then axle(29 + offset, raw('ballastWeight' .. side))
    else axle(29 + offset, 0) end

    axle(32 + offset, rampAngles(sidePart('ramp'), variables, side))
    axle(33 + offset, raw('frictionFace_' .. side))
    axle(34 + offset, raw('lsdpreload_' .. side))
    axle(37 + offset, quantity(sidePart('brake'), 'mm'))
    axle(38 + offset, tune('brakeThickness'))
    axle(39 + offset, partName(sidePart('brake_pad')))
    axle(40 + offset, quantity(sidePart('brake_cylinder'), 'mm'))
    local inches = size and tonumber((size:lower():gsub('×', 'x'):match('^(%d+%.?%d*)%s*x')))
    assert(tyre.size and inches, 'Cannot establish rim diameter for toe measurement: ' .. tostring(slot))
    fillMeasurements(result, side, inches * 25.4, axle, zh, en)
  end
  shimNotes(result, zh, en)
  put('G6', result.stopped.wheelbase_mm.mean)
  put('D15', result.geometry.steering)
  put('G15', tonumber(format('%.0f', result.geometry.inner)))
  put('D' .. (30 + offset), raw('fuel'))
  local spare = part('Astral_spare')
  put('G' .. (30 + offset), not spare.partName and 0 or tonumber((partName(spare):match('^(%d+)%s'))))
  put('D' .. (35 + offset), gearLabel(part(matchingSlot(parts, 'Astral_gearratio_')), model))
  put('G' .. (35 + offset), partName(part('Astral_finaldrive')):gsub('x', ' × '))
  local frontBar, rearBar = require('astralBrakePressure')(vdata)
  put('I1', vdata.components.brakes.referencePressureBar)
  put('I2', raw('maxPressure'))
  put('D' .. (41 + offset), frontBar)
  put('F' .. (41 + offset), rearBar)
  local bias = raw('brakeBias')
  put('D' .. (42 + offset), bias)
  put('F' .. (42 + offset), bias and 1 - bias)
  put('D' .. (43 + offset), quantity(part('Astral_Bbrake_cylinder'), 'mm'))
  put('G' .. (43 + offset), display('hbLever'))
  if model == 'wrc17' then
    local center = vdata.activeCenterDiff or {}
    local active = center.transferType == 'active'
    local maps = center.lockMap or {}
    put('D49', active and maps.defaultThrottleMap)
    put('G49', active and maps.defaultBrakeMap)
    local settings = {
      D48 = 'torquesplit', G48 = 'minLock_C',
      D50 = 'lockThrottleStart_C', G50 = 'lockBrakeStart_C',
      D51 = 'lockThrottleTravel_C', G51 = 'lockBrakeTravel_C',
      D52 = 'leftAStart_C', G52 = 'preloadMultiplier_C',
      D53 = 'leftThrottleGain_C', G53 = 'leftBrakeGain_C',
      D54 = 'steeringLockCut_C', G54 = 'speedMapFactor_C',
      D55 = 'hbRelease',
    }
    for address, name in pairs(settings) do put(address, active and raw(name)) end
  elseif model == 'rally1' and result.hybrid then
    for map = 1, 3 do
      put('D' .. (47 + map), raw('stageBoostCoef' .. map))
      put('G' .. (47 + map), raw('stageRegenBrakeCoef' .. map))
    end
    put('D51', raw('hybridStageBoostKJ'))
  end
  return cells, {zh = table.concat(zh, '\n'), en = table.concat(en, '\n')}
end

return M
