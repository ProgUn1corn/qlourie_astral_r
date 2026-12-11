local M = {}

local sampleInterval = 1 / 500
local run

local stopOrder = {"hbs", "bump_assist", "rubber_bump", "piston_end", "rubber_rebound", "hrs"}
local floorOrder = {"fg1","fg2","fg3","cg1","cg2","cg3","rg1","rg2","rg3","tunnel","lip","bumper","skirt"}
local slipSpeedMin = 1 -- m/s
local wheelMotionColumns = {"steer_deg","hub_long_mps","hub_lat_mps","wheel_omega_rad_s",
  "slip_angle_deg","long_slip_pct","load_gfx_N","surface"}

local function beamSetup(b)
  local setup = {id = b.cid, part = b.partOrigin, node1 = v.data.nodes[b.id1].name,
    node2 = v.data.nodes[b.id2].name, restLengthAtStart_m = obj:getBeamRestLength(b.cid)}
  for _, k in ipairs({"shortBoundRange","longBoundRange","boundZone","precompressionRange","beamSpring","beamDamp",
    "beamDampRebound","beamDampFast","beamDampReboundFast","beamDampVelocitySplit","beamDampVelocitySplitRebound",
    "beamLimitSpring","beamLimitDamp","beamLimitDampRebound","dampCutoffHz"}) do
    local x = b[k]
    if type(x) == "number" and math.abs(x) < math.huge then setup[k] = x end
  end
  return setup
end

local function cornerSetup(name, named, wheel)
  local axle, side = name:sub(1,1):lower(), name:sub(2):lower()
  local c = {name = name:lower(), damper = named["damper_"..name], hs = named["damper_"..name.."_HS"],
    spring = named["spring_"..name], wheel = wheel, stops = {}}
  if not c.damper then return end
  local top, piston, hub = axle.."s1"..side, axle.."s2"..side, axle.."h2"..side
  local roles, pistonBumps = {}, {}
  for _, b in pairs(v.data.beams) do
    local a, z = v.data.nodes[b.id1], v.data.nodes[b.id2]
    if z.name == top then a,z = z,a end
    if a.name == top then
      c.top = a.cid
      if b.shortBoundRange and b.longBoundRange then
        if z.name == hub then
          if b.name == "bumpstop_"..name then roles.hbs = b
          elseif b.longBoundRange == 0 and (b.precompressionRange or 0) < 0 then roles.hrs = b end
        elseif z.name == piston then
          if b.name == "bumpstop_"..name then roles.rubber_bump = b
          elseif b.longBoundRange == 0 then roles.rubber_rebound = b
          elseif b.longBoundRange < b.shortBoundRange then roles.piston_end = b
          else pistonBumps[#pistonBumps+1] = b end
        end
      end
    end
  end
  -- On the HBS struts two parallel piston beams carry the rubber stop and a softer assist spring.
  table.sort(pistonBumps,function(a,b) return a.beamLimitSpring > b.beamLimitSpring end)
  for _, b in ipairs(pistonBumps) do
    if not roles.rubber_bump then roles.rubber_bump = b else roles.bump_assist = b end
  end
  c.piston = roles.piston_end
  local setup = {damper = beamSetup(c.damper), stops = {}}
  if c.hs then setup.highSpeedValve = beamSetup(c.hs) end
  if c.spring then setup.mainSpring = beamSetup(c.spring) end
  for _, role in ipairs(stopOrder) do
    local b = roles[role]
    if b then
      local rebound = role == "rubber_rebound" or role == "hrs"
      c.stops[#c.stops+1] = {role=role, id=b.cid, direction=rebound and -1 or 1,
        entry=rebound and b.longBoundRange or b.shortBoundRange}
      setup.stops[role] = beamSetup(b)
    end
  end
  return c, setup
end

-- Materials shared with bodywork (metal bridges, for example) cannot identify a road contact on their own.
local roadNames = {"ASPHALT","ASPHALT_WET","SLIPPERY","ROCK","DIRT_DUSTY","DIRT","SAND","SANDY_ROAD",
  "MUD","GRAVEL","GRASS","ICE","SNOW","RUMBLE_STRIP","COBBLESTONE"}
local function contactChannels(r, header)
  local members = {}
  for i,n in pairs(v.data.nodes) do
    local name, part = n.name or "", n.partOrigin or ""
    local group = name:match("^([fcr]g[1-3])[lr]?$")
    if name == "ugr" then group = "tunnel"
    elseif part:match("^Astral_lip_") then group = "lip"
    elseif part:match("^Astral_bumper_F_") then group = "bumper"
    elseif part:match("^Astral_skirt_") then group = "skirt" end
    if group then members[group] = members[group] or {}; table.insert(members[group],i) end
  end
  local byNode = {}
  r.contacts = {}
  local function add(key, nodes)
    local g = {step=0, impulse=0, peak=0}
    r.contacts[#r.contacts+1] = g
    for _,i in ipairs(nodes) do byNode[i] = g end
    header[#header+1] = key.."_mean_N"
    header[#header+1] = key.."_peak_N"
    return g
  end
  for _,key in ipairs(floorOrder) do
    if members[key] then add(key,members[key]) end
  end
  local other = add("body_unclassified",{})
  for _,c in ipairs(r.corners) do
    if c.wheel and c.wheel.treadNodes then
      local g = add(c.name.."_tire",c.wheel.treadNodes)
      g.tire = true
      c.tireContact = g
    end
  end
  local road = {}
  local materials = particles.getMaterialsParticlesTable()
  r.materials = materials
  for id,m in pairs(materials) do
    for _,name in ipairs(roadNames) do if m.name == name then road[id] = name; break end end
  end
  -- Vehicle Lua dispatches node collisions through wheels, including non-wheel nodes.
  local previous = wheels.nodeCollision
  local function record(p)
    previous(p)
    local g = byNode[p.id1]
    if run ~= r or not g or p.normalForce <= 0 or p.normal.z <= 0 then return end
    local surface = road[p.materialID1] or road[p.materialID2]
    if not surface then
      if g.tire then return end
      g = other
    elseif g.tire and p.normalForce > (g.surfaceForce or 0) then
      g.surface, g.surfaceForce = surface, p.normalForce
    end
    g.step = g.step + p.normalForce
  end
  return function() wheels.nodeCollision = record end,
    function() if wheels.nodeCollision == record then wheels.nodeCollision = previous end end
end

local function rowValue(row, x, format)
  row[#row+1] = x == nil and "" or (x == 0 and "0" or string.format(format or "%.2f",x))
end

-- The two axle nodes give the steered wheel plane and the translational velocity at its center.
-- All directions use the chassis plane so that one missed terrain callback cannot change the angle basis.
local function wheelMotion(row, c, forward, right, materials)
  local w = c.wheel
  if not w or w.isBroken then
    for _ = 1,#wheelMotionColumns do row[#row+1] = "" end
    return
  end
  local axis = obj:getNodesVector(w.node1,w.node2)
  local x, y = axis:dot(right), -axis:dot(forward)
  if x < 0 then x,y = -x,-y end -- axle node ordering differs between sides
  local norm = math.sqrt(x*x+y*y)
  local omega = w.angularVelocity*w.wheelDir
  local load = w.downForceRaw
  local g = c.tireContact
  local surface = g and g.surface
  local id = w.contactMaterialID1
  if id == 4 then id = w.contactMaterialID2 end -- rubber against surface, same convention as wheels.lua
  if not surface and id and id >= 0 and load and load > 0 then
    local material = materials[id]
    surface = material and material.name or tostring(id)
  end
  local steer, longitudinal, lateral, angle, slip
  if norm > 1e-8 then
    local cos, sin = x/norm, y/norm
    steer = math.deg(math.atan2(sin,cos))
    local hub = (obj:getNodeVelocityVector(w.node1)+obj:getNodeVelocityVector(w.node2))*.5
    local f, r = hub:dot(forward), hub:dot(right)
    longitudinal, lateral = f*cos+r*sin, r*cos-f*sin
    if surface or (load and load > 0) then
      if f*f+r*r >= slipSpeedMin*slipSpeedMin then
        angle = math.deg(math.atan2(lateral,math.abs(longitudinal)))
      end
      if w.radius and math.abs(longitudinal) >= slipSpeedMin then
        slip = 100*(omega*w.radius/longitudinal-1)
      end
    end
  end
  rowValue(row,steer); rowValue(row,longitudinal,"%.4f"); rowValue(row,lateral,"%.4f")
  rowValue(row,omega,"%.4f"); rowValue(row,angle); rowValue(row,slip); rowValue(row,load)
  row[#row+1] = surface or ""
  if g then g.surface,g.surfaceForce = nil,nil end
end

function M.start(label)
  if run then print("Already recording " .. run.path); return end
  local named, wheelsByName = {}, {}
  for _,b in pairs(v.data.beams) do if b.name then named[b.name] = b end end
  if not named.damper_FL or not named.damper_FR then
    print("Recording needs both damper_FL and damper_FR on the selected vehicle."); return
  end
  for _,w in pairs(wheels.wheels) do wheelsByName[w.name] = w end
  local r = {elapsed=0, nextSample=sampleInterval, window=0, count=0, rows={}, corners={}}
  local header = {"time_s","fl_velocity_mps","fr_velocity_mps","fl_length_m","fr_length_m","speed_kmh",
    "throttle","brake","world_x_m","world_y_m","window_s"}
  local setup = {schema=3, sampleHz=1/sampleInterval, corners={}, tune=v.config.vars,
    tireMotion={frame="chassis forward/right plane; body velocity at vehicle reference, hub velocity at midpoint of both axle nodes; wheel steer includes toe",
      angles="right positive. Sideslip = atan2(lateral, abs(longitudinal)); wheel angle uses its steered frame",
      longSlip="100 * (signed wheel omega * nominal tire radius / signed wheel-longitudinal hub speed - 1); wheelspin positive, lockup -100; free rolling can have a radius bias",
      validity="wheel slip requires tread-road contact this sample or positive last graphics-frame wheel load; angles need planar speed >= 1 m/s, long slip needs abs(longitudinal speed) >= 1 m/s",
      surface="strongest recognised tread-road contact this 2 ms window, otherwise last loaded graphics-frame material; load_gfx_N is the last native graphics-frame wheel load"},
    forceSign="signed axial N: compression negative, tension positive",
    strokeZero="positive compression: shaft = h2-s1, piston = s2-s1, relative to each beam rest length; hub = assembled wheel center travel along chassis up",
    velocitySign="positive extension in m/s",
    limits="in_mm = distance inside that stop from its own nominal entry; piston_end force includes the extension failsafe beyond longBoundRange",
    contact="upward-facing road normal forces, mean and peak summed per physics step; body_unclassified may include self-contact"}
  r.ref = v.data.refNodes[0]
  local function original(i) return vec3(v.data.nodes[i].pos) end
  local ref = original(r.ref.ref)
  local originalUp = (original(r.ref.left)-ref):cross(original(r.ref.back)-ref):normalized()
  for _, name in ipairs({"FL","FR","RL","RR"}) do
    local c, data = cornerSetup(name,named,wheelsByName[name])
    if c then
      setup.corners[name] = data
      if c.wheel then data.nominalTireRadius_m = c.wheel.radius end
      r.corners[#r.corners+1] = c
      if c.wheel and c.top then
        c.hubZero = ((original(c.wheel.node1)+original(c.wheel.node2))*.5-original(c.top)):dot(originalUp)
      end
      local function column(s) header[#header+1] = c.name.."_"..s end
      if #r.corners > 2 then column("velocity_mps"); column("length_m") end
      column("shaft_stroke_mm")
      if c.piston then column("piston_stroke_mm"); column("piston_velocity_mps") end
      column("hub_travel_mm"); column("main_spring_N"); column("damper_N")
      for _,stop in ipairs(c.stops) do
        column(stop.role.."_in_mm"); column(stop.role.."_elastic_N"); column(stop.role.."_damp_N")
      end
    end
  end
  local install
  install, r.removeContact = contactChannels(r,header)
  for _,s in ipairs({"steering_input","body_long_mps","body_lat_mps","body_slip_angle_deg"}) do header[#header+1] = s end
  for _,c in ipairs(r.corners) do
    for _,s in ipairs(wheelMotionColumns) do header[#header+1] = c.name.."_"..s end
  end
  header[#header+1] = "setup_json"
  r.setupCell = '"'..jsonEncode(setup):gsub('"','""')..'"'
  local tag = tostring(label or ""):gsub("[^%w_-]","_"):sub(1,64)
  local stem = "front_dampers_"..(tag ~= "" and tag.."_" or "")..os.date("%Y%m%d_%H%M%S").."_"..obj:getID()
  r.path = stem..".csv"
  local suffix = 1
  while FS:fileExists(r.path) do suffix=suffix+1; r.path=stem.."_"..suffix..".csv" end
  if not writeFile(r.path,table.concat(header,",").."\n") then print("Could not create "..r.path); return end
  run = r
  install()
  enablePhysicsStepHook()
  print("Recording suspension and tire slip at 500 Hz to "..r.path)
end

local function axial(b)
  if not b or obj:beamIsBroken(b.cid) then return nil end
  local elastic, damping = obj:getBeamStressDamp(b.cid)
  return elastic + damping
end

function M.onPhysicsStep(dt)
  local r = run
  if not r then return end
  r.elapsed = r.elapsed + dt
  r.window = r.window + dt
  for _,g in ipairs(r.contacts) do
    g.impulse = g.impulse + g.step*dt
    g.peak = math.max(g.peak,g.step)
    g.step = 0
  end
  if r.elapsed + 1e-9 < r.nextSample then return end
  r.nextSample = (math.floor((r.elapsed+1e-9)/sampleInterval)+1)*sampleInterval
  local left,right = r.corners[1].damper.cid,r.corners[2].damper.cid
  local row = {string.format("%.6f,%.6f,%.6f,%.6f,%.6f",r.elapsed,obj:getBeamVelocity(left),
    obj:getBeamVelocity(right),obj:getBeamLength(left),obj:getBeamLength(right))}
  local origin = obj:getAbsNodePosition(r.ref.ref)
  local up = obj:getNodesVector(r.ref.ref,r.ref.left):cross(obj:getNodesVector(r.ref.ref,r.ref.back)):normalized()
  local e = electrics.values
  rowValue(row,obj:getGroundSpeed()*3.6); rowValue(row,e.throttle_input,"%.4f"); rowValue(row,e.brake_input,"%.4f")
  rowValue(row,origin.x); rowValue(row,origin.y); rowValue(row,r.window,"%.6f")
  for i,c in ipairs(r.corners) do
    local id = c.damper.cid
    if i>2 then rowValue(row,obj:getBeamVelocity(id),"%.6f"); rowValue(row,obj:getBeamLength(id),"%.6f") end
    rowValue(row,1000*(obj:getBeamRestLength(id)-obj:getBeamLength(id)))
    if c.piston then
      local p = c.piston.cid
      rowValue(row,1000*(obj:getBeamRestLength(p)-obj:getBeamLength(p)))
      rowValue(row,obj:getBeamVelocity(p),"%.6f")
    end
    local hub
    if c.hubZero then
      hub = (obj:getNodesVector(c.top,c.wheel.node1)+obj:getNodesVector(c.top,c.wheel.node2))*.5
    end
    rowValue(row,hub and 1000*(hub:dot(up)-c.hubZero))
    rowValue(row,axial(c.spring))
    local damper = axial(c.damper)
    if damper and c.hs then
      local highSpeed = axial(c.hs)
      damper = highSpeed and damper + highSpeed
    end
    rowValue(row,damper)
    for _,s in ipairs(c.stops) do
      local depth,elastic,damping
      if not obj:beamIsBroken(s.id) then
        depth = (obj:getBeamRestLength(s.id)-obj:getBeamLength(s.id))*s.direction-s.entry
        elastic,damping = obj:getBeamStressDamp(s.id)
      end
      rowValue(row,depth and math.max(0,1000*depth)); rowValue(row,elastic); rowValue(row,damping)
    end
  end
  for _,g in ipairs(r.contacts) do
    rowValue(row,g.impulse/r.window); rowValue(row,g.peak)
    g.impulse,g.peak = 0,0
  end
  local forward, right = obj:getDirectionVector(), obj:getDirectionVectorRight()
  local velocity = obj:getVelocity()
  local f, lateral = velocity:dot(forward), velocity:dot(right)
  rowValue(row,e.steering_input,"%.4f"); rowValue(row,f,"%.4f"); rowValue(row,lateral,"%.4f")
  local beta
  if f*f+lateral*lateral >= slipSpeedMin*slipSpeedMin then beta = math.deg(math.atan2(lateral,math.abs(f))) end
  rowValue(row,beta)
  for _,c in ipairs(r.corners) do wheelMotion(row,c,forward,right,r.materials) end
  r.window = 0
  row[#row+1] = r.setupCell or ""
  r.setupCell = nil
  r.rows[#r.rows+1] = table.concat(row,",").."\n"
  r.count = r.count+1
end

local function flushRows()
  if #run.rows == 0 then return true end
  local file, err = io.open(run.path, "a")
  if file then
    local _, writeErr = file:write(table.concat(run.rows))
    local _, closeErr = file:close()
    err = writeErr or closeErr
  end
  if not file or err then
    print("Recording interrupted: " .. run.path .. " (" .. tostring(err) .. ")")
    run.removeContact()
    run = nil
    return false
  end
  run.rows = {}
  return true
end

function M.updateGFX()
  if run and #run.rows >= 250 then flushRows() end
end

function M.stop()
  if not run or not flushRows() then return end
  run.removeContact()
  print(string.format("Saved %d samples (%.3f s) to %s", run.count, run.elapsed, run.path))
  run = nil
end

M.onReset = M.stop
M.onExtensionUnloaded = M.stop

return M
