-- Free-roam stage telemetry. Drive normally; all channels are read-only.
local M = {}
local run
local lastStatus = "Idle"
local names = {"FL", "FR", "RL", "RR"}
local period = 0.02
local radPerSecToRPM = 60 / (2 * math.pi)
local down = vec3(0, 0, -1)
local header = "time_s,segment,distance_m,mass_kg,cg_x_m,cg_y_m,cg_z_m,vx_mps,vy_mps,vz_mps,speed_kmh,forward_x,forward_y,forward_z,up_x,up_y,up_z,roll_rate_rads,pitch_rate_rads,yaw_rate_rads,imu_x_g,imu_y_g,imu_z_noninertial_g,throttle,brake,clutch,handbrake,steering,gear,rpm,drag_body_n,aero_right_n,down_body_n,down_world_n,aero_front_free_n,aero_rear_free_n,road_grade_deg,road_bank_right_up_deg,road_sample_age_s"
for _, name in ipairs(names) do
  for _, field in ipairs({"load_n", "rim_mps", "sideslip_mps", "mat1", "mat2", "brake_applied_nm", "disc_c"}) do
    header = header .. "," .. name .. "_" .. field
  end
end
header = header .. ",speed_accel_g,engine_rpm,engine_load,engine_throttle,boost_bar,clutch_engagement,flywheel_torque_nm,flywheel_kw,gear_ratio,gearbox_out_torque_nm,gearbox_out_rpm,gearbox_out_kw,front_wheel_kw,rear_wheel_kw,wheel_kw,wheel_to_flywheel_ratio"
for _, name in ipairs(names) do
  header = header .. "," .. name .. "_omega_rads," .. name .. "_drive_torque_nm," .. name .. "_drive_kw"
end
local boostHeader = ",boost_target_bar,native_boost_bar,throttle_inlet_abs_bar,manifold_abs_bar,ambient_abs_bar,turbo_rpm,ignition_cut,throttle_plate"

local function number(x)
  return x and string.format("%.6f", x) or ""
end

local function readRoad(r, origin, hubs, fwd)
  r.grade, r.bank, r.roadTime = nil, nil, r.time
  local hits = {}
  for i, hub in ipairs(hubs) do
    local ray = origin + hub + vec3(0, 0, 0.25)
    local length = obj:castRayStatic(ray, down, 2)
    if not length or length <= 0 or length >= 2 then return end
    hits[i] = ray + down * length
  end
  local along = (hits[1] + hits[2]) - (hits[3] + hits[4])
  local across = (hits[2] + hits[4]) - (hits[1] + hits[3])
  local normal = across:cross(along)
  if math.abs(normal.z) < 0.001 then return end
  local flat = vec3(fwd.x, fwd.y, 0):normalized()
  local right = vec3(flat.y, -flat.x, 0)
  r.grade = math.deg(math.atan(-normal:dot(flat) / normal.z))
  r.bank = math.deg(math.atan(-normal:dot(right) / normal.z))
end

-- Wheel hub positions use the current physics origin. Inside a graphics frame
-- calcCenterOfGravityRel() can use a different origin for the same car.
local function nodeSpaceCenterOfGravity()
  local center = vec3(0, 0, 0)
  local mass = 0
  for _, node in pairs(v.data.nodes) do
    local nodeMass = obj:getNodeMass(node.cid)
    center:setAdd(obj:getNodePosition(node.cid) * nodeMass)
    mass = mass + nodeMass
  end
  return center / mass
end

local function sample(r)
  local origin, vel = obj:getPosition(), obj:getVelocity()
  local fwd, up = obj:getDirectionVector(), obj:getDirectionVectorUp()
  local right = fwd:cross(up)
  local cog = nodeSpaceCenterOfGravity()
  local p = origin + cog
  local force = obj:calcTotalAeroForces()
  -- The native torque query takes the native CoG in its own coordinate frame.
  local pitchMoment = -obj:calcTotalAeroTorque(obj:calcCenterOfGravityRel(false)):dot(right)
  local load = -force:dot(up)
  local hubs = {}
  for i, w in ipairs(r.wheels) do
    hubs[i] = (obj:getNodePosition(w.node1) + obj:getNodePosition(w.node2)) * 0.5
  end
  if not r.roadTime or r.rows % 5 == 0 then readRoad(r, origin, hubs, fwd) end
  local a = ((hubs[1]+hubs[2]) * 0.5 - cog):dot(fwd)
  local b = (cog - (hubs[3]+hubs[4]) * 0.5):dot(fwd)
  local front = a+b > 0.1 and (load*b-pitchMoment)/(a+b) or nil
  local rollAV, pitchAV, yawAV = obj:getRollPitchYawAngularVelocity()
  local e = electrics.values
  local scale = 1 / (r.integrated * 9.80665)
  local data = {r.time,r.segment,r.distance,r.mass,p.x,p.y,p.z,vel.x,vel.y,vel.z,vel:length()*3.6,
    fwd.x,fwd.y,fwd.z,up.x,up.y,up.z,rollAV,pitchAV,yawAV,
    r.ax*scale,r.ay*scale,r.az*scale,e.throttle,e.brake,e.clutch,e.parkingbrake,
    e.steering_input or input.steering,e.gearIndex,e.rpm,-force:dot(fwd),force:dot(right),
    load,-force.z,front,front and load-front,r.grade,r.bank,r.time-r.roadTime}
  local n = 39
  for _, w in ipairs(r.wheels) do
    data[n+1] = w.downForceRaw
    data[n+2] = w.angularVelocity*w.wheelDir*w.dynamicRadius
    data[n+3] = w.lastSideSlip
    data[n+4], data[n+5] = w.contactMaterialID1, w.contactMaterialID2
    data[n+6] = w.coreData.brakeTorqueApplied
    data[n+7] = w.brakeSurfaceTemperature
    n = n + 7
  end
  local engine, gearbox = r.engine, r.gearbox
  local engineAV = engine and engine.outputAV1
  local engineTorque = engine and engine.outputTorque1
  local flywheelKW = engineAV and engineTorque and engineAV * engineTorque / 1000
  local gearAV = gearbox and gearbox.outputAV1
  local gearTorque = gearbox and gearbox.outputTorque1
  data[n+1] = r.speedAccel
  data[n+2] = engineAV and engineAV * radPerSecToRPM
  data[n+3], data[n+4] = e.engineLoad, e.engineThrottle
  data[n+5] = e.turboBoost and e.turboBoost * 0.06894757
  data[n+6] = e.clutchRatio
  data[n+7], data[n+8] = engineTorque, flywheelKW
  data[n+9], data[n+10] = gearbox and gearbox.gearRatio, gearTorque
  data[n+11] = gearAV and gearAV * radPerSecToRPM
  data[n+12] = gearAV and gearTorque and gearAV * gearTorque / 1000
  local axleKW = {0, 0}
  local wheelFields = n + 16
  for i, w in ipairs(r.wheels) do
    -- Use the native wheel-power formula at this physics sample.
    local torque = w.isBroken and 0 or w.propulsionTorque
    local kw = torque * w.angularVelocity / 1000
    local axle = i <= 2 and 1 or 2
    axleKW[axle] = axleKW[axle] + kw
    data[wheelFields+1] = w.angularVelocity * w.wheelDir
    data[wheelFields+2] = torque * w.wheelDir
    data[wheelFields+3] = kw
    wheelFields = wheelFields + 3
  end
  local wheelKW = axleKW[1] + axleKW[2]
  data[n+13], data[n+14], data[n+15] = axleKW[1], axleKW[2], wheelKW
  -- Near zero or during overrun this ratio cannot describe drive efficiency.
  if flywheelKW and flywheelKW > 1 then data[n+16] = wheelKW / flywheelKW end
  n = wheelFields
  if r.splitBoost then
    data[n+1] = e.boostTargetPsi and e.boostTargetPsi * 0.06894757
    data[n+2] = (e.nativeBoostPsi or e.turboBoost or 0) * 0.06894757
    data[n+3] = e.throttleInletPressurePa and e.throttleInletPressurePa / 1e5
    data[n+4] = e.manifoldPressurePa and e.manifoldPressurePa / 1e5
    data[n+5] = powertrain.currentEnvPressure / 1e5
    data[n+6] = engine.turbocharger.turboAV * radPerSecToRPM
    data[n+7] = (engine.ignitionCutTime > 0 or engine.stageLimiterCut) and 1 or 0
    data[n+8] = engine.throttle
    n = n + 8
  end
  assert(n == r.columns, "stage CSV column count")
  for i=1,n do data[i] = number(data[i]) end
  return table.concat(data, ",") .. "\n"
end

function M.status()
  if not run then return lastStatus end
  return string.format("Recording %s (%d rows, %.2f km)", run.path, run.rows, run.distance / 1000)
end

function M.stop()
  if run then
    local r = run
    run = nil
    local ok, err = r.file:close()
    lastStatus = string.format("%s: %s (%d rows, %.2f km)", ok and "Saved" or tostring(err), r.path, r.rows, r.distance / 1000)
  end
  return M.status()
end

function M.start()
  if run then return M.status() end
  local byName = {}
  for i, name in ipairs(names) do
    byName[i] = wheels.wheels[wheels.wheelRotatorIDs[name]]
    if not byName[i] then return "Cannot record: missing wheel " .. name end
  end
  local mass = 0
  for _, node in pairs(v.data.nodes) do mass = mass + obj:getNodeMass(node.cid) end
  local config = tostring(v.config.partConfigFilename or ""):match("([^/\\]+)%.pc$") or v.data.model or "vehicle"
  local stem = "stage_corner_" .. tostring(config):gsub("[^%w_-]", "_") .. "_" .. os.date("%Y%m%d_%H%M%S") .. "_" .. obj:getID()
  local path, index = stem .. ".csv", 1
  while FS:fileExists(path) do index = index+1; path = stem .. "_" .. index .. ".csv" end
  local file, err = io.open(path,"w")
  if not file then return tostring(err) end
  local wg = controller.getController("eWasteGate")
  local splitBoost = wg and wg.typeName == "eWasteGate2"
  local columns = splitBoost and header .. boostHeader or header
  local _, separators = columns:gsub(",", "")
  local ok, err = file:write(columns .. "\n")
  if ok then ok,err=file:flush() end
  if not ok then file:close(); return tostring(err) end
  run = {path=path,file=file,wheels=byName,mass=mass,time=0,nextSample=period,rows=0,segment=1,
    engine=powertrain.getDevice("mainEngine"),gearbox=powertrain.getDevice("gearbox"),
    splitBoost=splitBoost,columns=separators+1,
    distance=0,ax=0,ay=0,az=0,integrated=0}
  enablePhysicsStepHook()
  return M.status()
end

function M.onPhysicsStep(dt)
  local r=run
  if not r or dt<=0 then return end
  local s=sensors.ffiSensors
  r.ax,r.ay,r.az=r.ax+s.sensorX*dt,r.ay+s.sensorY*dt,r.az+s.sensorZnonInertial*dt
  r.time,r.integrated=r.time+dt,r.integrated+dt
  if r.time+1e-9 < r.nextSample then return end
  local speed=obj:getVelocity():length()
  r.speedAccel=r.lastSpeed and (speed-r.lastSpeed)/(r.integrated*9.80665)
  r.distance=r.distance+(speed+(r.lastSpeed or speed))*0.5*r.integrated
  r.lastSpeed=speed
  local ok,result=pcall(sample,r)
  if ok then
    ok,result=r.file:write(result)
    if ok then
      r.rows=r.rows+1
      if r.rows%50==0 then ok,result=r.file:flush() end
    end
  end
  if not ok then
    M.stop()
    lastStatus="Recording interrupted: "..tostring(result).." / "..lastStatus
    log("E","astralStageCsv",lastStatus)
    return
  end
  r.ax,r.ay,r.az,r.integrated=0,0,0,0
  r.nextSample=(math.floor((r.time+1e-9)/period)+1)*period
end

function M.onReset()
  if not run then return end
  run.segment=run.segment+1
  run.roadTime,run.lastSpeed=nil,nil
  run.ax,run.ay,run.az,run.integrated=0,0,0,0
end
M.onExtensionUnloaded=M.stop
return M
