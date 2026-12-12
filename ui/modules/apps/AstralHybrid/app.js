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
        scope.boostFill = scope.regenFill = 0
        if (scope.stage) {
          const target = e.astralHybridRegenTargetKJ
          const limit = e.astralHybridBudgetLimitKJ
          // High SOC can arm an allowance before the driver requests any torque.
          const armed = status === "ready" && e.astralHybridBudgetKJ === 0
          const available = armed ? limit : e.astralHybridBudgetKJ
          scope.regenKJ = Math.floor(e.astralHybridValidRegenKJ)
          scope.remainingKJ = Math.ceil(available)
          // The orange level falls with remaining energy. Blue rises with valid recovery.
          if ((status === "boost" || status === "start") && limit > 0) {
            scope.boostFill = Math.min(1, available / limit)
          }
          if (status !== "off" && target > 0) {
            scope.regenFill = Math.min(1, e.astralHybridValidRegenKJ / target)
          }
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
