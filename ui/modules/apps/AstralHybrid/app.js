angular.module("beamng.apps").directive("astralHybrid", function () {
  return {
    restrict: "EA",
    replace: true,
    scope: {},
    templateUrl: "/ui/modules/apps/AstralHybrid/display.html",
    link: function (scope) {
      const streams = ["electrics"]
      const driveModeLabels = {ev: "EV", hybrid: "HY", ice: "ICE"}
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
        const power = Math.round((e.astralHybridPowerKW || 0) * 10) / 10
        scope.boostKW = Math.max(0, power)
        scope.regenKW = Math.max(0, -power)
        scope.soc = Math.round(e.astralHybridSOC * 100)
        scope.driveMode = driveModeLabels[e.astralHybridDriveMode]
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
        }
        // A full counter stays lit until deployment clears it, even after charging stops.
        scope.regenLit = scope.stage && status !== "off" && scope.regenFill > 0 &&
          (e.astralHybridRegenCounting === 1 || scope.regenFill === 1)
        scope.boostActive = status === "boost" || status === "start"
        scope.$evalAsync()
      })
      scope.$on("VehicleChange", clear)
      scope.$on("VehicleFocusChanged", clear)
      scope.$on("VehicleReset", clear)
      scope.$on("$destroy", function () { StreamsManager.remove(streams) })
    }
  }
})
