# Qlourie Astral R
This BeamNG.drive mod includes rally and rallycross versions of the Qlourie Astral R. The repository contains JBeam files, Lua scripts and sound blend settings.

## Documentation

[Documentation index / 文档目录](docs/README.md)

**The [vehicle manual](docs/manual/MANUAL.md) is still being written.** The rally and rallycross cars use different ECUs, transmissions and suspension setups. Documenting how their controls and adjustments work together takes time.

- The [parameter workbooks](docs/datasheet/) show the curves and calculations behind each setup, including [throttle response](docs/datasheet/throttle_curve.xlsx), [gearing and shift lights](docs/datasheet/gearing_shiftlights.xlsx) and [damper curves](docs/datasheet/damping_curve_RAx0.xlsx).
- The [setup folder](docs/setup/) contains the Rally2, WRC17, WRC16, Rally1 and RX sheets and the [setup KPI workbook](docs/setup/setup_kpi.xlsx). Drag a WRC17, Rally2 or Rally1 `.pc` onto [Astral_setup_sheet.cmd](docs/setup/Astral_setup_sheet.cmd) to generate a bilingual sheet, or double-click the launcher and type a preset name. BeamNG.drive's physics console measures the car and Windows PowerShell writes the workbook. If using the standalone ZIP, extract it first. Keep the launcher, its `tools` folder and the `setup_sheet_*.xlsx` templates together.
- The generated workbook is saved in `current/setup_sheets`. It records the fitted parts and tuning values, measures both axles after neutral coastdowns on level ground, and measures the toe response to a 0.1 mm tie-rod adjustment on that configuration. For a custom installation, pass `--game`, `--user-folder` or `--mod` with the corresponding folder (`--mod` also accepts an Astral release ZIP). An explicit `--output` chooses the destination workbook.
- The [release notes](docs/releases/) explain changes to the car and how to use the controls. The 26.12.27 notes cover the Rally1 hybrid system, turbo and anti-lag controls, and suspension stops in [English](docs/releases/26.12.27/26.12.27.en-US.md) and [简体中文](docs/releases/26.12.27/26.12.27.zh-CN.md).
- The [analysis reports](docs/analytics/) cover stage telemetry, RX1 and RX3 lap times, and turbo operation.
- [Astral artwork](ui/astral_artwork/) contains the in-game button icons, the TerraStride wordmark and typeface, and the Affinity projects for the buttons and dashboard.

<details>
<summary>Project history and early development notes (2022–2024)</summary>

It comes from Automation, I made the car in Automation and rewrote almost everything's JBeam by myself so the physics are completely new. The project started at about 2022/7, and this GitHub repo is created at 2024/1/16.

[2022/07/24](https://www.bilibili.com/video/BV17S4y1E7BH/)
[2022/08/23](https://www.bilibili.com/video/BV1ea41157pe/)

### Original goals
This mod is inspired by the World Rally Championship (WRC). While the vanilla game features the Vivace, it doesn’t fully adhere to the actual WRC regulations concerning aspects such as weight and the center differential, suspension design and WRC aero bodykits. My goal is to craft a WRC car that complies with the 2017-2021 WRC regulations and to simulate the physics with as realistic as possible. This car will participate BRC, BeamNG Rally Championship. At the very least, the suspension system will offer a more authentic feel compared to rally cars in the game.

There are Rally2 variant and WorldRX RX1 variant, and some configs based on them, since they share some similarities.

Also, there's a prototype Rally1 that's in development, to be lore friendly, it will remain in this state as this mod is set at 2021.

### Development notes from 21 March 2024

LRS detection is done

Active Center Differential is done

Launch control is BeamNG's vanilla but changed brake trigger to handbrake

### Development notes
I have a job and it's quite busy, so I can't take my time fully on this project. As experimenting and testing JBeam properties are quite heavy work, there are some imperfections. Also, I've found it's not worth to dig deeper with Automation model as there are tons of hassle with opacity map and mesh overlap, this mod will be at where it is. I'm not planning to make the model more detailed or get whole JBeam design revamped.

However I'm really looking forward to build a new car from the ground up. I'm learning sketching and I plan to make a new car in Blender, at that time it will have it's road counterpart also Rally4, Rally2 variant.

Also some fictional lore friendly brands and sponsors! There is actually now in the mod by Automation modders but I'm planning to make my own original sponsors.

### Known issues in the early version
- Due to insufficient chassis JBeam noding, in rare cases you may encounter chassis vibration.
- Each livery has fixed colors.
- The original export used separate meshes for decals. Some decals intersect the body.
- Some textures stretch on modified panels.
- The engine and transmission meshes do not always follow the movement of the corresponding parts.

</details>
