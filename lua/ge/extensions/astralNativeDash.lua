-- One 800 x 960 Skia texture per vehicle. Driver above, co-driver below.
local M = {}
-- Ctrl+R can reload this extension while GE still has the previous replay formatter cached.
local readings = rerequire("astralDashReadings")
local black, white = "#080a0c", "#f6f8fa"
local cyan, yellow, red = "#00ccff", "#fff68f", "#ff2701"
local night = {background = black, ink = white, label = "#bcc5ca", line = "#596169", divider = "#465058",
  accent = cyan, track = "#30383e", green = "#56df81", blue = "#559dff"}
local day = {background = "#f5f5f1", ink = black, label = "#48545b", line = "#89959c", divider = "#89959c",
  accent = "#006783", track = "#c6ced2", green = "#16703b", blue = "#215caf"}
local hybridLampColors = {regen = "#69D4F2", deploy = "#FFAB6C"}
local rpmBarWidth, rpmCells, rpmGap = 736, 10, 4
local rpmCellWidth = (rpmBarWidth - (rpmCells - 1) * rpmGap) / rpmCells
local font = "/ui/common/Overpass/static/Overpass-Bold.ttf"
-- Glyphs from BeamNG's bngIcons font, in Road header order.
local roadIndicators = {
  {signal = "signal_L", glyph = "\xEE\xAF\xBE", color = "green"},
  {signal = "signal_R", glyph = "\xEE\xAF\xBF", color = "green"},
  {signal = "lowbeam",  glyph = "\xEE\xB3\xA2", color = "green"},
  {signal = "highbeam", glyph = "\xEE\xB2\xAB", color = "blue"},
}
local adjustmentTitles = {map = "ENGINE MAP", boost = "BOOST TRIM", launchPreset = "LAUNCH CONTROL", hybridKit = "E-KIT"}
local pairedAdjustments = {
  centerDiff = {title = "CENTER DIFF", left = "THR", right = "BRAKE", leftSide = "throttle", rightSide = "brake"},
  hybridMaps = {title = "HYBRID MAPS", left = "E-BOOST", right = "E-REGEN", leftSide = "boost", rightSide = "regen"},
}
local discCorners = {"FL", "FR", "RL", "RR"}
local pressureBarWidth = 368
local pages = {}
local pending = {}
local atlas = {size = {800, 960}, maps = {"diffuse"}, root = {type = "group", children = {}}}
local transparent = "#00000000"
local latencyTest

local function box(x, y, w, h, fill, radius)
  return {type = "box", color = fill, radius = radius,
    style = {position = "absolute", left = x, top = y, width = w, height = h}}
end

local function text(value, x, y, w, h, size, align, fill)
  return {type = "text", text = value, font = font, fontSize = size, textAlign = align, color = fill,
    style = {position = "absolute", left = x, top = y, width = w, height = h}}
end

-- Each path contains the upper band and its reflection. Both ends stay flat for 180 px.
local function band(edge)
  local node = box(0, 0, 800, 480, transparent)
  node.type = "path"
  node.path = string.format("M0 0 V%d H180 L270 %d H530 L620 %d H800 V0 Z " ..
    "M0 480 V%d H180 L270 %d H530 L620 %d H800 V480 Z",
    edge, edge - 48, edge, 480 - edge, 528 - edge, 480 - edge)
  return node
end

-- Optical offsets for the visible outlines of Overpass Bold at 350 px.
local gearX = {[-1] = -4, [1] = 17, [2] = 1, [3] = 3, [4] = 7, [5] = 1, [6] = -1}
local gearY = {[2] = 2, [5] = -2}

local function build(page, hybrid, centerDiff, palette, offset)
  local label, line = palette.label, palette.line
  local c = {box(0, 0, 800, 480, palette.background)}
  local fields = {}
  local function add(node, key)
    node.color = node.color or palette.ink
    c[#c + 1] = node
    if key then fields[key] = node end
  end
  local pair = pairedAdjustments[page]
  local title = adjustmentTitles[page] or (pair and pair.title)
  if title or page == "launch" then
    add(text(title or "", 32, 8, 736, 88, page == "launch" and 60 or 72, "center"), page == "launch" and "launchTitle" or nil)
    add(box(32, 88, 736, 2, line))
  end

  if page == "stage" then
    add(box(32, 67, 736, 2, line), "line")
    if hybrid or centerDiff then
      local left = palette == day and "#934300" or hybridLampColors.deploy
      local right = palette == day and palette.accent or hybridLampColors.regen
      add(text(hybrid and "E-BOOST" or "THR", 34, 185, 240, 38, 31, "center", left))
      add(text("", 34, 220, 240, 101, 84, "center", left), "left")
      add(text(hybrid and "E-REGEN" or "BRAKE", 526, 185, 240, 38, 31, "center", right))
      add(text("", 526, 220, 240, 101, 84, "center", right), "right")
      if hybrid then add(text("", 250, 437, 300, 33, 27, "center", label), "kit") end
    end
    -- The bands cover the selectors but leave the gear, RPM and badges on top.
    add(box(0, 0, 800, 480, transparent), "red")
    add(band(152), "yellow")
    add(band(104), "blue")
    add(text("", 170, 65, 460, 420, 350, "center"), "gear")
    add(text("", 220, 378, 360, 53, 44, "center"), "rpm")
    add(box(32, 15, 118, 40, black, 7))
    add(box(656, 15, 112, 40, black, 7))
    add(text("", 32, 18, 118, 39, 32, "center", white), "modeTitle")
    add(text("", 656, 22, 112, 33, 27, "center"), "map")
  elseif page == "road" then
    add(text("ROAD", 32, 15, 190, 56, 46, "left"))
    add(box(622, 14, 146, 48, black, 6), "mapBadge")
    add(text("", 622, 17, 146, 48, 36, "center", black), "map")
    for i, indicator in ipairs(roadIndicators) do
      local icon = text("", 248 + (i - 1) * 80, 9, 64, 62, 56, "center", palette[indicator.color])
      icon.font = "/ui/ui-vue/src/assets/fonts/bngIcons/bngIcons.ttf"
      add(icon, indicator.signal)
    end
    add(box(32, 76, 736, 2, line))
    add(box(510, 92, 1, 214, palette.divider))
    add(text("", 32, 90, 285, 40, 32, "left", label), "unit")
    if hybrid then
      local socColor = palette == day and "#644197" or "#d0b4fa"
      add(text("", 23, 140, 300, 180, 148, "left"), "speed")
      add(text("E-KIT", 336, 90, 164, 40, 32, "left", label))
      add(text("", 334, 120, 166, 88, 72, "left"), "kit")
      add(text("SOC", 336, 200, 164, 40, 32, "left", socColor))
      add(text("", 334, 237, 168, 74, 60, "left", socColor), "soc")
    else
      add(text("", 20, 116, 462, 218, 180, "left"), "speed")
    end
    add(text("GEAR", 536, 90, 232, 40, 32, "left", label))
    add(text("", 534, 120, 234, 88, 72, "left"), "gear")
    add(text("RPM", 536, 200, 232, 40, 32, "left", label))
    add(text("", 534, 230, 234, 88, 72, "left"), "rpm")
    -- Equal cells represent the same fraction of the active Road limiter on every car.
    local pitch = rpmCellWidth + rpmGap
    local yellowX = 32 + (rpmCells - 4) * pitch
    local redX = 32 + (rpmCells - 2) * pitch
    add(box(32, 324, yellowX - 32, 20, palette.accent))
    add(box(yellowX, 324, redX - yellowX, 20, palette == day and "#e8ae00" or yellow))
    add(box(redX, 324, 32 + rpmBarWidth - redX, 20, red))
    add(box(32, 324, rpmBarWidth, 20, palette.track), "rpmMask")
    for i = 1, rpmCells - 1 do
      add(box(32 + i * pitch - rpmGap, 324, rpmGap, 20, palette.background))
    end
    add(text("COOLANT_°C", 32, 360, 365, 40, 32, "left", label))
    add(text("FUEL_L", 412, 360, 350, 40, 32, "left", label))
    add(text("", 32, 394, 360, 80, 64, "left"), "coolant")
    add(text("", 412, 394, 350, 80, 64, "left"), "fuel")
  elseif page == "codriver" then
    add(box(402, 42, 2, 168, line))
    add(box(32, 242, 736, 2, line))
    add(text("", 32, 38, 340, 46, 32, "left", label), "unit")
    add(text("P_ABS_bar", 434, 38, 190, 46, 32, "left", label))
    add(box(622, 35, 146, 48, black, 6), "mapBadge")
    add(text("", 622, 38, 146, 48, 36, "center", black), "map")
    add(text("", 28, 85, 354, 132, 108, "left"), "speed")
    add(text("", 430, 85, 350, 132, 108, "left", palette.accent), "manifoldBar")

    add(text("COOLANT_°C", 32, 280, 245, 44, 29, "left", label))
    add(text("OIL_°C", 298, 280, 212, 44, 29, "left", label))
    add(text("FUEL_L", 554, 280, 214, 44, 29, "left", label))
    add(text("", 29, 326, 245, 100, 79, "left"), "coolant")
    add(text("", 295, 326, 218, 100, 79, "left"), "oil")
    add(text("", 551, 326, 227, 100, 79, "left"), "fuel")
  elseif page == "brakes" then
    add(box(379, 42, 2, 392, line))
    add(text("DISC TEMP_°C", 32, 38, 350, 44, 29, "left", label))
    for i, corner in ipairs(discCorners) do
      local x = (i % 2 == 1) and 32 or 215
      local y = i <= 2 and 100 or 274
      add(text(corner, x, y, 158, 38, 26, "left", label))
      add(text("", x, y + 36, 170, 94, 64, "left"), corner)
    end
    for i, axle in ipairs({"front", "rear"}) do
      local y = i == 1 and 38 or 252
      add(text(string.upper(axle) .. " BRAKE PRESSURE", 400, y, pressureBarWidth, 44, 29, "left", label))
      add(box(400, y + 80, pressureBarWidth, 34, palette.track))
      add(box(400, y + 80, 0, 34, palette.accent), axle)
    end
  elseif page == "launch" then
    add(box(0, 132, 440, 284, palette.background), "panel")
    add(box(440, 132, 2, 284, line))
    add(text("", 24, 183, 416, 220, 182, "center"), "preset")
    add(text("", 444, 176, 326, 84, 44, "center"), "torquePercent")
    add(text("", 444, 292, 326, 112, 92, "center"), "limit")
  elseif pair then
    add(box(399, 124, 2, 264, line))
    add(text(pair.left, 32, 127, 336, 68, 56, "center"), "leftLabel")
    add(text(pair.right, 432, 127, 336, 68, 56, "center"), "rightLabel")
    add(text("", 32, 194, 336, 232, 192, "center"), "left")
    add(text("", 432, 194, 336, 232, 192, "center"), "right")
  elseif adjustmentTitles[page] then
    local size = page == "boost" and 164 or 216
    local value = text("", 32, 240 - size / 2, 736, math.ceil(size * 1.2), size, "center")
    value.fit = "shrink"
    add(value, "value")
  end
  if hybrid and page ~= "road" then
    if page == "stage" then
      add(box(0, 0, 26, 480, transparent), "leftBorder")
      add(box(774, 0, 26, 480, transparent), "rightBorder")
    end
    add(box(0, 0, 24, 480, transparent), "hybridLeft")
    add(box(776, 0, 24, 480, transparent), "hybridRight")
  end
  -- Translate the lower page once, when caching its layout.
  if offset > 0 then
    for _, node in ipairs(c) do node.style.top = node.style.top + offset end
  end
  return {children = c, fields = fields}
end

function M.setLatencyTest(enabled)
  if latencyTest then
    local previous = be:getObjectByID(latencyTest.id)
    if previous then previous:queueLuaCommand('controller.getController("gauge").setLatencyTest(false)') end
    log("I", "astralDashProbe", string.format("Stop: %d submitted, %d rejected, peak PRE %.0f ms",
      latencyTest.frame, latencyTest.rejected, latencyTest.peak))
    latencyTest = nil
  end
  if not enabled then return end
  local vehicle = be:getPlayerVehicle(0)
  if not vehicle or vehicle.JBeam ~= "qlourie_astral_r" then
    log("W", "astralDashProbe", "Select the Astral before starting the dash test.")
    return
  end
  local clock = require("socket").gettime
  latencyTest = {id = vehicle:getID(), clock = clock, start = clock(), frame = 0, rejected = 0, peak = 0,
    hud = "ASTRAL DASH   Waiting for the first sample", pos = vec3(32, 120, 0),
    fg = ColorF(1, 1, 1, 1), bg = ColorI(0, 0, 0, 225),
    badge = box(20, 440, 350, 38, black), stamp = text("", 28, 442, 336, 38, 28, "left", cyan)}
  vehicle:queueLuaCommand('controller.getController("gauge").setLatencyTest(true)')
  log("I", "astralDashProbe", "Started. The driver screen and HUD show the same submission ID and time.")
end

function M.update(id, frame, sampledAt)
  if core_replay.getState() == "playback" then return end
  frame.sampledAt = sampledAt
  pending[id] = frame
  if frame.mapPressedAt and latencyTest and id == latencyTest.id then
    frame.mapPressedAt = tonumber(frame.mapPressedAt)
    log("I", "astralDashProbe", string.format("MAP %d: key to GE %.0f ms",
      frame.driver.map, (latencyTest.clock() - frame.mapPressedAt) * 1000))
  end
end

local legacyColors = {["Stage Low"] = "00CCFF", ["Stage Med"] = "FFF68F", ["Stage High"] = "FF2701",
  Wet = "00CCFF", Race = "FF2701"}
local replayVehicleId, lastReplay, lastReplayTick

function M.updateReplay(filename, json)
  if core_replay.getState() ~= "playback" or core_replay.getLoadedFile() ~= filename then return false end
  local vehicle = be:getPlayerVehicle(0)
  if not vehicle or vehicle:getJBeamFilename() ~= "qlourie_astral_r" then
    -- A replay can expose the recorded player stream without assigning a player vehicle.
    vehicle = nil
    for i = 0, be:getObjectCount() - 1 do
      local candidate = be:getObject(i)
      if candidate:getJBeamFilename() == "qlourie_astral_r" then
        if vehicle then return false end
        vehicle = candidate
      end
    end
  end
  if not vehicle then return false end
  local id = vehicle:getID()
  if replayVehicleId ~= id then
    if replayVehicleId then pending[replayVehicleId] = nil end
    replayVehicleId, lastReplay, lastReplayTick = id, nil, nil
    log("D", "astralNativeDash", "Reading replay instruments for vehicle " .. id)
  end

  local e = jsonDecode(json)
  if e.rpm and e.throttle_input then
    local audio = extensions.astralOnboardAudio or extensions.use("astralOnboardAudio")
    audio.sample(id, e.rpm, e.throttle_input, e.brake_input or 0, true)
  end
  local view = e.astralDashView
  if not view or not view.page then
    -- Old recordings contain the ECU readings but omit the display controller's local page selections.
    local name = e.engineMapName or "Stage"
    local powered = (e.ignitionLevel or 0) > 0
    local launch = readings.isLaunchPage(e.launchState) or e.launchArmed == 1
    local model = core_vehicle_manager.getVehicleData(id)
    local gauge = model and model.vdata and model.vdata.gauge
    view = {
      page = (not powered or e.engineMapNumber == 0) and "off" or launch and "launch" or e.engineMapNumber == 1 and "road" or "stage",
      codriverPage = (not gauge or gauge.hasCodriverDisplay) and (powered and "codriver" or "off") or nil,
      color = legacyColors[name] or "BBBBBB", modeTitle = name:match("^Stage") and "STAGE" or name:upper(),
      imperial = settings.getValue("uiUnitLength") == "imperial"
    }
  elseif view.page == "launch" and e.launchState == "releasing" then
    -- Older recordings kept the launch page during the clutch handoff.
    view.page = "stage"
  end
  local frame = readings.frame(e, view)
  local key = serialize(frame)
  if key ~= lastReplay then pending[id], lastReplay = frame, key end
  return true
end

function M.onReplayCoreEvent(event)
  if event.event == "playbackStarted" or event.event == "playbackStopped" or event.event == "loadedFileChanged" then
    pending = {}
    replayVehicleId, lastReplay, lastReplayTick = nil, nil, nil
  end
end

local function appendPage(d, offset)
  local hybrid = d.hybridKit or d.hybridLamp
  local centerDiff = d.centerDiffThrottleMap
  local palette = d.lightTheme and day or night
  local variant = hybrid and "_hybrid" or centerDiff and "_diff" or ""
  local key = offset .. d.page .. variant .. (d.lightTheme and "_day" or "")
  local page = pages[key]
  if not page then
    page = build(d.page, hybrid, centerDiff, palette, offset)
    pages[key] = page
  end
  local f = page.fields
  if f.hybridLeft then
    local height = math.floor(480 * (d.hybridFill or 0) + 0.5)
    f.hybridLeft.style.height, f.hybridRight.style.height = height, height
    f.hybridLeft.style.top, f.hybridRight.style.top = 480 - height, 480 - height
    f.hybridLeft.color = hybridLampColors[d.hybridLamp] or transparent
    f.hybridRight.color = f.hybridLeft.color
    if f.leftBorder then
      local border = math.min(480, height + 2)
      f.leftBorder.style.height, f.rightBorder.style.height = border, border
      f.leftBorder.style.top, f.rightBorder.style.top = 480 - border, 480 - border
      f.leftBorder.color = d.blue and height > 0 and black or transparent
      f.rightBorder.color = f.leftBorder.color
    end
  end
  if f.map then
    f.map.text = d.map > 0 and "MAP " .. d.map or ""
    if f.mapBadge then
      f.mapBadge.color = d.map > 0 and "#" .. d.color or black
    else
      f.map.color = "#" .. d.color
    end
  end
  if f.speed then
    f.unit.text = d.imperial and "SPEED_mph" or "SPEED_km/h"
    f.speed.text = tostring(d.speed)
  end
  if d.page == "stage" or d.page == "road" then
    f.gear.text = d.gear < 0 and "R" or d.gear == 0 and "N" or tostring(d.gear)
    f.rpm.text = tostring(d.rpm)

    if d.page == "stage" then
      f.modeTitle.text = d.modeTitle
      if f.left then
        f.left.text = tostring(d.hybridBoost or d.centerDiffThrottleMap)
        f.right.text = tostring(d.hybridRegen or d.centerDiffBrakeMap)
      end
      if f.kit then f.kit.text = "E-KIT " .. d.hybridKit end
      f.line.color = d.blue and transparent or palette.line
      f.blue.color = d.blue and cyan or transparent
      f.yellow.color = d.yellow and yellow or transparent
      f.red.color = d.red and red or transparent
      f.gear.style.left = 170 + (gearX[d.gear] or 0)
      f.gear.style.top = 65 + (gearY[d.gear] or 0)
      f.gear.color = d.red and black or palette.ink
      f.rpm.color = d.yellow and black or palette.ink
    else
      -- Older replays do not include the active map limit.
      local fraction = d.rpmLimit and d.rpm / d.rpmLimit or 0
      local cells = rpmCells * math.min(1, math.max(0, fraction))
      local gaps = math.min(math.floor(cells), rpmCells - 1)
      local filled = math.floor(cells * rpmCellWidth + 0.5) + gaps * rpmGap
      f.rpmMask.style.left, f.rpmMask.style.width = 32 + filled, rpmBarWidth - filled
      if hybrid then
        f.kit.text = tostring(d.hybridKit)
        f.soc.text = d.hybridSOC and d.hybridSOC .. "%" or "--"
      end
      for _, indicator in ipairs(roadIndicators) do
        f[indicator.signal].text = d[indicator.signal] and indicator.glyph or ""
      end
      f.coolant.text, f.fuel.text = tostring(d.coolant), d.fuel
    end
  elseif d.page == "codriver" then
    f.manifoldBar.text = d.manifoldBar
    f.coolant.text, f.oil.text = tostring(d.coolant or "--"), tostring(d.oil or "--")
    f.fuel.text = d.fuel or "--"
  elseif d.page == "brakes" then
    for _, corner in ipairs(discCorners) do
      f[corner].text = tostring(d[corner] or "--")
    end
    f.front.style.width = math.floor(d.frontPressure * pressureBarWidth + 0.5)
    f.rear.style.width = math.floor(math.min(d.rearPressure, 1) * pressureBarWidth + 0.5)
  elseif d.page == "launch" then
    local ready = d.state == "ready"
    f.launchTitle.text = ready and "RELEASE" or d.state == "armed" and "LAUNCH ARMED" or "LAUNCH STANDBY"
    f.panel.color = ready and red or palette.background
    f.preset.text = "LC " .. d.preset
    f.torquePercent.text = d.torquePercent and string.format("TQ LIMIT %d%%", d.torquePercent) or "RPM"
    f.limit.text = tostring(d.limit)
  elseif d.page == "map" then
    f.value.text = "MAP " .. d.map
  elseif d.page == "boost" then
    f.value.text = string.format("%d mbar", -d.trim)
  elseif d.page == "launchPreset" then
    f.value.text = "LC " .. d.preset
  elseif d.page == "hybridKit" then
    f.value.text = tostring(d.kit)
  elseif pairedAdjustments[d.page] then
    local pair = pairedAdjustments[d.page]
    f.left.text, f.right.text = tostring(d.left), tostring(d.right)
    f.left.color = d.side == pair.leftSide and palette.accent or palette.ink
    f.right.color = d.side == pair.rightSide and palette.accent or palette.ink
    f.leftLabel.color, f.rightLabel.color = f.left.color, f.right.color
  end
  local children = atlas.root.children
  for _, node in ipairs(page.children) do children[#children + 1] = node end
end

local function draw(vehicle, id, frame)
  local children = atlas.root.children
  table.clear(children)
  appendPage(frame.driver, 0)
  if frame.codriver then appendPage(frame.codriver, 480) end

  local probe = latencyTest
  if probe and id == probe.id and frame.sampledAt then
    local idTime = string.format("#%d  %.2f s", probe.frame + 1, probe.clock() - probe.start)
    probe.stamp.text = idTime
    children[#children + 1] = probe.badge
    children[#children + 1] = probe.stamp
    local payload = jsonEncode(atlas)
    local submitTime = probe.clock()
    if vehicle:renderLicensePlateSkia(payload, "astraldash") then
      local pre = (submitTime - frame.sampledAt) * 1000
      probe.frame = probe.frame + 1
      probe.peak = math.max(probe.peak, pre)
      probe.hud = string.format("ASTRAL DASH   SENT %s   PRE %.0f ms   PEAK %.0f ms", idTime, pre, probe.peak)
      if frame.mapPressedAt then
        log("I", "astralDashProbe", string.format("MAP %d %s: key to submit %.0f ms, PRE %.0f ms",
          frame.driver.map, idTime, (submitTime - frame.mapPressedAt) * 1000, pre))
      end
    else
      probe.rejected = probe.rejected + 1
      probe.hud = string.format("ASTRAL DASH   submission rejected (%d)", probe.rejected)
    end
  else
    vehicle:renderLicensePlateSkia(jsonEncode(atlas), "astraldash")
  end
end

function M.onPreRender()
  -- Live frames are already paced in vehicle Lua. Replay streams can arrive faster.
  for id, frame in pairs(pending) do
    local tick = id == replayVehicleId and math.floor(os.clockhp() * readings.refreshHz)
    if not tick or tick ~= lastReplayTick then
      if tick then lastReplayTick = tick end
      pending[id] = nil
      local vehicle = be:getObjectByID(id)
      if vehicle then draw(vehicle, id, frame) end
    end
  end
  if latencyTest then
    debugDrawer:drawTextAdvanced(latencyTest.pos, latencyTest.hud, latencyTest.fg, false, true, latencyTest.bg)
  end
end

local function logPhysicsMarker(state)
  if latencyTest then
    log("I", "astralDashProbe", string.format("Physics %s at %.2f s | %s",
      state, latencyTest.clock() - latencyTest.start, latencyTest.hud))
  end
end

function M.onPhysicsPaused() logPhysicsMarker("paused") end
function M.onPhysicsUnpaused() logPhysicsMarker("resumed") end

return M
