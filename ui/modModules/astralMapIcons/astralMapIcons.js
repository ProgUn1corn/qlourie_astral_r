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

  // Cut the numeral out of the dark face so the button color shows through, as on Stage.
  const numberMasks = [1, 2, 3, 4, 5].map(n => `
    <mask id="astral_rotary_digit_${n}" maskUnits="userSpaceOnUse" x="0" y="0" width="36" height="36">
      <rect width="36" height="36" fill="white"/>
      <text x="18" y="14.8" text-anchor="middle" font-family="Arial,sans-serif" font-weight="bold" font-size="13" fill="black">${n}</text>
    </mask>`).join("");
  const rotaries = [
    ["hybrid", "kit", 3], ["hybrid", "regen", 3], ["hybrid", "boost", 3],
    ["diff", "throttle", 5], ["diff", "brake", 5],
  ];
  const rotarySymbols = rotaries.flatMap(([group, kind, count]) => Array.from({length: count}, (_, i) => `
    <symbol id="astral_${group}_${kind}_${i + 1}" viewBox="0 0 36 36">
      ${group === "hybrid" ? `
        <image href="/ui/modModules/astralMapIcons/${group}-${kind}.svg" width="36" height="36"/>
        <text x="18" y="14.8" text-anchor="middle" font-family="Arial,sans-serif" font-weight="bold" font-size="13" fill="#000">${i + 1}</text>` : `
        <image href="/ui/modModules/astralMapIcons/${group}-${kind}.svg" width="36" height="36" mask="url(#astral_rotary_digit_${i + 1})"/>`}
    </symbol>`)).join("");

  document.body.insertAdjacentHTML("beforeend", `
    <svg xmlns="http://www.w3.org/2000/svg" width="0" height="0"
         style="position:absolute;pointer-events:none" aria-hidden="true">
      <defs>${symbols}${numberMasks}${rotarySymbols}</defs>
    </svg>`);
});
