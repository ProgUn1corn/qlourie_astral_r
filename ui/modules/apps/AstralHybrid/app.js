angular.module("beamng.apps").directive("astralHybrid", function () {
  return {
    restrict: "EA",
    replace: true,
    scope: {},
    templateUrl: "/ui/modules/apps/AstralHybrid/display.html",
    link: function (scope) {
      const streams = ["electrics"]
      const roadModes = {1: "EV", 2: "HY", 3: "ICE"}
      StreamsManager.add(streams)

      function clear() {
        if (scope.pack) {
          scope.pack = null
          scope.$evalAsync()
        }
      }

      scope.$on("streamsUpdate", function (_, data) {
        const e = data.electrics
        if (!e) return
        if (e.astralHybridFitted !== 1) {
          clear()
          return
        }
        scope.pack = e
        const power = Math.round(Math.abs(e.astralHybridPowerKW) * 10) / 10
        const charging = e.astralHybridPowerKW < 0
        scope.flow = power === 0 ? "IDLE" : charging ? "CHARGE" : "DISCHARGE"
        scope.flowColor = power === 0 ? "#bdc8cd" : charging ? "#69d4f2" : "#ffab6c"
        scope.power = (power === 0 ? "" : charging ? "-" : "+") + power.toFixed(1)
        scope.soc = Math.round(e.astralHybridSOC * 100)
        const status = e.astralHybridReleaseStatus
        scope.stage = !!status
        if (scope.stage) {
          const target = e.astralHybridRegenTargetKJ
          const limit = e.astralHybridBudgetLimitKJ
          // High SOC can arm an allowance before the driver requests any torque.
          const armed = status === "ready" && e.astralHybridBudgetKJ === 0
          const available = armed ? limit : e.astralHybridBudgetKJ
          scope.regenKJ = Math.floor(e.astralHybridValidRegenKJ)
          scope.remainingKJ = Math.ceil(available)
          scope.regenFill = target > 0 ? Math.min(1, e.astralHybridValidRegenKJ / target) : 0
          scope.releaseFill = limit > 0 ? Math.min(1, available / limit) : 0
          scope.releaseLabel = status === "start" ? "LAUNCH" : armed ? "READY" : "RELEASE"
          scope.stageCaption = status === "off" ? "HY OFF" : ""
          if (e.astralHybridKitLockSeconds > 0) scope.stageCaption = "OFF " + e.astralHybridKitLockSeconds + " s"
        } else {
          scope.roadMode = e.astralHybridState === "off" ? "OFF" : roadModes[e.astralHybridKitMap]
        }
        scope.$evalAsync()
      })
      scope.$on("VehicleChange", clear)
      scope.$on("VehicleFocusChanged", clear)
      scope.$on("VehicleReset", clear)
      scope.$on("$destroy", function () { StreamsManager.remove(streams) })
    }
  }
})
