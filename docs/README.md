# Qlourie Astral R 文档

先按车型打开调校表。要查某个参数的计算方法，见[参数工作簿](#参数工作簿)。要了解改动依据，见[试验报告](#试验报告)。

## Setup sheets

Use the language selector on the first preset tab to switch between English and Simplified Chinese. The five workbooks cover 22 presets. See the [release notes](releases/README.md) for changes by version.

| 车型 | 调校表 | 预设 |
|---|---|---|
| Rally2 | [Rally2 与 WRC Kit](setup/setup_sheet_rally2.xlsx) | 4 套柏油、3 套砂石、WRC Kit |
| WRC17 | [WRC17](setup/setup_sheet_wrc17.xlsx) | 4 套柏油、3 套砂石、Arctic |
| WRC16 | [WRC Tribute](setup/setup_sheet_wrc16.xlsx) | WRC Tribute |
| Rally1 | [Rally1](setup/setup_sheet_rally1.xlsx) | 2025 ICE、2022 HY 柏油和砂石 |
| Rallycross | [RX](setup/setup_sheet_rx.xlsx) | RX1、RX3 |

**生成自己的调校表**　Windows 下保留整个 [setup](setup/) 目录。将 WRC17、Rally2 或 Rally1 的 `.pc` 拖到 [Astral_setup_sheet.cmd](setup/Astral_setup_sheet.cmd) 上。工具使用 BeamNG.drive 自带的物理控制台，默认把文件写入 `current/setup_sheets`。RX 和 WRC16 请直接使用上表的成品。

**定位和车高**　前束为每轮的毫米数，左右取平均，正值内收、负值外张。绝对值小于 1 mm 时表内记 0。车高来自平地空挡滑停，两种稳定轮胎停位各取中位数后等权平均。RX3 后车高取车架 `a9 / a10`，RX1 取后护板 `rg1`，两者的后车高差不能直接当成车身俯仰差。

## 参数工作簿

| 要查的项目 | 文件 |
|---|---|
| 弹簧和防倾杆的前后平衡、侧倾 | [Setup KPI](setup/setup_kpi.xlsx)、[防倾杆刚度](datasheet/arb_stiffness.xlsx)、[弹簧与车高](datasheet/springs_RH.xlsx) |
| 减振器阀系与力速曲线 | [RAx0](datasheet/damping_curve_RAx0.xlsx)、[RAx5](datasheet/damping_curve_RAx5.xlsx)、[RAx8](datasheet/damping_curve_RAx8.xlsx) |
| 传动和油门 | [齿比与换挡灯](datasheet/gearing_shiftlights.xlsx)、[油门曲线](datasheet/throttle_curve.xlsx) |
| 差速器 | [中差旋钮](datasheet/center_diff_rotary.xlsx)、[差速器映射](datasheet/diff_map.xlsx) |
| 制动、空力与几何 | [制动平衡](datasheet/brake_balance.xlsx)、[空气动力](datasheet/aerodynamics.xlsx)、[Rail 计算](datasheet/rail_calculator.xlsx) |

## 试验报告

报告中的读数对应各次试验的配置。查随车预设请以调校表和对应的 `.pc` 为准。

| 主题 | 从这里开始 |
|---|---|
| 涡轮和 ALS | [工作原理与分车型标定](analytics/turbo_flow.md) 对照节前和歧管压力、轴速、发车与点火限转，列出实车依据、估算参数和离线结果。 |
| 2021 年柏油遥测 | [RC1 与 WRC17](analytics/rc1_2021_tarmac.md) 和 [RC2 与 Rally2](analytics/rc2_2021_tarmac.md) 分别讨论空力、传动和制动，实车数据的覆盖范围不同。 |
| 砂石胎回抓 | [WRC17 意大利与 Fafe](analytics/gravel/wrc17_gravel_gx.md) 比较跨路面和连续柏油上的出弯，附[意大利 50 Hz 遥测](analytics/gravel/italy_50hz.csv)。 |
| 柏油小跳 | [阻尼和限位](analytics/suspension/tarmac-small-jumps.md) 比较限位介入时机、做功和前塔回升。 |
| 柏油重跳 | [护板与二次离地](analytics/suspension/wrc17-guard-mounts.md) 对照整底板、中央通道、前后轴先落和 Vivace，附时序图及原始数据包。 |

## 手册与版本

- [车辆手册](manual/MANUAL.md) 编写中。已发布的操作说明见[历次更新](releases/README.md)。
- 下一版草稿尚未发布。[简体中文](releases/draft/draft.zh-CN.md) / [English](releases/draft/draft.en-US.md) / [发布检查表](releases/draft/release_checklist.md)
