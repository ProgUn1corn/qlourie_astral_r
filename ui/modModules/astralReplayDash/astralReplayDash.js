// BeamNG sends the recorded player telemetry through the same stream as its HUD instruments.
window.angular.module("astralReplayDash", []);
(function () {
  if (window.astralReplayDashInstalled) return;
  window.astralReplayDashInstalled = true;
  const bus = window.vueEventBus;
  const api = window.bngApi;
  const streams = window.StreamsManager;
  const fields = [
    "astralDashView", "astralFlutter", "page", "codriverPage", "modeTitle", "color", "side", "imperial", "lightTheme",
    "engineMapNumber", "engineMapName", "engineMapRevLimit", "ignitionLevel", "gearIndex", "rpm", "throttle_input", "brake_input", "wheelspeed",
    "watertemp", "oiltemp", "fuelVolume", "manifoldPressurePa", "signal_L", "signal_R", "lowbeam", "highbeam",
    "led0", "led1", "led2", "launchState", "launchArmed", "launchPreset",
    "launchTargetRPM", "launchTargetTorquePercent", "boostTrimMbar", "centerDiffThrottleMap", "centerDiffBrakeMap",
    "astralHybridFitted", "astralHybridSOC", "astralHybridReleaseStatus", "astralHybridValidRegenKJ", "astralHybridRegenTargetKJ",
    "astralHybridBudgetKJ", "astralHybridBudgetLimitKJ",
    "astralHybridKitMap", "astralHybridRegenMap", "astralHybridBoostMap"
  ];
  const brakeFields = fields.concat("frontPressure", "rearPressure", "wheelThermals", "FL", "FR", "RL", "RR", "brakeSurfaceTemperature");
  let recording = false, recordingAstral = false, playback = null;

  function selectRecordingVehicle() {
    api.engineLua('(function() local v = be:getPlayerVehicle(0); return v ~= nil and v:getJBeamFilename() == "qlourie_astral_r" end)()', isAstral => {
      if (!recording || recordingAstral === isAstral) return;
      recordingAstral = isAstral;
      if (isAstral) streams.add(["electrics"]);
      else streams.remove(["electrics"]);
    });
  }

  // Allow one outstanding UI-to-GE call. Slow rendering and timeline scrubs replace the pending sample.
  function sendLatest(session) {
    if (session.busy || !session.latest || session.latest === session.sent) return;
    if (!session.loaded) {
      api.engineLua('extensions.load("astralNativeDash")');
      session.loaded = true;
    }
    const sample = session.latest;
    session.busy = true;
    const args = api.serializeToLua(session.file) + "," + api.serializeToLua(sample);
    api.engineLua("extensions.astralNativeDash.updateReplay(" + args + ")", accepted => {
      if (playback !== session) return;
      session.busy = false;
      if (accepted) session.sent = sample;
      if (session.latest !== sample) sendLatest(session);
    });
  }

  function onReadings(stream) {
    const e = stream.electrics;
    if (!playback || !e || e.engineMapNumber == null) return;
    const brakes = e.astralDashView && e.astralDashView.codriverPage === "brakes";
    playback.latest = JSON.stringify(e, brakes ? brakeFields : fields);
    sendLatest(playback);
  }

  function onState(state) {
    const file = state.state === "playback" ? state.loadedFile : null;
    const record = state.state === "recording";
    if (record === recording && file === (playback && playback.file)) return;
    if (playback) bus.off("onStreamsUpdate", onReadings);
    if (playback || recordingAstral) streams.remove(["electrics"]);
    recordingAstral = false;
    recording = record;
    playback = file ? {file, latest: null, sent: null, busy: false, loaded: false} : null;
    if (playback) {
      bus.on("onStreamsUpdate", onReadings);
      streams.add(["electrics"]);
    } else if (recording) selectRecordingVehicle();
  }

  bus.on("replayStateChanged", onState);
  bus.on("VehicleFocusChanged", () => {
    if (playback) playback.sent = null;
    if (recording) selectRecordingVehicle();
  });
  api.engineLua('core_replay and core_replay.state or {state="inactive"}', onState);
})();
