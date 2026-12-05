window.angular.module("astralMapIcons", []).run(function () {
  // The array index matches the ECU's mapId.
  const files = ["road", "stage1", "stage2", "stage3", "stage4"];
  const icons = files.map((name, mapId) => [`astral_map_${mapId}`, name]);
  icons.push(["astral_map_wet", "wet"], ["astral_map_race", "race"]);
  for (const preset of [1, 2, 3, 4]) {
    icons.push([`astral_launch_${preset}`, `launch${preset}`]);
  }
  const symbols = icons.map(([id, name]) => `
    <symbol id="${id}" viewBox="0 0 36 36">
      <image href="/ui/modModules/astralMapIcons/${name}.svg" width="36" height="36" />
    </symbol>`).join("");

  // One replaceable face per rotary, with the current map number on top.
  const rotaries = [
    ["hybrid", "kit", 3], ["hybrid", "regen", 3], ["hybrid", "boost", 3],
    ["diff", "throttle", 5], ["diff", "brake", 5],
  ];
  const rotarySymbols = rotaries.flatMap(([group, kind, count]) => Array.from({length: count}, (_, i) => `
    <symbol id="astral_${group}_${kind}_${i + 1}" viewBox="0 0 36 36">
      <image href="/ui/modModules/astralMapIcons/${group}-${kind}.svg" width="36" height="36" />
      <text x="18" y="29" text-anchor="middle" font-family="Arial,sans-serif" font-weight="bold" font-size="16" fill="#fff">${i + 1}</text>
    </symbol>`)).join("");

  document.body.insertAdjacentHTML("beforeend", `
    <svg xmlns="http://www.w3.org/2000/svg" width="0" height="0"
         style="position:absolute;pointer-events:none" aria-hidden="true">
      <defs>${symbols}${rotarySymbols}</defs>
    </svg>`);
});
