-- Run with console.x64, with the Astral and the selected PC in a private userpath.
local lib = require('lua/console/console-lib')
lib.initConsole()
local be = initBeamEngine(2000)
local asphalt = assert(lib.readGroundModels().ASPHALT, 'Missing art/groundmodels.json')
local function setFloor(settings)
  local ground = lib.createGroundModel(settings)
  for _, name in ipairs({'ASPHALT', 'default', 'DEFAULT'}) do be:setGroundModel(name, ground) end
end
setFloor(asphalt)

-- The console loader skips these two game-only passes, including occupant nodes.
local engineHook = extensions.hook
extensions.hook = function(name, ...)
  if name == 'onJbeamLoadingPhase1' then
    local _, id, vehicle = ...
    require('jbeam/sections/occupantSlots').process(id, vehicle, {})
    require('jbeam/sections/camera').process(id, vehicle)
  end
  return engineHook(name, ...)
end

local vehiclePath = '/vehicles/qlourie_astral_r/'
local inputConfig = assert(jsonReadFile(vehiclePath .. '_setup_input.pc'), 'Missing _setup_input.pc')
local loader = require('jbeam/loader')
local function load(config)
  return assert(loader.loadVehicleStage1(1, vehiclePath, config), 'Unable to assemble this PC')
end
local bundle = load(deepcopy(inputConfig))
local result = {parts = {}, variables = bundle.vdata.variables, toeStep = {}}
local function recordParts(node, requestedTree)
  if node.id and type(node.id) == 'string' then
    local chosen = node.chosenPartName or ''
    result.parts[node.id] = chosen
    local flat = inputConfig.parts
    local wanted = requestedTree and requestedTree.chosenPartName
    if flat then wanted = flat[node.id] or flat[node.path] end
    if wanted == 'none' then wanted = '' end
    if wanted ~= nil then
      assert(wanted == chosen, 'Installed part unavailable: ' .. node.id .. ' = ' .. wanted)
    end
  end
  for id, child in pairs(node.children or {}) do
    recordParts(child, requestedTree and requestedTree.children and requestedTree.children[id])
  end
end
recordParts(bundle.config.partsTree, inputConfig.partsTree)
local model, surface = (result.parts.Astral_group_F or ''):match('^Astral_group_F_(%w+)_(%w+)$')
assert((model == 'wrc17' or model == 'rally2' or model == 'rally1') and (surface == 'tarmac' or surface == 'gravel'),
  'Expected WRC17, Rally2 or Rally1 tarmac/gravel front suspension')
assert(result.parts.Astral_group_R == 'Astral_group_R_' .. model .. '_' .. surface,
  'Front and rear suspension families differ')
result.model, result.surface = model, surface
result.hybrid = result.parts.Astral_dummy == 'Astral_hybrid_rally1'

-- Executed in the vehicle VM, where wheel forces, live positions and rest lengths are available.
local vehicleCommon = [=[
controller.mainController.setGearboxMode('realistic')
controller.mainController.shiftToGearIndex(0)
for _, key in ipairs({'brake','parkingbrake','steering','throttle'}) do input.event(key, 0, FILTER_DIRECT) end
local nodes, wheel = {}, {}
for id, node in pairs(v.data.nodes) do if node.name then nodes[node.name] = id end end
for _, w in pairs(wheels.wheels) do wheel[w.name] = w end
local corners = {'FL','FR','RL','RR'}
for _, name in ipairs(corners) do assert(wheel[name], 'Missing wheel ' .. name) end
local function pos(id) return obj:getNodePosition(id) end
local function basis()
  local f = vec3(obj:getDirectionVector())
  f.z = 0
  f:normalize()
  return f, f:cross(vec3(0, 0, 1)):normalized()
end
local function axle(name, right)
  local w = wheel[name]
  local a = (pos(w.node1) - pos(w.node2)):normalized()
  local sign = name:sub(2) == 'L' and -1 or 1
  if a:dot(right) * sign < 0 then a = -a end
  return a
end
local function toe(name, f, r)
  local a = axle(name, r)
  return math.deg(math.atan2(a:dot(f), math.abs(a:dot(r))))
end
local tick = 0
local function observe(callback)
  local original = wheels.updateWheelTorques
  wheels.updateWheelTorques = function(dt)
    original(dt)
    tick = tick + 1
    local completed = callback(dt)
    if completed then
      wheels.updateWheelTorques = original
      assert(jsonWriteFile(output, completed))
    end
  end
end
]=]

local geometryCommand = [=[
local beam = {}
for id, b in pairs(v.data.beams) do
  beam[b.id1 .. '/' .. b.id2] = id
  beam[b.id2 .. '/' .. b.id1] = id
end
local links = {{'fx2','fh1'}, {'fh3','st2'}, {'rh3','rx1'}}
local seats = {{'fcl1','fs2'}, {'rcl1','rs2'}}
local geo = {lengths = {}, perches = {0,0}, steering = assert(v.data.input.steeringWheelLock) * 2}
local count = 0
local function length(pair, rest)
  local sum = 0
  for _, side in ipairs({'l','r'}) do
    local a, b = assert(nodes[pair[1] .. side]), assert(nodes[pair[2] .. side])
    if rest then sum = sum + obj:getBeamRestLength(assert(beam[a .. '/' .. b]))
    else sum = sum + pos(a):distance(pos(b)) end
  end
  return sum * 500
end
observe(function()
  if tick >= 7200 and tick <= 8800 and tick % 400 == 0 then
    count = count + 1
    for i, pair in ipairs(seats) do geo.perches[i] = geo.perches[i] + length(pair, false) end
    if count == 1 then
      for i, pair in ipairs(links) do geo.lengths[i] = length(pair, true) end
    end
  elseif tick == 9000 or tick == 19000 then
    input.event('steering', tick == 9000 and -1 or 1, FILTER_DIRECT)
  elseif tick == 17000 or tick == 27000 then
    local left = tick == 17000
    assert(electrics.values.steering_input == (left and -1 or 1), 'Steering failed to reach full lock')
    local f, r = basis()
    local angle = math.abs(toe(left and 'FL' or 'FR', f, r))
    if left then geo.innerLeft = angle
    else
      geo.innerRight = angle
      geo.inner = (geo.innerLeft + angle) / 2
      for i, h in ipairs(geo.perches) do geo.perches[i] = h / count end
      return geo
    end
  end
end)
]=]

local alignmentCommand = [=[
local sums, n = {F = 0, R = 0}, 0
observe(function()
  if tick >= 9000 and tick <= 12000 and tick % 250 == 0 then
    local f, r = basis()
    for _, k in ipairs(corners) do
      assert(wheel[k].downForceRaw > 0, 'No wheel load: ' .. k)
      local key = k:sub(1,1)
      sums[key] = sums[key] + toe(k, f, r)
    end
    n = n + 2
    if tick == 12000 then return {F = sums.F / n, R = sums.R / n} end
  end
end)
]=]

local coastCommand = [=[
local towNodes = {'a20','a23','a8','a11'}
local heightNodes = {'fg3l','fg3r','rg1l','rg1r'}
local function mass()
  local total = 0
  for id in pairs(v.data.nodes) do total = total + obj:getNodeMass(id) end
  return total
end
local towMass = mass()
local hybrid = controller.getController('astralHybrid')
local state, clock, stamp, integral = 'settle', 0, 0, 0
local stoppedAt, rolling, stopped = nil, {}, {}
local phaseX, phaseY = {0,0,0,0}, {0,0,0,0}
local function change(nextState) state, stamp, integral = nextState, clock, 0 end
local function sample(f, r, stationary)
  local row = {}
  for i, name in ipairs(heightNodes) do row[i] = 1000 * (obj:getPosition().z + pos(nodes[name]).z) end
  row[5], row[6] = (row[1] + row[2]) / 2, (row[3] + row[4]) / 2
  for i, key in ipairs(corners) do
    local w, a = wheel[key], axle(key, r)
    local across = math.abs(a:dot(r))
    local wd = v.data.wheels[w.cid]
    local axis = pos(wd.steerAxisUp) - pos(wd.steerAxisDown)
    row[#row+1] = math.deg(math.atan2(-a.z, across))
    row[#row+1] = math.deg(math.atan2(a:dot(f), across))
    row[#row+1] = math.deg(math.atan2(-axis:dot(f), axis.z))
    row[#row+1] = w.downForceRaw / 9.81
    if stationary then
      local spoke = pos(w.nodes[1]) - (pos(w.node1) + pos(w.node2)) * 0.5
      spoke = spoke - a * spoke:dot(a)
      local angle = math.atan2(spoke:dot(f), spoke.z)
      phaseX[i], phaseY[i] = phaseX[i] + math.cos(angle), phaseY[i] + math.sin(angle)
    end
  end
  -- Average both rim rings so wheel offset is included even on a cambered axle.
  local centers = {}
  for i, key in ipairs(corners) do
    local sum, n = vec3(0,0,0), 0
    for _, id in pairs(wheel[key].nodes) do
      sum, n = sum + pos(id), n + 1
    end
    assert(n > 0, 'Missing rim nodes: ' .. key)
    centers[i] = sum / n
  end
  row[23] = (centers[1] + centers[2] - centers[3] - centers[4]):dot(f) * 500
  return row
end
observe(function(dt)
  clock = clock + dt
  -- E-KIT 1 keeps the installed hardware and removes lift-off regen even in neutral.
  if tick == 4000 and hybrid then hybrid.setMap('kit', 1) end
  local f, r = basis()
  local vx = obj:getVelocity():dot(f)
  local speed, age = vx * 3.6, clock - stamp
  if state == 'launch' or state == 'restore' then
    local target = state == 'launch' and 15.55 or 15
    local err = target / 3.6 - vx
    integral = clamp(integral + err * dt, -0.4, 0.4)
    local force = towMass * clamp(5 * err + 3 * integral, -0.65, 1.65)
    for _, name in ipairs(towNodes) do obj:applyForceVector(nodes[name], f * (force * 0.25)) end
    if state == 'launch' and age > 5.5 + offset then change('coast')
    elseif state == 'restore' and age > 2.15 + 2.31 * offset then change('free') end
  elseif state == 'settle' and clock >= 3 then
    if hybrid then
      assert(electrics.values.astralHybridKitMap == 1, 'Could not disable regen for coastdown')
    end
    change('launch')
  elseif state == 'coast' then
    if speed >= 14.8 and speed <= 15.2 and tick % 10 == 0 then
      rolling[#rolling+1] = sample(f, r, false)
    end
    if speed < 14.79 or age > 10 then change('restore') end
  elseif state == 'free' then
    if not stoppedAt and math.abs(speed) < 0.5 then stoppedAt = clock end
    if stoppedAt then
      local elapsed = clock - stoppedAt
      if elapsed > 19 and elapsed <= 20 and tick % 40 == 0 then
        local e = electrics.values
        -- Vertical node vibration can exceed the speed limit at rest. Check height drift separately.
        local velocity = obj:getVelocity()
        if math.sqrt(velocity.x^2 + velocity.y^2) * 3.6 >= 0.02 then
          return {invalid = 'Still moving horizontally'}
        end
        if e.gearIndex ~= 0 or e.brake ~= 0 or e.parkingbrake ~= 0 or e.steering_input ~= 0 or e.throttle_input ~= 0 then
          return {invalid = 'Vehicle did not settle in neutral with controls released'}
        end
        for _, key in ipairs(corners) do
          if wheel[key].downForceRaw <= 0 then return {invalid = 'Unloaded wheel: ' .. key} end
        end
        stopped[#stopped+1] = sample(f, r, true)
      elseif elapsed > 20.01 then
        local low, high = true, true
        for i, key in ipairs(corners) do
          local turns = math.atan2(phaseY[i], phaseX[i]) * wheel[key].rayCount / (2 * math.pi)
          local distance = math.abs(turns - math.floor(turns + 0.5))
          low, high = low and distance >= 0.375, high and distance <= 0.125
        end
        return {rolling = rolling, stopped = stopped, mass = mass(), phase = high and 'high' or low and 'low' or 'mixed'}
      end
    end
  end
end)
]=]

local batch = 0
local function run(loaded, height, command, seconds, offset)
  batch = batch + 1
  local scratch = '/astral_setup_sample_' .. batch .. '.json'
  if FS:fileExists(scratch) then FS:removeFile(scratch) end
  local car = assert(be:spawnObject2(1, vehiclePath, lpack.encode({vdata = loaded.vdata, config = loaded.config}),
    Vector3(0, 0, height)), 'Unable to spawn the assembled vehicle')
  car:queueLuaCommand(string.format('local output, offset = %q, %.7f\n', scratch, offset or 0) .. vehicleCommon .. command)
  for sec = 1, seconds do
    for frame = 1, 60 do be:update(1/60, 1/60) end
    if FS:fileExists(scratch) then break end
  end
  local data = jsonReadFile(scratch)
  be:deleteAllObjects()
  assert(data, 'Vehicle bench measurement timed out (stage ' .. batch .. ')')
  FS:removeFile(scratch)
  return data
end

result.geometry = run(bundle, 0.35, geometryCommand, 15)
local rolling, groups = {}, {low = {}, high = {}}
local counts = {low = 0, high = 0, mixed = 0, invalid = 0}
local nRolling, massSum, nMass = 0, 0, 0
local function accumulate(stats, row)
  for i, x in ipairs(row) do
    if not stats[i] then stats[i] = {sum = 0, min = x, max = x} end
    local v = stats[i]
    v.sum, v.min, v.max = v.sum + x, math.min(v.min, x), math.max(v.max, x)
  end
end
local function median(rows, i)
  local values = {}
  for k, row in ipairs(rows) do values[k] = row[i] end
  table.sort(values)
  local mid = math.floor((#values + 1) / 2)
  return (values[mid] + values[#values + 1 - mid]) / 2
end

-- Keep complete stops together so alignment and load use the same samples as height.
local function stableGroup(rows)
  if #rows < 3 then return end
  local all = {}
  for _, row in ipairs(rows) do accumulate(all, row) end
  if all[5].max - all[5].min <= 0.2 and all[6].max - all[6].min <= 0.2 then
    for i, v in ipairs(all) do v.median = median(rows, i) end
    return all, #rows
  end
  if #rows < 5 then return end
  local front, rear = median(rows, 5), median(rows, 6)
  local accepted, stats = {}, {}
  for _, row in ipairs(rows) do
    if math.abs(row[5] - front) <= 0.1 and math.abs(row[6] - rear) <= 0.1 then
      accepted[#accepted+1] = row
      accumulate(stats, row)
    end
  end
  if #accepted < 0.8 * #rows then return end
  for i, v in ipairs(stats) do v.median = median(accepted, i) end
  return stats, #accepted
end

local lowStats, highStats
local offsets = {0.033,0.097,0.217,0.311,0.406,0.509,0.593,0.714,0.019,0.084,0.172,0.279,0.364,0.449,0.578,0.651}
for stop = 1, 48 do
  -- Continue varying tyre phase if this custom tune has not yielded three stops in both groups.
  local offset = offsets[stop] or (stop * 0.61803398875 % 1)
  local data = run(bundle, 0.5, coastCommand, 120, offset)
  if data.invalid then
    counts.invalid = counts.invalid + 1
    print('ASTRAL_BENCH rejected: ' .. data.invalid)
  else
    assert(#data.stopped == 50, 'Expected 50 settled samples during seconds 19-20')
    counts[data.phase] = counts[data.phase] + 1
    if #data.rolling >= 15 then
      for _, row in ipairs(data.rolling) do accumulate(rolling, row) end
      nRolling = nRolling + #data.rolling
    end
    if groups[data.phase] then
      local singleStop, avg = {}, {}
      for _, row in ipairs(data.stopped) do accumulate(singleStop, row) end
      for i, value in ipairs(singleStop) do avg[i] = value.sum / #data.stopped end
      local group = groups[data.phase]
      if singleStop[5].max - singleStop[5].min <= 0.2 and singleStop[6].max - singleStop[6].min <= 0.2 then
        group[#group+1] = avg
      else
        counts[data.phase] = counts[data.phase] - 1
        counts.invalid = counts.invalid + 1
        print('ASTRAL_BENCH rejected: ride height drift exceeded 0.2 mm')
      end
    end
    massSum, nMass = massSum + data.mass, nMass + 1
  end
  print(string.format('ASTRAL_BENCH stop %d: low %d, high %d, mixed %d, unsettled %d',
    stop, counts.low, counts.high, counts.mixed, counts.invalid))
  lowStats, result.lowN = stableGroup(groups.low)
  highStats, result.highN = stableGroup(groups.high)
  if lowStats and highStats then break end
end
assert(lowStats and highStats, string.format(
  'No stable ride height after 48 stops (low %d, high %d, mixed %d, unsettled %d). Need 3 consistent stops per phase.',
  counts.low, counts.high, counts.mixed, counts.invalid))
result.mixedN = counts.mixed
result.outlierN = counts.low + counts.high - result.lowN - result.highN
result.invalidN, result.rollingN, result.mass_kg = counts.invalid, nRolling, massSum / nMass
local function packet(stat)
  local p = {height_mm = {}, wheels = {}, wheelbase_mm = stat(23)}
  for i, name in ipairs({'fg3l','fg3r','rg1l','rg1r','front','rear'}) do p.height_mm[name] = stat(i) end
  for j, wheel in ipairs({'FL','FR','RL','RR'}) do
    p.wheels[wheel] = {}
    for k, field in ipairs({'camber_deg','toe_deg','caster_deg','load_kg'}) do
      p.wheels[wheel][field] = stat(6 + 4 * (j-1) + k)
    end
  end
  return p
end
if nRolling > 0 then
  result.rolling = packet(function(i)
    local v = rolling[i]
    return {mean = v.sum / nRolling, min = v.min, max = v.max}
  end)
end
result.stopped = packet(function(i)
  local l, h = lowStats[i], highStats[i]
  local low, high = l.median, h.median
  return {low = low, high = high, mean = (low + high) / 2, min = math.min(l.min,h.min), max = math.max(l.max,h.max)}
end)

local slipFloor = deepcopy(asphalt)
slipFloor.staticFrictionCoefficient, slipFloor.slidingFrictionCoefficient = 0.001, 0.001
setFloor(slipFloor)
local baseline = run(bundle, 0.35, alignmentCommand, 7)
local function toeAt(name, value, ax)
  local changed = deepcopy(inputConfig)
  changed.vars = changed.vars or {}
  changed.vars[name] = value
  return run(load(changed), 0.35, alignmentCommand, 7)[ax]
end
for _, ax in ipairs({'F','R'}) do
  local name = '$toe_' .. ax
  local v = result.variables[name]
  if v then
    local lo, hi = math.min(v.min,v.max), math.max(v.min,v.max)
    local delta = v.val + 0.0001 <= hi + 1e-12 and 0.0001 or -0.0001
    if v.val + delta >= lo - 1e-12 then
      local step = {step_mm = delta * 1000, degrees = toeAt(name, v.val + delta, ax) - baseline[ax]}
      result.toeStep[ax] = step
      local key = '$camber_' .. ax
      local shim = result.variables[key]
      if shim and shim.step and shim.step > 0 and math.abs(step.degrees) > 1e-5 then
        local a = shim.val - shim.step >= shim.min - 1e-12 and shim.val - shim.step or shim.val
        local b = shim.val + shim.step <= shim.max + 1e-12 and shim.val + shim.step or shim.val
        if b > a then
          local before = a == shim.val and baseline[ax] or toeAt(key, a, ax)
          local after = b == shim.val and baseline[ax] or toeAt(key, b, ax)
          step.rodPerShim = (before - after) * shim.step / (b - a) * step.step_mm / step.degrees
        end
      end
    end
  end
end
result.fields, result.notes = require('astralSetupFields').build(result, bundle.vdata)
assert(jsonWriteFile('/astral_setup_result.json', result, true, 12))
print('ASTRAL_BENCH complete')
