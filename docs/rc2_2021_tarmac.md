# RC2 柏油遥测对照｜Astral Rally2 与 2021 年五款实车

## 调校结论

**保留 Rally2 当前动力、传动损耗和空力。** 旧传动在同车台架上确实多给了车轮约 20 kW。当前版本的大半径弯速差和直线加速已接近同级实车，再统一削 25 kW 会把多数实车已经跑出的加速估低。**前轴下压力按约 58% 看。柏油平衡杆现为 60%，这项仍待改后重测。**

[空力与弯速](#空力与弯速) ｜ [动力与传动](#动力与传动) ｜ [制动与踏板](#制动与踏板)

## 比较范围

实车与 RC1 取相同五站。按当站发车名单核对后，83 个赛段有 RC2 记录，共 319 份、11 位车手、5 款车。另有 Fabia R5、初代 Fiesta R5、i20 R5、DS3 R5 和 Audi A1 R4 参赛，归档里没有对应车载流。游戏取 Italy 和 Automation Facility 的 Rally2 柏油 Balanced，与 WRC17 在各自地图配对。Italy 剔除局部冲击和末段碰撞。

**RC2 可比弯速和按车速计算的道路功率。** 741,980 个原始包中，挡位、转速、油门、制动和纵横向加速度六列全为零。可用的定位通常隔 3.2 s，期间可能换挡或收油。按计时和里程筛选后，283 份记录留下 34,537 个 GPS 点，其中 5,625 个点能与 RC1 同地点、同方向配对，覆盖 2,608 个物理弯。逐转速满油功率曲线仍需要带 ECU 通道的实车记录。

## 空力与弯速

| 180 km/h 整车力 | 阻力 | 下压力 | 前轴占比 |
|---|---:|---:|---:|
| 柏油风洞 | 1369 N | 1769 N | 58.06%（前 1027 N、后 742 N） |
| Facility，9 个高速窗 | 1384 N | 1733 N | 旧记录回算约 57.6%–58.4% |
| Italy，1 个高速窗 | 1331 N | 1656 N | 旧记录回算约 56.9% |

**旧 CSV 的 67% 来自取样时的重心力臂偏差。** 风洞与记录器都用整车下压力和俯仰力矩分配轴载。旧记录器在同一物理步中混用了不同参考原点。同车直线台架把外层更新率从 60 换到 90 Hz，旧读数从 70.66% 变成 66.64%，修复后两次都是 **57.58%**。Facility 原九窗回算从 67.52% 降到 57.65%。据此保留当前配平。[风洞工作簿](aerodynamics.xlsx)｜[修复版台架记录](../../../../../temp/r2-aero-compare-rt4qb4ku/current/current/stage_corner_qlourie_astral_r_20261207_002550_1.csv)

两图按车速和姿态配对，Rally2 阻力约为 WRC17 的 **57%**，下压力约为 **45%**。Facility 近 180 km/h 时，Rally2 少花约 **52 kW** 克服气阻，抵消了部分轮端功率差。下表按同地点参照车的转弯半径分组，列出实际通过速度的中位差。

| Rally2 减同地点 RC1，km/h | 10–40 m | 40–100 m | 100–250 m |
|---|---:|---:|---:|
| Škoda Fabia Rally2 evo | −0.5 | −1.5 | −6.5 |
| Volkswagen Polo GTI R5 | −1.4 | −3.0 | −7.0 |
| Citroën C3 Rally2 | −0.1 | −1.8 | −6.0 |
| Ford Fiesta Rally2（R5 MkII） | −1.5 | −1.5 | −6.0 |
| Hyundai i20 N Rally2 | −1.8 | +1.0 | −9.0 |
| Astral Italy | −1.5 | −3.4 | −6.5 |
| Astral Facility | +0.6 | −3.5 | −4.7 |

**小弯两组接近，大弯才拉开。** Italy 大弯慢 6.5 km/h，落在实车的 6–9 km/h 内。Facility 慢 4.7 km/h，差距稍小。这个组别差同时包含进出弯动力、轮胎和走线，可用来验证整车表现。

## 动力与传动

Astral 静态发动机峰值为 **213.1 kW、425.5 Nm**。赛段在 6000 rpm 附近，Italy 的飞轮、变速箱输出、四轮轴端依次为 **204.0、197.5、170.8 kW**，Facility 为 **206.8、200.1、173.2 kW**。同一台架只切换新旧传动参数，五挡 6000 rpm 轮端由 **197.3 降到 177.4 kW**，150→170 km/h 从 **2.69 延长到 3.15 s**。这组 A/B 给出了传动改动的实际幅度。

实车取西班牙、克罗地亚、伊普尔 100–170 km/h 的加速段。按 2 km/h 小格匹配 Astral 全油门记录，两侧都由动能、爬升、滚阻和气阻做功计算道路等效功率。统一假定质量 1420.4 kg、滚阻系数 0.015、等效转动质量系数 1.06、无风，借用游戏风洞气阻。游戏道路值约 **164–173 kW**。下表是每个实车窗减同速游戏值后取第 90 百分位，正值表示较快实车片段超过 Astral。

| 车型 | 严格筛选窗口数 | 道路功率差 P90 | 公开发动机峰值 |
|---|---:|---:|---:|
| Fabia Rally2 evo | 16 | +1.2 kW | [最高 214 kW](https://www.skoda-storyboard.com/en/press-releases/well-prepared-for-the-2021-rally-season-skoda-fabia-rally2-evo-gets-upgrade-package/) |
| Polo GTI R5 | 14 | −0.1 kW | [200 kW](https://www.volkswagen-newsroom.com/en/the-new-polo-gti-driving-presentation-2512/the-new-polo-gti-r5-gti-goes-rallying-2567) |
| C3 Rally2 | 13 | −7.9 kW | [207 kW，法文 ch](https://www.media.stellantis.com/fr-fr/citroen-racing/press/c3rally2-sur-tous-les-fronts)／[210 kW，英文 bhp](https://www.media.stellantis.com/em-en/citroen-racing/press/c3rally2-fighting-on-all-fronts) |
| Fiesta Rally2 | 43 | −5.3 kW | [213 kW，2021](https://www.presseportal.de/pm/6955/5053069) |
| i20 N Rally2 | 51 | +7.7 kW | [约 213 kW，2022 规格](https://www.hyundai.news/eu/articles/press-releases/all-new-wrc2-line-up-for-2022-season.html) |

如果把当前游戏道路功率再降 25 kW，常规筛选中有 **232/338** 个实车窗超过预测，收紧直线和定位条件后仍有 **91/137** 个。Fabia、Polo 的较快片段贴近 Astral，i20 N 偏强，Fiesta 偏弱。150 km/h 时，坡度估错 1 个百分点就会带来约 5.8 kW 的差值，**单车型表中几千瓦的差距还不适合写进发动机曲线**。

## 制动与踏板

按与 RC1 相同的 80–150 km/h 近直线重刹筛选，Italy 为 **1.23 g**（19 段），Facility 为 **1.22 g**（9 段），同图 WRC17 均为 1.35 g。两趟 Rally2 的前轮实收制动扭矩占比分别为 63.9% 和 63.2%。**这两趟录在改平衡杆之前。** 当前六个柏油预设均为 BB 60%，前盘 32 mm、后盘 31 mm。验收新设定要重录制动段。

踏板参照来自驾驶 RC1 丰田的 Rovanperä 和 Evans。按同车速、同横向加速度比较三站 32 个共同赛段条目，你在两张游戏地图上的四项踏板占比与两人平均相差 **11.48、12.61 个百分点**。载荷上升时更像 Evans，载荷下降时更像 Rovanperä。两图等权后，你有 **13.3%** 的时间用部分油门、**2.5%** 油刹重叠，两位车手分别约为 **26%–28%、9%–10%**。相较车手排名，更值得在回放里看的是你出弯多快越过中间油门。

## 复查依据

优先验收 BB 60%。同一平路、同一初速和最大踏板压力复跑，比较实际前轴制动扭矩占比、后轮滑移和停车距离。若要继续分辨几千瓦的动力差，最有价值的新资料是带挡位、转速和油门的 RC2 实车全油门段。

游戏实测见 [Italy CSV](stage_corner_rally2_tarmac_balanced_20261206_232051_152876.csv)、[Facility CSV](stage_corner_rally2_tarmac_balanced_20261206_231207_99454.csv) 和 [动力与换挡工作簿](gearing_shiftlights.xlsx)。实车来源与复算见 [WRC+ 遥测字段说明](https://rallydatajunkie.com/visualising-wrc-telemetry-data/full-telemetry.html)、[本机 RC2 原始数据包](../../../../../temp/wrc21_tarmac/rc2real/rc2_2021_tarmac.zip) 和 [逐点配对数据库](../../../../../temp/wrc21_tarmac/rc2real/rc2.sqlite)。顶级组同口径结果见 [RC1 柏油报告](rc1_2021_tarmac.md)。
