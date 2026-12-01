local M = {}
local hz = 500
local run

-- Negative chassis Y is forward. The stock relative position getter is refreshed
-- at graphics rate; getNodesVector reads the current physics positions instead.
local function bodyNode(id, frame)
  local p = obj:getNodesVector(frame.ref, id)
  return vec3(p:dot(frame.left), p:dot(frame.back), p:dot(frame.up))
end

-- Fit the rotating rim direction from both rings. A tread node is compared to its
-- own undeformed position carried by this rim, even when the wheel is spinning.
local function wheelGeometry(wheel)
  local rim = vec3()
  for _, id in ipairs(wheel.nodes) do
    rim:setAdd(obj:getOriginalNodePositionRelative(id))
  end
  rim:setScaled(1 / #wheel.nodes)
  local axis = (obj:getOriginalNodePositionRelative(wheel.node1) - obj:getOriginalNodePositionRelative(wheel.node2)):normalized()
  local radial = vec3(0, 0, 1):projectToOriginPlane(axis):normalized()
  local tangent = axis:cross(radial)
  local weights, tread = {}, {}
  for i, id in ipairs(wheel.nodes) do
    weights[i] = (obj:getOriginalNodePositionRelative(id) - rim):dot(radial)
  end
  for i, id in ipairs(wheel.treadNodes) do
    local offset = obj:getOriginalNodePositionRelative(id) - rim
    tread[i] = {id = id, axial = offset:dot(axis), radial = offset:dot(radial), tangent = offset:dot(tangent)}
  end
  return {wheel = wheel, weights = weights, tread = tread}
end

local columns = "time_s,run_segment,wheel,throttle_input,brake_input,steer_input,body_fwd_kmh,body_vertical_mps,"
  .. "contact_nodes,load_gfx_N,hub_rolling_kmh,wheel_nominal_kmh,drive_Nm,toe_in_deg,"
  .. "hub_fwd_mm,rim_minus_hub_mm,lower_tread_minus_rigid_rim_mm,hub_minus_joint_mm,joint_minus_mount_mm,mount_fwd_mm,"
  .. "shaft_length_mm,shaft_extension_mps,main_spring_mm,helper_mm,helper_gap_mm,helper_stop_stress_N,"
  .. "mech_rebound_extension_mm,mech_rebound_stress_N,hrs_extension_mm,hrs_damping_N,"
  .. "arm1_extension_mm,arm1_spring_N,arm1_damping_N,arm2_extension_mm,arm2_spring_N,arm2_damping_N,"
  .. "rigid_arm_joint_fwd_mm,hub_floor_fwd_mm,tie_extension_mm,top_fwd_mm,upper_upright_fwd_mm,world_x_m,world_y_m\n"

function M.start()
  if run then print("Already recording " .. run.path); return end
  local corners, nodes, byName = {}, {}, {}
  for _, n in pairs(v.data.nodes) do
    if n.name then nodes[n.name] = n.cid end
  end
  for _, w in pairs(wheels.wheels) do byName[w.name] = w end
  for _, anchor in ipairs({"a20","a23","a8","a11"}) do
    if not nodes[anchor] then print("Missing floor reference: " .. anchor); return end
  end
  for _, name in ipairs({"FR", "FL", "RR", "RL"}) do
    local w = byName[name]
    if not w or not w.nodes or #w.nodes == 0 or not w.treadNodes or #w.treadNodes == 0 then
      print("Landing recorder needs an Astral pressure wheel at " .. name); return
    end
    local c = wheelGeometry(w)
    local axle, side = name:sub(1, 1):lower(), name:sub(2):lower()
    for key, part in pairs({joint = "h1", mount1 = "x1", mount2 = "x2", seat = "he1", collar = "cl1", top = "s1", piston = "s2", lower = "h2"}) do
      local nodeName = axle .. part .. side
      c[key] = nodes[nodeName]
      if not c[key] then print("Missing landing recorder node: " .. nodeName); return end
    end
    local tieEnd = nodes[axle .. "h3" .. side]
    local tieMount = axle == "f" and nodes["st2" .. side] or c.mount1
    for _, b in pairs(v.data.beams) do
      local other = b.id1 == c.joint and b.id2 or (b.id2 == c.joint and b.id1)
      if other == c.mount1 then c.arm1 = b.cid end
      if other == c.mount2 then c.arm2 = b.cid end
      if ((b.id1 == tieEnd and b.id2 == tieMount) or (b.id2 == tieEnd and b.id1 == tieMount)) and b.beamSpring > 0 then c.tie = b.cid end
      if b.name == "damper_" .. name then c.damper = b.cid end
      if b.name == "spring_" .. name then c.spring = b.cid end
      if b.beamType == 7 and ((b.id1 == c.collar and b.id2 == c.seat) or (b.id1 == c.seat and b.id2 == c.collar)) then
        c.helperStop = b.cid
      elseif b.longBoundRange == 0 then
        local other = b.id1 == c.top and b.id2 or (b.id2 == c.top and b.id1)
        if other == c.piston then c.rebound = b.cid end
        if other == c.lower and b.precompressionRange and b.precompressionRange < 0 then c.hrs = b.cid end
      end
    end
    if not (c.damper and c.spring and c.helperStop and c.rebound and c.hrs and c.arm1 and c.arm2 and c.tie) then
      print("Missing spring, stop or suspension link for " .. name); return
    end
    corners[#corners + 1] = c
  end

  local stem = "astral_landing_" .. os.date("%Y%m%d_%H%M%S") .. "_" .. obj:getID()
  local path, suffix = stem .. ".csv", 1
  while FS:fileExists(path) do
    suffix = suffix + 1
    path = stem .. "_" .. suffix .. ".csv"
  end
  if not writeFile(path, columns) then print("Could not create " .. path); return end
  run = {path = path, corners = corners, nodes = nodes, elapsed = 0, nextTick = 1, rows = {}, count = 0, segment = 1}
  enablePhysicsStepHook()
  print("Recording four wheels at 500 Hz to " .. path)
end

local function sampleCorner(c, common, frame)
  local w = c.wheel
  local outer, inner = bodyNode(w.node1, frame), bodyNode(w.node2, frame)
  local hub = (outer + inner) * 0.5
  local axis = (outer - inner):normalized()
  local rim, spoke = vec3(), vec3()
  for i, id in ipairs(w.nodes) do
    local p = bodyNode(id, frame)
    rim:setAdd(p)
    local weight = c.weights[i]
    spoke:setAdd(p * weight)
  end
  rim:setScaled(1 / #w.nodes)
  local radial = spoke:projectToOriginPlane(axis):normalized()
  local tangent = axis:cross(radial)
  local contacts, residual, totalWeight = 0, 0, 0
  for _, t in ipairs(c.tread) do
    local p = bodyNode(t.id, frame)
    if obj:isNodeColliding(t.id) then contacts = contacts + 1 end
    -- Smooth weighting through the lower half avoids steps as individual tread
    -- nodes rotate in and out of the sampled region.
    local weight = math.max(0, rim.z - p.z)
    local rigidY = rim.y + axis.y*t.axial + radial.y*t.radial + tangent.y*t.tangent
    residual = residual + weight * (rigidY - p.y)
    totalWeight = totalWeight + weight
  end
  local joint = bodyNode(c.joint, frame)
  local pivot1, pivot2 = bodyNode(c.mount1, frame), bodyNode(c.mount2, frame)
  local mountY = (pivot1.y + pivot2.y) * 0.5
  -- Same moving pivots and arm swing plane, but with the two legs at rest length.
  -- The residual separates leg stretch from rigid-arm travel and pivot motion.
  local pivotLine = pivot2 - pivot1
  local pivotSpan = pivotLine:length()
  local along = pivotLine / pivotSpan
  local swing = (joint - pivot1):projectToOriginPlane(along):normalized()
  local l1, l2 = obj:getBeamRestLength(c.arm1), obj:getBeamRestLength(c.arm2)
  local projection = (l1*l1 - l2*l2 + pivotSpan*pivotSpan) / (2*pivotSpan)
  local radius = math.sqrt(math.max(0, l1*l1 - projection*projection))
  local rigidY = pivot1.y + along.y*projection + swing.y*radius
  local s1, d1 = obj:getBeamStressDamp(c.arm1)
  local s2, d2 = obj:getBeamStressDamp(c.arm2)
  -- Project hub translation on the steered wheel's rolling line in the chassis plane.
  local wheelFwd = vec3(-axis.y, axis.x, 0):normalized()
  if wheelFwd.y > 0 then wheelFwd:setScaled(-1) end
  local worldRolling = frame.back * wheelFwd.y + frame.left * wheelFwd.x
  local hubVel = (obj:getNodeVelocityVector(w.node1) + obj:getNodeVelocityVector(w.node2)) * 0.5
  local toeIn = math.deg(math.atan2(-axis.y, math.abs(axis.x)))
  local helperLength = obj:getBeamLength(c.helperStop)
  local _, hrsDamping = obj:getBeamStressDamp(c.hrs)
  return common .. string.format(",%d,%.1f,%.3f,%.3f,%.2f,%.4f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f",
    contacts, w.downForceRaw, hubVel:dot(worldRolling) * 3.6, w.angularVelocity*w.wheelDir*w.radius*3.6, w.propulsionTorque*w.wheelDir, toeIn,
    -1000*hub.y, 1000*(hub.y-rim.y), 1000*residual/totalWeight, 1000*(joint.y-hub.y), 1000*(mountY-joint.y), -1000*mountY)
    .. string.format(",%.3f,%.5f,%.3f,%.3f,%.3f,%.2f,%.3f,%.2f,%.3f,%.2f",
    obj:getBeamLength(c.damper)*1000, obj:getBeamVelocity(c.damper), obj:getBeamLength(c.spring)*1000, helperLength*1000,
    (helperLength-obj:getBeamRestLength(c.helperStop))*1000, obj:getBeamStress(c.helperStop),
    (obj:getBeamLength(c.rebound)-obj:getBeamRestLength(c.rebound))*1000, obj:getBeamStress(c.rebound),
    (obj:getBeamLength(c.hrs)-obj:getBeamRestLength(c.hrs))*1000, hrsDamping)
    .. string.format(",%.4f,%.2f,%.2f,%.4f,%.2f,%.2f,%.3f,%.3f,%.4f,%.3f,%.3f,%.3f,%.3f\n",
    1000*(obj:getBeamLength(c.arm1)-l1), s1, d1, 1000*(obj:getBeamLength(c.arm2)-l2), s2, d2,
    -1000*rigidY, 1000*(hub-frame.floorOrigin):dot(frame.floorForward),
    1000*(obj:getBeamLength(c.tie)-obj:getBeamRestLength(c.tie)), -1000*bodyNode(c.top,frame).y, -1000*bodyNode(c.lower,frame).y,
    frame.world.x, frame.world.y)
end

function M.onPhysicsStep(dt)
  if not run then return end
  run.elapsed = run.elapsed + dt
  local tick = math.floor(run.elapsed*hz + 1e-8)
  if tick < run.nextTick then return end
  run.nextTick = tick + 1
  local e = electrics.values
  local ref = v.data.refNodes[0]
  local back = obj:getNodesVector(ref.ref, ref.back):normalized()
  local left = obj:getNodesVector(ref.ref, ref.left):projectToOriginPlane(back):normalized()
  local frame = {ref = ref.ref, back = back, left = left, up = left:cross(back)}
  local n = run.nodes
  local front = (bodyNode(n.a20,frame) + bodyNode(n.a23,frame)) * 0.5
  local rear = (bodyNode(n.a8,frame) + bodyNode(n.a11,frame)) * 0.5
  frame.floorForward = (front-rear):normalized()
  frame.floorOrigin = (front+rear)*0.5
  frame.world = obj:getAbsNodePosition(ref.ref)
  local velocity = obj:getNodeVelocityVector(ref.ref)
  local inputs = string.format(",%.4f,%.4f,%.4f,%.3f,%.4f", e.throttle_input or 0, e.brake_input or 0, e.steering_input or 0,
    -velocity:dot(back)*3.6, velocity.z)
  local time = string.format("%.6f,%d,", run.elapsed, run.segment)
  for _, c in ipairs(run.corners) do
    run.rows[#run.rows + 1] = sampleCorner(c, time .. c.wheel.name .. inputs, frame)
  end
  run.count = run.count + 1
end

local function flush()
  if #run.rows == 0 then return true end
  local file, err = io.open(run.path, "a")
  if file then
    local _, writeErr = file:write(table.concat(run.rows))
    local _, closeErr = file:close()
    err = writeErr or closeErr
  end
  if err or not file then
    print("Landing recording interrupted: " .. run.path .. " (" .. tostring(err) .. ")")
    run = nil
    return false
  end
  run.rows = {}
  return true
end

function M.updateGFX()
  if run and #run.rows >= 500 then flush() end
end

function M.stop()
  if not run or not flush() then return end
  print(string.format("Saved %d samples per wheel (%.3f s) to %s", run.count, run.elapsed, run.path))
  run = nil
end

function M.onReset()
  if not run or not flush() then return end
  run.segment = run.segment + 1
  print("Continuing landing recording after reset, segment " .. run.segment)
end

M.onExtensionUnloaded = M.stop
return M
