# Qlourie Astral R — Next release (draft)

**English** | [简体中文](./draft.zh-CN.md)

**Back on a new PC, I finally rebuilt the dashboard that came out of Automation.** I also went back to the rally engines’ boost figures and spent a fair bit of time on the dampers, particularly on the fast landings in Finland.

## Chassis and bodywork

- **Rebuilt the dashboard mesh.** The original Automation export was topology gore from one end of the dash to the other. I redid the mesh and split out the centre console so it has its own flexbody attached to the chassis.

- Reshaped the A-pillars and roof. Reworked the lower edge of the windscreen to go with the new wiper, adapted from **EA SPORTS WRC's Yaris Rally1 model.**

- **Reworked the headlamps.**
  - After BeamNG switched to physically based lighting in 0.39, the Astral’s headlamps were too dim and projected the wrong beam pattern. Low and high beam now use BeamNG’s standard 25 W and 30 W white LED units. The low beams stay on with high beam to light the road close to the car. [BeamNG 0.39 lighting changes](https://www.beamng.com/game/news/patch/beamng-drive-v0-39/)
  - I used Lazer Lamps’ (one of the provider of lamps in WRC) published figures for its four-lamp rally pod to set up the bonnet lights. The upper pair spreads light across the road and the lower pair projects two spots straight ahead. [Lazer Lamps four-lamp pod specifications](https://www.lazerlamps.com/eu/fiesta-mkii-4-lamp-rally-pod.html)
  - Bumpers with corner lamps add a wide beam on each side, aimed 25° outwards and 0.7° down to light the inside of bends and the verge. All fitted auxiliary lamps come on with high beam. Dipping the lights switches off both their beams and their visible glow.

- Moved both onboard camera meshes from the body nodes to the front chassis nodes, keeping their roll cage attachments to reduce mesh jitter in replays.

- Retopologized all front lip meshes.

- Fixed the 5 kg that disappeared when fitting the driver with animated hands.

- Set the Rally1 dummy hybrid unit to **80 kg**, split equally between its two mounting nodes. Removing the unit takes 80 kg off the same car.

- Moved the middle pair of nodes on both front guards 10 mm higher and closer to the centreline. The Rally Sump Guard also has stiffer, more heavily damped travel limiters and stiffer connections to the splitter.

- **Aerodynamics Update.**
  - **Retuned the bumpers and rear wings for more downforce and drag.** On the WRC17, the front bumper and diveplanes take a bigger share of the work. I also repositioned the rear diffuser nodes on the WRC17 and Rally1, restored the two aero triangles on the Rally1 rear undertray and increased the drag from the mud flaps.
  - Adjusted rear wing endplate and side wind dragging coef to reduce some excessive downforce when sliding the rear. I checked each rear wing with a 90 km/h wind blowing straight across the car. Fitting the wing added 137 N of side force on Rally1 and 115 N on WRC17. Under the same test, Rally2 added 22 N, WRC16 38 N, the WRC Kit 37 N and RX1 36 N. I also removed the visible fin from the WRC16 and RX1 wings.

    | Car | Drag (N) | Downforce (N) |
    |---|---:|---:|
    | WRC17 | 2443 | 3909 |
    | Rally1 | 2006 | 3318 |
    | Rally2 | 1369 | 1769 |
    | Rally2 WRC Kit | 1475 | 2049 |
    | RX1 | 1623 | 2211 |

- **COMPLETE revision of cockpit instruments.**
  - Rebuilt the instrument cluster mesh and repaired its topology gore.
  - Removed setup-specific gauges, organized to rally gauge (TypeA) and rx gauge (TypeB). All rally configs are using the same rally gauge.
  - Both clusters share the 800 × 480 Skia display and use the shift-light calibration from the fitted ECU.
  - **Road** puts speed first and shows gear, engine rpm, coolant temperature and fuel. Green turn arrows and low/high beam are in sync with the exterior indicators.
  - **Stage (or Race in RX)** puts the gear and rpm in the centre. The colored bands follow the same per-gear thresholds and flash signal as the physical shift lights.
  - The **co-driver screen** opens on vehicle speed in km/h or mph, boost in bar, coolant and oil temperatures, fuel remaining and a color-coded MAP number. The brakes page shows disc surface temperature (°C) at each wheel on the left and front and rear brake pressure bars on the right. By default, for keyboard the key bind is  `\` (**Cycle Pages**) to switch between engine readings and brakes.
  - **BOOST**, **ENGINE MAP**, **LAUNCH CONTROL** and etc. shows on the driver’s screen for 1.6 seconds when switching.
  - Pressing Start opens **LAUNCH READY** with the selected preset, its torque limit as a percentage and its launch rpm limit. While launch is activated under requirements, the left panel turns red.

  <details>
  <summary>Cockpit display previews</summary>

  The 800 × 480 previews below show sample readings. The driver’s numbers refresh at up to 30 Hz, Stage samples the shift lights at up to 60 Hz and the co-driver’s pages refresh at up to 15 Hz.

  **(During experiment, 60hz can cause render pipe conjection so the sample rate is lower)**

  | Display previews |   |
  |---|---|
  | ![Road](./1.png)<br>1. Road | ![Stage with shift lights off](./2.png)<br>2. Stage with shift lights off |
  | ![Stage with all three bands lit](./3.png)<br>3. Stage with all three bands lit | ![Engine MAP selection](./4.png)<br>4. Engine MAP selection |
  | ![BOOST adjustment](./5.png)<br>5. BOOST adjustment | ![Launch preset selection](./6.png)<br>6. Launch preset selection |
  | ![Launch Ready](./7.png)<br>7. Launch Ready | ![Launch Ready Activated](./8.png)<br>8. Launch Ready Activated |
  | ![Co-driver powertrain](./9.png)<br>9. Co-driver powertrain | ![Co-driver brakes](./10.png)<br>10. Co-driver brakes |
  </details>

## Engine and transmission (THIS IS EXTREMELY HUGE AGAIN!)

- **Corrected the rally boost pressure.** Turbo A and B (now called TR25A TR25B) now target **1.5 bar gauge (21.75 psi)**. The compressor pressure curve reaches that figure at about 162,500 turbo rpm and continues above it. The electronic wastegate controls boost. Both turbos use a pressure rise rate setting of 60 psi/s.
  - I folded the old Rally2 intake correction into the shared 1.6-litre engine, then refitted the ECU and restrictor curves to keep the power bands the cars had before. The 32 mm Rally2 makes **290 PS**, and the same engine and ECU with the Kit’s 33 mm restrictor makes **307 PS**.
  - To tune the response on lift and reapplication, both of them went from 0.25 to 0.24 in shaft inertia, from 555 to 800 in `maxExhaustPower`, and from 0.0000004 to 0.0000008 in `backPressureCoef`. **This makes sure to have some differences in different ALS and engine maps instead of on/off like switch .**
  - Smoothed the dip around 2,000–2,500 rpm on the naturally aspirated curves and the step at 800–850 rpm on the rally ECUs.

- **RX1 turbo (now called TR45A)** reaches the **3.5 bar gauge (50.763 psi)** race target at 150,000 turbo rpm. With the 45 mm restrictor, the BeamNG engine curve gives 602 hp and 842 Nm. Removing the restrictor gives 1,024 hp and 1,134 Nm on the same Race MAP and boost setting.

- Adjusted rev limiter's cut time from 0.015 to 0.10 s and its maximum rpm drop from 250 to 100 rpm.

- **WRC16 now has max rev limit of 8500rpm.**
  - After investigation I've found that WRC16 also has a rev limit of 8500rpm, but it doesn't neccessarily need to have the peak power much later than Rally2.
  - WRC16 and the Rally2 WRC Kit share one 33 mm restrictor calibration. The WRC16 ECU carries its high-rpm correction in `torqueModIntake`. Peak torque stays at 411 Nm near 4,450 rpm. Peak power now reaches 310.3 hp at 6,740 rpm, up from 6,000 rpm on the previous curve. Boosted torque falls to 267 Nm at 7,500 rpm, 238 Nm at 8,000 and 199 Nm just before the 8,500 rpm limiter. The Kit retains its existing power and torque curves through its 7,500 rpm limiter.
  - The sixth-gear shift light on both gearsets now flashes at 8,500 rpm. Each of the three WRC16 launch presets can be set from 4,500 to 8,500 rpm in 100 rpm steps.

- **COMPLETELY REDESIGNED ENGINE MAPS**
  - Every rally car now has 5 maps, map 1 for road, map 2~5 for stage; RX car has 3 maps, map 1 for road/transit, map 2 for wet, map 3 for race.
  - Each map contains information of road/stage(race), throttle curve and ALS setting.
  - Road idle is 1,000 rpm, uses a 150 ms ignition cut on powered upshifts. Switching back to Stage restores the 52 ms cut on the six-speed sequential or 58 ms on the five-speed.

  **RALLY ENGINE MAPS**

    | MAP | Mode | Pedal | ALS | Suggested use |
    |---|---|---|---|---|
    | 1 | Road | Progressive | Off | Road sections |
    | 2 | Stage Soft | Progressive | Off | Ice, snow or very slippery stages |
    | 3 | Stage Low | Subtle Linear | Soft (14%) | Loose or slippery gravel |
    | 4 | Stage Med | Subtle Linear | Medium (35%) | Regular gravel or tarmac |
    | 5 | Stage High | Aggressive | Aggressive (100%) | High-grip stages, including smooth dry tarmac |

  **RX ENGINE MAPS**

    | MAP | Mode | Pedal | ALS | Suggested use |
    |---|---|---|---|---|
    | 1 | Road | Progressive | RX1 off / RX3 TQ LIMIT | Paddock and transit |
    | 2 | Wet | Progressive | RX1 10% / RX3 TQ LIMIT | Wet or low-grip laps |
    | 3 | Race | Subtle Linear | RX1 60% | Standard race setup |

  **Every car spawns in MAP 1 (Road).** Press `Ctrl+Q` or click the icon beside the tach to advance one map. Each position can also be bound directly to a wheel rotary. A vehicle reset keeps the selected MAP and BOOST trim. Spawning the car again starts it in Road with zero trim.

- **NEWLY DESIGNED Electronic wastegate (eWasteGate)**
  - The wastegate now set a boost target from engine rpm and mapped throttle. At each engine speed there are two pressure targets, one with the throttle closed and one at full load. Opening the throttle progressively blends between them.
    | Car and turbo | Closed throttle requests zero boost up to | Full throttle first requests full boost at |
    |---|---:|---:|
    | WRC17 | 4,800 rpm | 5,500 rpm |
    | Rally1 2022 | 5,500 rpm | 6,000 rpm |
    | Rally1 2025 | 5,200 rpm | 5,850 rpm |
    | Rally2, Rally2 WRC Kit and WRC16 | 4,250 rpm | 5,100 rpm |
    | RX1 | 4,500 rpm | 2,200 rpm |\
  - **Braking and downshifting.** An example: in WRC17 Stage with zero BOOST trim, a closed-throttle downshift from 6,000 to 6,500 rpm raises the target from about 0.45 to 0.87 bar. The brake pedal has no separate trigger. With left-foot braking, the ECU still reads how much throttle you are holding. The shaft takes time to accelerate, so the gauge and turbo whine can lag behind the target.
  - **BOOST rotary.** The driver can subtract 0, 20, 40 or 80 mbar on the move. TR25 have a nominal target of 1.50 bar at full load, so selecting −80 mbar brings it to about 1.42 bar. Road requests zero boost and remembers the trim for the return to Stage. Boost control also works with ALS off in stage mode.
  - **Free-revving.** At a standstill in neutral or with the clutch fully disengaged, the normal target on the turbocharged rally cars and RX1 is capped at 1.5 psi (about 0.10 bar). Engaging the clutch in gear or picking up road speed releases the cap progressively. During an active launch the ECU uses the same throttle and rpm curves with the free-rev cap and race BOOST trim suspended.

- **Anti-lag (dynamicAntiLag)**
  - As stated before, the wastegate controller looks up the shaft speed needed to produce the requested pressure on the fitted turbo. ALS compares that speed with actual shaft rpm and adds turbine power while the shaft is short of target.
  - The three ALS levels share the same target. By default, Stage Low can request up to 14% of the available assist, Stage Med 35% and Stage High 100%.
  - **How much difference does the MAP make?** On the BeamNG bench, the Finland setups lifted at 6,600 rpm in fourth gear, braked lightly for 1.83 seconds, then went back to full throttle. The times below are estimated from the 60 Hz pressure trace and run until boost reaches 1.0 bar.

    | Finland setup | MAP 2 / Off | MAP 3 / Soft | MAP 4 / Medium | MAP 5 / Aggressive |
    |---|---:|---:|---:|---:|
    | WRC17 | 0.68 s | 0.54 s | 0.42 s | 0.25 s |
    | Rally2 | 0.60 s | 0.33 s | 0.24 s | 0.12 s |

  - **Exhaust pops.** On Stage, instant and sustained afterfire scale from ×1 at zero assist to ×20 at full assist. On WRC17 and Rally2 the base coefficients are 4.2 instant and 3 sustained. At maximum demand in Low, Med and High, that gives 15.37 / 32.13 / 84 instant and 10.98 / 22.95 / 60 sustained. Turbo parts also apply ×1.5 to sustained pop volume. Launch at idle has its own ignition behaviour, described below.

- **Launch control (launchControl)**
  - Launch control is now fully re-written to comply with new engine electronics system.
  - Rpm is adjustable in 100 rpm steps and the torque cap ranges from 50% to 100% of peak engine torque in 5% steps. The LC preset sets rpm and torque. The engine MAP determines the available ALS power. Here's the procedure:

  1. **Select and arm.** Choose a preset. The main dash briefly shows **LAUNCH CONTROL** and the preset.
  ![LCprocedure1](./6.png)
  When at 1.8 km/h or less in a competition MAP, arm the launch control. The button turns red and **LAUNCH READY** shows the selected rpm limit.
  ![LCprocedure2](./7.png)
  While waiting for the handbrake, normal engine limits apply and ALS assist is zero.

  2. **Pull to the handbrake release threshold and apply throttle.** On AWD cars, rear drive disconnect and launch activation share the center differential’s **Handbrake Release** setting, which defaults to 40%. The front-wheel-drive RX3 uses a fixed 40%. If the handbrake is already at or above the threshold when you arm, launch starts immediately.
  ![LCprocedure3](./8.png)
  A 0% setting still requires some handbrake input. The torque cap takes effect and the temporary limiter cuts as the engine reaches the preset rpm. On rally cars, a closed-throttle idle can produce launch pops with ALS enabled while requesting zero turbine assist. Opening the throttle raises the boost target. The selected ALS level helps build pressure, or exhaust alone does the work with ALS off.

  3. **Release and launch.** Dropping below the threshold or fully releasing the handbrake clears the launch limiter and torque cap and stops launch ALS. The red button and **LAUNCH READY** remain, so pulling back to the threshold before 10 km/h reapplies the same preset. At 10 km/h the system exits automatically. Pressing the button again or selecting Road also exits. To select another LC preset while armed, cancel first.

### Transmission and sound

- **Retuned the WRC17 active centre differential.** I tried 10, 20, 30 and 40 Nm of base preload and brake multipliers from 20× to 40×. I used the fixed-coupling Rally2 as a reference because even that car showed some front-to-rear shaft speed difference in the logs. Under hard braking I wanted the WRC17 to behave much like the Rally2. The part I paid closest attention to was what happened as I eased off the brake into a corner. On tarmac, I also found it easier to spin on the throttle out of a hairpin at 30 Nm than at 40 Nm.
  - The biggest difference in how I could use the pedals came from the shape of the maps. Halfway through each pedal’s **configured travel**, the old brake curve (`x^0.67`) had added 63% of the available increase in lock. The new curve (`1 − (1 − x)²`) has added 75% there. On throttle, `x^1.59` gave 33% at the midpoint, and `x²` gives 25%. That leaves more room to meter the throttle on exit while building most of the brake lock by mid-stroke.
  - I settled on a lighter base preload for coasting and used the brake multiplier to bring the axles together under braking. Base preload is 20 Nm before final-drive multiplication.

- **The WRC17 now has separate five-position throttle (THR) and brake (BRAKE) centre diff controls.** Both start at 3, which reproduces the calibration above. At half the configured throttle travel, positions 1–5 request 15%, 20%, 25%, 30% and 35% of the available increase in lock. The corresponding brake values are 65%, 70%, 75%, 80% and 85%. A higher THR setting adds more lock as you feed in throttle on exit. A higher BRAKE setting retains more lock as you ease off the brake on entry. All five curves meet at the ends of their effective travel.
  - Use `Ctrl+Left/Right` to lower or raise THR and `Ctrl+Down/Up` to lower or raise BRAKE. Each position can also be bound directly. The driver display shows both settings under `CENTER DIFF` and highlights the one you changed in cyan. The driving page returns 1.6 seconds after the last change. Launch Ready takes priority.
  - The [centre diff workbook](../../center_diff_rotary.xlsx) shows how each selector position changes lock through the pedal travel.

- All AWD cars now disconnect the propshaft at the rear differential input when the handbrake reaches the setup threshold (40% by default). Adjust **Handbrake Release** under **Differentials → Active Map 1.Master** on WRC17 or **Differentials → Center** with the other AWD centre transmissions. The centre transmission can keep the propshaft turning while the rear brakes lock the wheels. The WRC17 continues to apply its throttle, brake and coast lock maps. The RX1 keeps its mechanical centre LSD settings and existing engine-clutch assist.
  - On all AWD cars, the PEAL rear clutch opens at rate 32 when handbrake input reaches the threshold and re-engages at rate 8 when input falls below it. Reversing the lever mid-transition starts from the current clutch capacity.
  - At full engagement, the PEAL clutch can transmit about 3,059 Nm at the propshaft. This calibration takes the Rally2 fixed centre coupling’s 8,000 Nm limit and scales it by the output gear ratio (`8,000 × 13 / 34`). The powertrain diagram now shows the PEAL with the standard shaft icon.
  - In straight-line, third-gear coast tests from about 69 km/h on the Tarmac Balanced setups, the clutch retained about 1.2% of its torque capacity 150 ms after the handbrake pull. After a one-second hold, it recovered half its capacity in about 100 ms and 95% in about 390 ms. In the first 240 ms of the pull, average front wheel speed fell below vehicle speed by a peak of 0.65–0.89 km/h across two WRC17 runs and 3.63 km/h in both Rally2 runs.

- Raised the fixed centre coupling’s torque limit from 4,000 to 8,000 Nm on Rally2, the WRC Kit, WRC16 and both Rally1 prototypes. The centre coupling stays engaged when the rear clutch opens.

- Lengthened the Rally1 five-speed Type-A gearset and the WRC17 six-speed Type-B gearset. The race flywheel’s added inertia went from **0.0200 to 0.0265 kg·m²**, and the shared 1.6-litre’s base engine braking torque went from 35 to 40 N·m.
  - I also changed the block multipliers. The nominal engine-braking term on the WRC block went from 38.5 to 45.6 Nm, and on Rally2 from 39.9 to 44.0 Nm.

- Recalculated the rally shift lights from the new full-load exports, fitted gear ratios and heavier flywheel. Each upshift compares the acceleration available in the current and next gear at the same road speed. The WRC Kit keeps its own 33 mm light profile in the Rally2 ECU.
  - The WRC16 signals its first upshift at 6,800 rpm on Type-A and 6,840 rpm on Type-B. The remaining four upshifts fall between 6,870 and 6,910 rpm. The Kit’s four Type-A flashes are 6,440, 6,560, 6,500 and 6,350 rpm.
  - Full-throttle automatic upshifts on WRC16 follow the shift-light calibration for the fitted gearset. The Rally2 WRC Kit uses its own 33 mm calibration. Neutral flashes at 3,000 rpm and top gear at each car’s limiter.

- **Reworked the H4DPA and H4DPF engine and exhaust sounds.** Standing in front of the car, I could hear the intake hiss clearly. Walking round to the back made the same engine sound muffled, and it lost a lot of volume from the driver’s seat. Swapping in BeamNG’s generic I4 samples gave me the same result. Both used the old `Engine>default` sound event.
  - The old event swept a low-pass filter across the whole engine sound as the listener moved around the car. BeamNG introduced separate events for mod engines and exhausts in 0.30. I kept the Astral recordings, switched the engines to `mod_engine` and the tailpipes to `mod_exhaust`, then balanced the engine gain and EQ by ear. Now the engine keeps its top end when you walk from the nose to the back of the car. [BeamNG 0.30 audio changes](https://www.beamng.com/game/news/patch/beamng-drive-v0-30/#audio)

- One detail surprised me. With `mod_engine`, turning `intakeMuffling` all the way up mostly changes how far the engine carries. In an isolated FMOD test with a 4 kHz tone at a fixed angle, going from 0 to 1 took off only 0.2 dB at 2 m but about 9.5 dB at 40 m. I kept it at 0.5 and tuned the engine EQ and cabin filtering from the driver’s seat.

- Cut the RX3 exhaust EQ by 3 dB at 250 Hz and 1.5 dB at 10 kHz.

- Fixed the double click on sequential shifts in the cockpit. The shifter used to play a second sound as it returned to centre, about a tenth of a second after the first. The paddles and stick now share one sample that plays once as the gear changes, on both upshifts and downshifts.

- All three turbos now use a shaft whine volume setting of 0.025. Reduced the straight-cut gear whine on both sequential gearboxes.

- Revised the RX3’s second throttle map and its curve in the throttle workbook. Fixed the throttle response when reversing in Arcade gearbox mode.

## Suspension (THIS IS EVEN BIGGER!)

- The old Type-A valving is now the **Linear Piston**, and Type-B is the **Digressive Piston**. I tried making the shim stacks interchangeable, but a stiff stack on the digressive piston could give much the same curve as the linear setup. Each piston now comes with its own stack.

- On the **Linear Piston**, tightening high-speed compression (HSC) brings the second knee in earlier and steepens the curve beyond it. On the **Digressive Piston**, HSC moves the first knee over twice its previous range and keeps the original curve at the middle click.
  - At the soft, middle and hard clicks, the Linear Piston’s second knee now sits at 0.54 / 0.41 / 0.28 m/s on tarmac, 0.78 / 0.62 / 0.46 m/s on gravel and 0.57 / 0.42 / 0.27 m/s on RX.
  - The Digressive Piston’s first knee now spans 0.10–0.50 m/s on tarmac, 0.15–0.55 on gravel and 0.12–0.52 on RX. The middle settings are 0.30, 0.35 and 0.32 m/s respectively.

- **What changed on a landing?** At the default tarmac settings (−12c and the middle HSC click), the Linear Piston’s second knee moved from 0.30 to 0.41 m/s and its added damping beyond the knee rose from 2,000 to 3,000 N·s/m. Compared with the 26.11.11 release, that gives **130 N less** compression force per damper at 0.5 m/s, **370 N more** at 1.0 m/s and **1,370 N more** at 2.0 m/s. The two curves cross at 0.63 m/s. On gravel I also reduced the Linear Piston’s low-speed compression coefficient by 200 N·s/m at the same click.

- Widened the rebound adjuster’s effect on the LRS damping multiplier from ±0.05 to ±0.15 around the midpoint. I also softened the hydraulic rebound stops front and rear. WRC17 tarmac now uses 2,000 N·s/m, while WRC17 gravel, Rally1 gravel and RX1 use 1,000 N·s/m.

- Revised the camber and toe offsets in the Rally2, WRC17 and Rally1 suspension geometry.

- **Softened the spring collar guides on all four corners** of Rally2, WRC17, Rally1 and RX. The front `fhe1` and rear `rhe1` slide nodes went from 1,001,000 to **651,000 N/m**, about 35% softer. Each collar also gained a longitudinal damping beam set to 12.5 N·s/m.
  - The helper spring’s compression stop went the other way, from 1,001,000 to 1,201,000 N/m. This is the support beam that takes load when the helper closes up.

- Revised the mechanical bump stops. On Rally2 tarmac, the front stop went from 675,000 to 875,000 N/m and the rear from 565,000 to 525,000 N/m. Compression damping at both stops dropped from 5,950 to 2,950 N·s/m. The WRC17 and Rally1 tarmac front stops also got stiffer, as did the RX1 fronts, while the RX1 rears got softer.

- **Revised brake cooling and disc response.** The two WRC17 front duct coefficients went from 1.48 and 1.40 to 1.25 and 1.15. The rear intake went from 1.36 to 1.20 on WRC17 and from 1.28 to 1.10 on Rally2.
  - At the default disc thickness, the mass used in the brake temperature calculation for the 300, 320, 355 and 370 mm discs fell from 8.2 / 8.6 / 9.6 / 9.9 kg per disc to 7.8 / 8.2 / 8.8 / 9.2 kg. The discs heat up faster for the same heat input.
  - Reduced `brakeSpring` on the 320 mm discs from 100 to 80, and on the 355 and 370 mm discs from 80 to 50, front and rear.

- **Retuned the tyre carcasses and grip.**
  - On both axles, the reinforcement beams (`wheelReinfBeamSpring`) got softer on the gravel tyres, from 24,500 to 22,800 N/m on GX and from 23,800 to 22,500 on G. The BRL ice tyre went the other way, from 22,100 to 23,100 N/m, as did the FX tarmac tyre, from 43,600 to 44,600.
  - On the **GX and G gravel tyres**, the tread coefficient went from 0.88 to 0.90. I also adjusted the transition into sliding and the way grip changes under load.
  - On the **FX and F tarmac tyres**, I reduced the load-sensitivity slope more at the front than at the rear and revised the transition into sliding. The **ALP** got a smaller load-sensitivity change on the front axle.

## Misc

- Updated the [gearing and shift-light workbook](../../gearing_shiftlights.xlsx) with the six rally engine exports and the per-gear shift points. The figures on the power curves are in hp. The WRC16 sheet now uses the ratios fitted to the car. Removed eight separate engine curve JSON exports, covering the six rally cars plus RX1 and RX3.

- Updated the piston selector in all three damper workbooks and matched the Linear Piston curves to the in-game settings. The RAx0 workbook now plots shaft speeds up to 1.0 m/s.

- Updated the [aerodynamics workbook](../../aerodynamics.xlsx) with the component measurements and rear-wing crosswind tests. The Rally2 sheet now lets you select the standard car, the WRC16 wing swap or the WRC Kit. For the Kit, the parts gave an estimate of 1478 N of drag and 2050 N of downforce, within 3 N and 1 N of the complete car.

- Added a 500 Hz CSV recorder for the front dampers. In the **vehicle Lua** console, run `extensions.load('astralDamperCsv')`, then `extensions.astralDamperCsv.start()` to record left and right shaft speed and length. Run `extensions.astralDamperCsv.stop()` to finish the file.

- Added a 100 Hz centre differential CSV recorder. It logs vehicle speed, pedal inputs and both shaft speeds, and accounts for the gearing when comparing front and rear speeds. Rear shaft speed is measured upstream of the disconnect clutch. On the WRC17 the recorder also logs both selector positions, effective curve exponents and pedal positions, steering reduction, target phase, blended lock request and applied centre preload.

- Standardized JBeam and Lua comment formatting and aligned the front and rear damper notes on total piston travel and effective damping travel.

### Vehicle presets (`.pc`)

- Removed the WRC16 Gravel preset. The tarmac car now appears as **Rally2 WRC Tribute** under **Prototype / Testing** and loads without a livery.

- Removed the separate 5 kg rear ballast from the 2022 Rally1 gravel preset.

- All 20 rally presets use the **TypeA** cluster (`Astral_gauge_rally`) with the WRC17 mount. RX1 and RX3 use **TypeB** (`Astral_gauge_rx`).

- Each vehicle preset saves launch rpm and torque limits for LC1, LC2 and LC3. The rally setups match the ECU defaults of 75%, 90% and 100% of peak torque. RX1 and RX3 use 40%, 60% and 80%. The three launch speeds are 6,100 / 6,500 / 7,000 rpm on WRC17 Finland and 5,900 / 6,200 / 6,600 rpm on Rally2 Finland.

- Both **Finland** setups now have stiffer springs. Rally2 went from 26 to 28.5 N/mm at the front and from 23.5 to 26 at the rear. WRC17 went from 25 to 27.5 front and from 22.5 to 25 rear. Both use a 22.7 mm rear anti-roll bar in the first mounting hole. Up front, Rally2 uses the middle hole and WRC17 uses the first. I revised the damping on both cars, raised the Rally2 spring height settings by 3 mm at both ends and softened the WRC17 rear hydraulic bump stop by two clicks.

- Softened rebound by two clicks at both ends on Rally2 Tarmac Balanced, to −24R at the front and −18R at the rear.

- Updated the **Circuit, Croatia and Monte Carlo** alignments for Rally2 and WRC17. Both Circuit setups now run 27 psi front and rear, down from 29. Rally2 Croatia now carries 10 kg of ballast at the front and 25 kg at the rear. Both Croatia setups also have revised rebound clicks.

- Raised the front and rear spring height settings by 3 mm on WRC17 Croatia. I also softened high-speed compression at both ends and set the hydraulic bump stops to −4 clicks at the front and −6 at the rear.

- Retuned the **Kenya** dampers on Rally2 and WRC17. Both run −18c front and −16c rear, with revised high-speed compression. On Rally2, front rebound went from −32R to −28R and rear rebound from −28R to −32R. WRC17 front rebound went from −38R to −42R. I also adjusted front toe on WRC17 Kenya.

- Softened RX1 rebound by two clicks at both ends, to −20R front and −26R rear. On RX3, front high-speed compression went from −5C to −7C and rear from −7C to −5C. Rear rebound went from −24R to −26R.

- Revised the front and rear differentials across the rally presets.
  - Rally2 and WRC17 now use a 50° front drive ramp on gravel, with 5+5 friction faces on Balanced and Arctic, 4+4 in Finland and 6+6 in Kenya. Both Arctic setups went from 80° to 70° on the front coast ramp. Both Finland cars run 45 Nm of front preload, with 75 Nm at the rear on Rally2 and 80 Nm on WRC17.
  - On tarmac, both Croatia cars run 45/60 Nm and both Monte Carlo cars use 5+5 up front. The WRC Tribute and Kit each ran 40/80 Nm in 26.11.11. The Tribute now runs 35/50 Nm and the Kit 35/40 Nm. Both went from −12c to −11c rear low-speed compression. Rally1 also got revised preload settings.

- Compared with 26.11.11, WRC17 gravel rear differential preload went from 80 to 65 Nm on Balanced, 60 to 65 on Arctic and 80 to 85 in Kenya. Finland stays at 80 Nm. Rally2 Kenya now runs 70 Nm.

- The WRC17 uses the Gravel Balanced centre diff calibration on all four gravel presets with a 30× brake preload multiplier. All four tarmac presets use Tarmac Balanced with a 25× multiplier. On Gravel Balanced, braking in a straight line with 60% pedal gives about 95% of the brake map’s maximum request. The map reaches its maximum at 74.5% pedal.

- WRC17 rear torque split now depends on the setup. Tarmac Balanced, Tarmac Circuit and Gravel Finland send 63% to the rear. Croatia, Monte Carlo and the remaining gravel setups send 57%.

- On the RX1 preset, centre differential preload went from 20 to 40 Nm and rear preload from 40 to 45 Nm.

- Raised the handbrake lever setting from 0.74 to 0.76 on all 20 rally presets and from 0.60 to 0.62 on RX1 and RX3.

- Cleared obsolete ALS throttle, brake and rpm thresholds from 19 vehicle presets.

- Retook the vehicle preview and the preset thumbnails at higher graphics settings.

## RESERVED FOR THE NEXT UPDATE

- The 2022 Rally1 prototype carries the hybrid unit’s mass. Electric drive and regeneration are planned for a later release.

[Compare 26.11.11 with main on GitHub](https://github.com/ProgUn1corn/qlourie_astral_r/compare/26.11.11...main)
