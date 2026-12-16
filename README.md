# Qlourie Astral R
My personal BeamNG mod project with some simple Lua codes.

## Documentation

[Documentation index / 文档目录](docs/README.md)

**The [vehicle manual](docs/manual/MANUAL.md) is still being written.** The rally and rallycross cars use different ECUs, transmissions and suspension setups. Documenting how their controls and adjustments work together takes time.

- The [parameter workbooks](docs/datasheet/) show the curves and calculations behind each setup, including [throttle response](docs/datasheet/throttle_curve.xlsx), [gearing and shift lights](docs/datasheet/gearing_shiftlights.xlsx) and [damper curves](docs/datasheet/damping_curve_RAx0.xlsx).
- The [setup folder](docs/setup/) contains the Rally2, WRC17, WRC16, Rally1 and RX sheets and the [setup KPI workbook](docs/setup/setup_kpi.xlsx). Drag a WRC17, Rally2 or Rally1 `.pc` onto [Astral_setup_sheet.cmd](docs/setup/Astral_setup_sheet.cmd) to generate a bilingual sheet, or double-click the launcher and type a preset name. BeamNG.drive's physics console measures the car and Windows PowerShell writes the workbook. If using the standalone ZIP, extract it first. Keep the launcher, its `tools` folder and the `setup_sheet_*.xlsx` templates together.
- The generated workbook is saved in `current/setup_sheets`. It records the fitted parts and tuning values, measures both axles after neutral coastdowns on level ground, and measures the toe response to a 0.1 mm tie-rod adjustment on that configuration. For a custom installation, pass `--game`, `--user-folder` or `--mod` with the corresponding folder (`--mod` also accepts an Astral release ZIP). An explicit `--output` chooses the destination workbook.
- The [release notes](docs/releases/) explain changes to the car and how to use the controls. The 26.12.03 release notes cover engine MAPs and launch control in [English](docs/releases/26.12.03/26.12.03.en-US.md) and [简体中文](docs/releases/26.12.03/26.12.03.zh-CN.md).
- The [analysis reports](docs/analytics/) cover suspension tests and comparisons with 2021 RC1 and RC2 telemetry.
- [Astral artwork](ui/astral_artwork/) contains the in-game button icons, the TerraStride wordmark and typeface, and the Affinity projects for the buttons and dashboard.

The project notes and specifications below are from an earlier version.

~~It comes from Automation, I made the car in Automation and rewrote almost everything's Jbeam by myself so the physics are completely new. The project started at about 2022/7, and this Github repo is created at 2024/1/16.~~

[2022/07/24](https://www.bilibili.com/video/BV17S4y1E7BH/)
[2022/08/23](https://www.bilibili.com/video/BV1ea41157pe/)

# What Is It
~~This mod is inspired by the World Rally Championship (WRC). While the vanilla game features the Vivace, it doesn’t fully adhere to the actual WRC regulations concerning aspects such as weight and the center differential, suspension design and WRC aero bodykits. My goal is to craft a WRC car that complies with the 2017-2021 WRC regulations and to simulate the physics with as realistic as possible. This car will participate BRC, BeamNG Rally Championship. At the very least, the suspension system will offer a more authentic feel compared to rally cars in the game.~~

~~There are Rally2 variant and WorldRX RX1 variant, and some configs based on them, since they share some similarities.~~

~~Also, there's a prototype Rally1 that's in development, to be lore frendly, it will remain in this state as this mod is set at 2021.~~

# How to Use This Repo
## What's in this repo?
This repo contains engine sound files, all Jbeam files, and Lua files.

~~At the time of 2024/3/21:~~

~~LRS detection is done~~

~~Active Center Differential is done~~

~~Launch control is BeamNG's vanilla but changed brake trigger to handbrake~~

# Things to Remind
I have a job and it's quite busy, so I can't take my time fully on this project. As experimenting and testing Jbeam properties are quite heavy work, there are some imperfections. Also, I've found it's not worth to dig deeper with Automation model as there are tons of hassle with opacity map and mesh overlap, this mod will be at where it is. I'm not planning to make the model more detailed or get whole Jbeam design revamped.

However I'm really looking forward to build a new car from the ground up. I'm learning sketching and I plan to make a new car in Blender, at that time it will have it's road counterpart also Rally4, Rally2 variant.

Also some fictional lore friendly brands and sponsors! There is actually now in the mod by Automation modders but I'm planning to make my own original sponsors.

# Existing Problems (that are mostly not going to be fixed)
- Due to insufficient chassis Jbeam noding, in rare cases you may encounter chassis vibration.
- All colors and materials are none adjustable, the color theme is fixed. (You can manually adjust in Material Editor though, but it's not RGB image so no simple way to change color)
- Due to the way Automation exports (when I exported), all decals and skins are actual models instead of decal image. This means the skin and decal will sometimes clip through car model. Also, it will take more space to load
- Also because of UV is messed, sometimes there are messed up textures due to modified mesh.
- Meshes are still Automation level so it may not be comparable to a full fledged mod
- Flexbody animations are not perfect, especially around engine and transmission, it just works but it's not accurate
