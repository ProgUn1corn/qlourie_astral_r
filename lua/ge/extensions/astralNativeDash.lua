-- The driver and co-driver screens use separate per-vehicle Skia textures.
local M = {}
local readings = require("astralDashReadings")
local black, white = "#080a0c", "#f6f8fa"
local cyan, yellow, red = "#00ccff", "#fff68f", "#ff2701"
local night = {background = black, ink = white, label = "#bcc5ca", line = "#596169", divider = "#465058",
  accent = cyan, track = "#30383e", green = "#56df81", blue = "#559dff"}
local day = {background = "#f5f5f1", ink = black, label = "#48545b", line = "#89959c", divider = "#89959c",
  accent = "#006783", track = "#c6ced2", green = "#16703b", blue = "#215caf"}
local hybridLampColors = {regen = "#69D4F2", deploy = "#FFAB6C"}
local hybridSelectors = {
  {key = "hybridKit",   label = "E-KIT",   color = "#BDC8CD", dayColor = day.label},
  {key = "hybridRegen", label = "E-REGEN", color = hybridLampColors.regen, dayColor = day.accent},
  {key = "hybridBoost", label = "E-BOOST", color = hybridLampColors.deploy, dayColor = "#934300"},
}
local font = "/ui/common/Overpass/static/Overpass-Bold.ttf"
-- Glyphs from BeamNG's bngIcons font, in Road header order.
local roadIndicators = {
  {signal = "signal_L", glyph = "\xEE\xAF\xBE", color = "green"},
  {signal = "signal_R", glyph = "\xEE\xAF\xBF", color = "green"},
  {signal = "lowbeam",  glyph = "\xEE\xB3\xA2", color = "green"},
  {signal = "highbeam", glyph = "\xEE\xB2\xAB", color = "blue"},
}
local adjustmentTitles = {map = "ENGINE MAP", boost = "BOOST LEVEL", launchPreset = "LAUNCH CONTROL", hybridKit = "E-KIT"}
local pairedAdjustments = {
  centerDiff = {title = "CENTER DIFF", left = "THR", right = "BRAKE", leftSide = "throttle", rightSide = "brake"},
  hybridMaps = {title = "HYBRID MAPS", left = "E-BOOST", right = "E-REGEN", leftSide = "boost", rightSide = "regen"},
}
local discCorners = {"FL", "FR", "RL", "RR"}
local pressureBarWidth = 368
local pages = {}
local pendingDriver, pendingCodriver = {}, {}
local latencyTest

local function box(x, y, w, h, fill, radius)
  return {type = "box", color = fill, radius = radius,
    style = {position = "absolute", left = x, top = y, width = w, height = h}}
end

local function text(value, x, y, w, h, size, align, fill)
  return {type = "text", text = value, font = font, fontSize = size, textAlign = align, color = fill,
    style = {position = "absolute", left = x, top = y, width = w, height = h}}
end

local function build(page, hybrid, palette)
  local label, line = palette.label, palette.line
  local c = {box(0, 0, 800, 480, palette.background)}
  local fields = {}
  local function add(node, key)
    node.color = node.color or palette.ink
    c[#c + 1] = node
    if key then fields[key] = node end
  end
  if page ~= "off" and page ~= "codriver" and page ~= "brakes" then add(box(32, 67, 736, 2, line)) end

  if page == "stage" then
    add(box(0, 0, 800, 86, cyan), "top")
    add(box(0, 86, 800, 84, yellow), "upper")
    add(box(0, 170, 800, 140, red), "center")
    add(box(0, 310, 800, 84, yellow), "lower")
    add(box(0, 394, 800, 86, cyan), "bottom")
    add(box(32, 24, 118, 39, black, 8))
    add(box(656, 24, 112, 39, black, 8))
    add(text("", 32, 26, 118, 41, 33, "center", white), "modeTitle")
    add(text("", 656, 29, 112, 38, 27, "center"), "map")
    -- Center the visible glyphs in their bands, accounting for Overpass's baseline.
    add(text("GEAR", 0, 103, 800, 61, 43, "center", label), "gearLabel")
    add(text("", 0, 158, 800, 198, 160, "center"), "gear")
    add(text("", 0, 326, 800, 61, 43, "center"), "rpm")
  elseif page == "road" then
    add(text("ROAD", 32, 12, 300, 44, 33, "left"))
    add(box(650, 13, 118, 41, black, 6), "mapBadge")
    add(text("", 650, 15, 118, 38, 27, "center", black), "map")
    for i, indicator in ipairs(roadIndicators) do
      local icon = text("", 276 + (i - 1) * 64, 8, 56, 52, 48, "center", palette[indicator.color])
      icon.font = "/ui/ui-vue/src/assets/fonts/bngIcons/bngIcons.ttf"
      add(icon, indicator.signal)
    end
    add(box(510, 83, 1, 264, palette.divider))
    add(box(32, 362, 736, 2, line))
    add(text("", 32, 98, 440, 34, 23, "left", label), "unit")
    local speed = text("", 32, 122, hybrid and 286 or 450, 180, 152, "left")
    if hybrid then speed.fit = "shrink" end
    add(speed, "speed")
    add(text("GEAR", 536, 101, 232, 33, 23, "left", label))
    add(text("", 536, 128, 232, 65, 52, "left"), "gear")
    add(text("RPM", 536, 232, 232, 33, 23, "left", label))
    add(text("", 536, 259, 232, 65, 52, "left"), "rpm")
    add(text("COOLANT_°C", 32, 371, 365, 34, 23, "left", label))
    add(text("FUEL_L", 412, 371, 350, 34, 23, "left", label))
    add(text("", 32, 397, 360, 62, 46, "left"), "coolant")
    add(text("", 412, 397, 350, 62, 46, "left"), "fuel")
  elseif page == "codriver" then
    add(box(402, 42, 2, 168, line))
    add(box(32, 242, 736, 2, line))
    add(text("", 32, 38, 340, 46, 32, "left", label), "unit")
    add(text("BOOST_bar", 434, 38, 190, 46, 32, "left", label))
    add(box(622, 35, 146, 48, black, 6), "mapBadge")
    add(text("", 622, 38, 146, 48, 36, "center", black), "map")
    add(text("", 28, 85, 354, 132, 108, "left"), "speed")
    add(text("", 430, 85, 350, 132, 108, "left", palette.accent), "boost")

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
    add(text("", 0, 2, 800, 64, 50, "center"), "launchTitle")
    add(box(0, 134, 472, 264, palette.background), "panel")
    add(box(472, 134, 2, 264, line))
    add(text("", 0, 170, 472, 195, 152, "center"), "preset")
    add(text("", 474, 159, 326, 82, 60, "center"), "torquePercent")
    add(text("", 474, 278, 326, 94, 72, "center"), "limit")
  elseif pairedAdjustments[page] then
    local pair = pairedAdjustments[page]
    add(text(pair.title, 0, 2, 800, 64, 50, "center"))
    add(box(399, 134, 2, 264, line))
    add(text(pair.left, 32, 136, 336, 62, 43, "center"), "leftLabel")
    add(text(pair.right, 432, 136, 336, 62, 43, "center"), "rightLabel")
    add(text("", 32, 194, 336, 186, 152, "center"), "left")
    add(text("", 432, 194, 336, 186, 152, "center"), "right")
  elseif adjustmentTitles[page] then
    add(text(adjustmentTitles[page], 0, 2, 800, 64, 50, "center"))
    local value = text("", 8, 147, 784, 186, 152, "center")
    value.fit = "shrink"
    add(value, "value")
  end
  if hybrid then
    if page == "stage" then add(box(136, 417, 528, 39, black, 8)) end
    for i, selector in ipairs(hybridSelectors) do
      if page == "road" then
        local y = 139 + (i - 1) * 62
        local ink = palette == day and selector.dayColor or selector.color
        add(text(selector.label, 334, y + 4, 122, 36, 25, "left", ink))
        add(text("", 459, y, 31, 43, 33, "right", ink), selector.key)
      else
        local x = 136 + (i - 1) * 184
        add(text("", x, 422, 160, 38, 27, "center", selector.color), selector.key)
      end
    end
  end
  if page == "stage" or page == "launch" or pairedAdjustments[page] or adjustmentTitles[page] then
    -- These edge strips sit above the shift bands, clear of the central readings.
    add(box(0, 0, 24, 480, "#00000000"), "hybridLeft")
    add(box(776, 0, 24, 480, "#00000000"), "hybridRight")
  end
  local template = {size = {800, 480}, maps = {"diffuse"}, root = {type = "group", children = c}}
  return {template = template, fields = fields}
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

function M.update(id, driver, codriver, sampledAt)
  if core_replay.getState() == "playback" then return end
  if driver then
    driver.sampledAt = sampledAt
    if driver.mapPressedAt then driver.mapPressedAt = tonumber(driver.mapPressedAt) end
    pendingDriver[id] = driver
    if driver.mapPressedAt and latencyTest and id == latencyTest.id then
      log("I", "astralDashProbe", string.format("MAP %d: key to GE %.0f ms",
        driver.map, (latencyTest.clock() - driver.mapPressedAt) * 1000))
    end
  end
  if codriver then pendingCodriver[id] = codriver end
end

local legacyColors = {["Stage Low"] = "00CCFF", ["Stage Med"] = "FFF68F", ["Stage High"] = "FF2701",
  Wet = "00CCFF", Race = "FF2701"}
local replayVehicleId, lastDriverReplay, lastCodriverReplay
local nextReplayCodriverDraw = 0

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
    replayVehicleId, lastDriverReplay, lastCodriverReplay = id, nil, nil
    log("D", "astralNativeDash", "Reading replay instruments for vehicle " .. id)
  end

  local e = jsonDecode(json)
  local view = e.astralDashView
  if not view or not view.page then
    -- Old recordings contain the ECU readings but omit the display controller's local page selections.
    local name = e.engineMapName or "Stage"
    local powered = (e.ignitionLevel or 0) > 0
    local launch = e.launchState == "standby" or e.launchArmed == 1
    local model = core_vehicle_manager.getVehicleData(id)
    local gauge = model and model.vdata and model.vdata.gauge
    view = {
      page = (not powered or e.engineMapNumber == 0) and "off" or launch and "launch" or e.engineMapNumber == 1 and "road" or "stage",
      codriverPage = (not gauge or gauge.hasCodriverDisplay) and (powered and "codriver" or "off") or nil,
      color = legacyColors[name] or "BBBBBB", modeTitle = name:match("^Stage") and "STAGE" or name:upper(),
      imperial = settings.getValue("uiUnitLength") == "imperial"
    }
  end
  local driver = readings.driver({page = view.page}, e, view, true)
  local key = serialize(driver)
  if key ~= lastDriverReplay then
    pendingDriver[id], lastDriverReplay = driver, key
  end
  if view.codriverPage then
    local codriver = readings.codriver(e, view)
    key = serialize(codriver)
    if key ~= lastCodriverReplay then
      pendingCodriver[id], lastCodriverReplay = codriver, key
    end
  end
  return true
end

function M.onReplayCoreEvent(event)
  if event.event == "playbackStarted" or event.event == "playbackStopped" or event.event == "loadedFileChanged" then
    pendingDriver, pendingCodriver = {}, {}
    replayVehicleId, lastDriverReplay, lastCodriverReplay = nil, nil, nil
    nextReplayCodriverDraw = 0
  end
end

local function drawPending(pending, tag)
  for id, d in pairs(pending) do
    pending[id] = nil
    local vehicle = be:getObjectByID(id)
    if vehicle then
      local hybrid = d.hybridKit and d.hybridRegen and d.hybridBoost
      local key = hybrid and d.page .. "_hybrid" or d.page
      local palette = d.lightTheme and day or night
      if d.lightTheme then key = key .. "_day" end
      local page = pages[key]
      if not page then
        page = build(d.page, hybrid, palette)
        pages[key] = page
      end
      local f = page.fields
      if f.hybridLeft then
        local height = math.floor(480 * (d.hybridFill or 0) + 0.5)
        f.hybridLeft.style.height, f.hybridRight.style.height = height, height
        f.hybridLeft.style.top, f.hybridRight.style.top = 480 - height, 480 - height
        f.hybridLeft.color = hybridLampColors[d.hybridLamp] or "#00000000"
        f.hybridRight.color = f.hybridLeft.color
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
        if hybrid then
          for _, selector in ipairs(hybridSelectors) do
            local value = tostring(d[selector.key])
            f[selector.key].text = d.page == "stage" and selector.label .. " " .. value or value
          end
        end
        if d.page == "stage" then
          f.modeTitle.text = d.modeTitle
          f.top.color = d.blue and cyan or "#00000000"
          f.bottom.color = f.top.color
          f.upper.color = d.yellow and yellow or "#00000000"
          f.lower.color = f.upper.color
          f.center.color = d.red and red or "#00000000"
          f.gearLabel.color = d.yellow and "#202428" or palette.label
          f.rpm.color = d.yellow and "#202428" or palette.ink
        else
          for _, indicator in ipairs(roadIndicators) do
            f[indicator.signal].text = d[indicator.signal] and indicator.glyph or ""
          end
          f.coolant.text, f.fuel.text = tostring(d.coolant), d.fuel
        end
      elseif d.page == "codriver" then
        f.boost.text = d.boost
        f.coolant.text, f.oil.text = tostring(d.coolant or "--"), tostring(d.oil or "--")
        f.fuel.text = d.fuel or "--"
      elseif d.page == "brakes" then
        for _, corner in ipairs(discCorners) do
          f[corner].text = tostring(d[corner] or "--")
        end
        f.front.style.width = math.floor(d.frontPressure * pressureBarWidth + 0.5)
        f.rear.style.width = math.floor(math.min(d.rearPressure, 1) * pressureBarWidth + 0.5)
      elseif d.page == "launch" then
        f.launchTitle.text = (d.state == "ready" or d.state == "releasing") and "RELEASE OK" or d.state == "armed" and "LAUNCH ARMED" or "LAUNCH STANDBY"
        f.panel.color = d.lit and red or palette.background
        f.preset.text = "LC " .. d.preset
        f.torquePercent.text = string.format("TQ %d%%", d.torquePercent)
        f.limit.text = tostring(d.limit)
      elseif d.page == "map" then
        f.value.text = "MAP " .. d.map
      elseif d.page == "boost" then
        f.value.text = string.format("%d mBar", -d.trim)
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
      local probe = latencyTest
      if probe and id == probe.id and tag == "astraldash" and d.sampledAt then
        local children = page.template.root.children
        local n = #children
        local idTime = string.format("#%d  %.2f s", probe.frame + 1, probe.clock() - probe.start)
        probe.stamp.text = idTime
        children[n + 1], children[n + 2] = probe.badge, probe.stamp
        local payload = jsonEncode(page.template)
        children[n + 1], children[n + 2] = nil, nil
        local submitTime = probe.clock()
        if vehicle:renderLicensePlateSkia(payload, tag) then
          local pre = (submitTime - d.sampledAt) * 1000
          probe.frame = probe.frame + 1
          probe.peak = math.max(probe.peak, pre)
          probe.hud = string.format("ASTRAL DASH   SENT %s   PRE %.0f ms   PEAK %.0f ms", idTime, pre, probe.peak)
          if d.mapPressedAt then
            log("I", "astralDashProbe", string.format("MAP %d %s: key to submit %.0f ms, PRE %.0f ms",
              d.map, idTime, (submitTime - d.mapPressedAt) * 1000, pre))
          end
        else
          probe.rejected = probe.rejected + 1
          probe.hud = string.format("ASTRAL DASH   submission rejected (%d)", probe.rejected)
        end
      else
        vehicle:renderLicensePlateSkia(jsonEncode(page.template), tag)
      end
    end
  end
end

function M.onPreRender()
  drawPending(pendingDriver, "astraldash")
  if not replayVehicleId then
    drawPending(pendingCodriver, "astraldash2")
  elseif next(pendingCodriver) and os.clockhp() >= nextReplayCodriverDraw then
    drawPending(pendingCodriver, "astraldash2")
    nextReplayCodriverDraw = os.clockhp() + 1 / 15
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
