# Qlourie Astral R — Next release (draft)

**English** | [简体中文](./draft.zh-CN.md)

Back on a new PC, I finally rebuilt the dashboard that came out of Automation. I also went back to the rally engines’ boost figures and spent a fair bit of time on the dampers, particularly on the fast landings in Finland.

## Chassis and bodywork

- **Rebuilt the dashboard mesh.** The original Automation export had rough topology all across the dash. I redid the mesh and split out the centre console so it has its own flexbody attached to the chassis.

- Reshaped the A-pillars and roof. Reworked the lower edge of the windscreen to go with the new wiper, adapted from *EA SPORTS WRC*.

- **Reworked the headlamps.** Low and high beam use the same 25 W and 30 W white LED units as the Vivace. Switching to high beam keeps the low beams on to light the road immediately ahead.

- The four bonnet lamps now work in pairs. The upper pair spreads light across the road and the lower pair projects two spots straight ahead. Bumpers with corner lamps add a wide beam on each side, aimed 25° outwards and 0.7° down to light the inside of bends and the verge. All fitted auxiliary lamps come on with high beam. Dipping the lights switches off both their beams and their visible glow.

- Moved both onboard camera meshes from the body nodes to the front chassis nodes, keeping their roll cage attachments to reduce mesh jitter in replays.

- Retopologized all front lip meshes.

- Fixed the 5 kg that disappeared when fitting the driver with animated hands. The driver reference node now weighs 12 kg in that configuration.

- Moved the middle pair of nodes on both front guards 10 mm higher and closer to the centreline. The Rally Sump Guard also has stiffer, more heavily damped travel limiters and stiffer connections to the splitter.

- Reduced the brake cooling coefficients on the front bumper ducts and rear intakes. For example, the WRC17 front duct options went from 1.48 and 1.40 to 1.25 and 1.15. The blanking plate uses 1.00.

### Aerodynamics

- **Retuned the bumpers and rear wings for more downforce and drag.** On the WRC17, the front bumper and diveplanes take a bigger share of the work. I also repositioned the rear diffuser nodes on the WRC17 and Rally1, restored the two aero triangles on the Rally1 rear undertray and increased the drag from the mud flaps.

- The Rally1 winglets used to catch a pure side wind across an oversized triangle. I redrew those surfaces and checked each rear wing with a 90 km/h wind blowing straight across the car. Fitting the wing added 137 N of side force on Rally1 and 115 N on WRC17. Under the same test, Rally2 added 22 N, WRC16 38 N, the WRC Kit 37 N and RX1 36 N. I also removed the visible fin from the WRC16 and RX1 wings.

I measured each complete car with a 180 km/h headwind. The first two columns use the tarmac setups for the rally cars and the race setup for RX1.

| Car | Drag (N) | Downforce (N) | Gravel drag (N) | Gravel downforce (N) |
|---|---:|---:|---:|---:|
| WRC17 | 2443 | 3909 | 2452 | 3610 |
| Rally1 | 2006 | 3318 | 1990 | 2909 |
| Rally2 | 1369 | 1769 | 1353 | 1256 |
| Rally2 WRC Kit | 1475 | 2049 | — | — |
| RX1 | 1623 | 2211 | — | — |

On tarmac the complete WRC Kit gains **280 N of downforce for 106 N of extra drag** over the regular Rally2. With the rear wing off, I could also compare the wings themselves. The Kit wing added 704 N of downforce, the twin-element RX1 wing 768 N and the WRC16 wing 811 N. I tested the Kit and WRC16 wings on the same Rally2.

### Cockpit instruments

- Rebuilt the instrument cluster mesh and repaired its topology. All 20 rally presets use **TypeA** (`Astral_gauge_rally`) with the WRC17 mount. RX1 and RX3 use **TypeB** (`Astral_gauge_rx`), which includes the rear-view mirror, extra brake light and stall warning. Both clusters share the 800 × 480 Skia display and use the shift-light calibration from the fitted ECU.

- Road puts speed first and shows gear, engine rpm, coolant temperature and fuel. Green turn arrows flash in sync with the exterior indicators. The header also shows low beam in green and high beam in blue. Stage puts the gear and rpm in the centre. The cyan, yellow and red bands follow the same per-gear thresholds and flash signal as the physical shift lights.

- The co-driver screen opens on vehicle speed in km/h or mph, boost in bar, coolant and oil temperatures, fuel remaining and a colour-coded MAP number. Bind **Cycle Pages** to switch between engine readings and brakes. The co-driver’s selected page stays visible while the driver changes MAP or BOOST or prepares to launch.

- The brakes page shows disc surface temperature (°C) at each wheel on the left and front and rear brake pressure bars on the right. Both bars use front circuit pressure at full pedal as 100%. The rear reading follows the balance bar setting and the two master cylinder sizes. On Rally2 Tarmac Balanced, full pedal fills the front bar and brings the rear to about 57%.

- Selecting LC1, LC2 or LC3 brings up **LAUNCH CONTROL** and the new preset on the driver’s screen for 1.6 seconds, matching the MAP and BOOST adjustment pages. Pressing Start opens **LAUNCH READY** with the selected preset, its torque limit as a percentage and its launch rpm limit. While the program is active, the left panel turns red at the launch light threshold.

<details>
<summary>Cockpit display previews</summary>

The 800 × 480 previews below show sample readings. The driver’s numbers refresh at up to 30 Hz, Stage samples the shift lights at up to 60 Hz and the co-driver’s pages refresh at up to 15 Hz.

| Display previews |   |
|---|---|
| ![Road](./1.png)<br>1. Road | ![Stage with shift lights off](./2.png)<br>2. Stage with shift lights off |
| ![Stage with all three bands lit](./3.png)<br>3. Stage with all three bands lit | ![Engine MAP selection](./4.png)<br>4. Engine MAP selection |
| ![BOOST adjustment](./5.png)<br>5. BOOST adjustment | ![Launch preset selection](./6.png)<br>6. Launch preset selection |
| ![Launch Ready](./7.png)<br>7. Launch Ready | ![Launch Ready with the launch light on](./8.png)<br>8. Launch Ready with the launch light on |
| ![Co-driver speed and engine readings](./9.png)<br>9. Co-driver speed and engine readings | ![Co-driver brakes](./10.png)<br>10. Co-driver brakes |

</details>

## Engine and transmission

- **Corrected the rally boost pressure.** I’d read 2.5 bar absolute as 2.5 bar on the boost gauge. Turbo A and B now target **1.5 bar gauge (21.75 psi)** in competition trim. The compressor pressure curve reaches that figure at about 162,500 turbo rpm and continues above it. The electronic wastegate controls boost. Both turbos use a pressure rise rate setting of 60 psi/s.
  - I folded the old Rally2 intake correction into the shared 1.6-litre engine, then refitted the ECU and restrictor curves to keep the power bands the cars had before. The 32 mm Rally2 makes **290 PS**, and the same engine and ECU with the Kit’s 33 mm restrictor makes **307 PS**.
  - Smoothed the dip around 2,000–2,500 rpm on the naturally aspirated curves and the step at 800–850 rpm on the rally ECUs.
- **RX1 turbo and 45 mm restrictor.** The compressor reaches the **3.5 bar gauge (50.763 psi)** race target at 150,000 turbo rpm. With the 45 mm restrictor, the BeamNG engine curve gives 602 hp and 842 Nm. Removing the restrictor gives 1,024 hp and 1,134 Nm on the same Race MAP and boost setting.

- **WRC16 now limits engine speed to 6,500 rpm in Road and 8,500 rpm in Stage**, up from 5,500 and 7,650 rpm. In Stage, the WRC block allows 8,500 rpm and the Rally2 block allows 7,500 rpm, including in the WRC Kit. Both engines now share the same time-based cut settings across ECUs.
  - WRC16 and the Rally2 WRC Kit share one 33 mm restrictor calibration. The WRC16 ECU carries its high-rpm correction in `torqueModIntake`. Peak torque stays at 411 Nm near 4,450 rpm. Peak power now reaches 310.3 hp at 6,740 rpm, up from 6,000 rpm on the previous curve. Boosted torque falls to 267 Nm at 7,500 rpm, 238 Nm at 8,000 and 199 Nm just before the 8,500 rpm limiter. The Kit retains its existing power and torque curves through its 7,500 rpm limiter.
  - The sixth-gear shift light on both gearsets now flashes at 8,500 rpm. Each of the three WRC16 launch presets can be set from 4,500 to 8,500 rpm in 100 rpm steps.

- **Every car spawns in MAP 1 (Road).** Press `Ctrl+Q` or click the icon beside the tach to advance one map. Each position can also be bound directly to a wheel rotary.
  - Road uses a 150 ms ignition cut on powered upshifts and silences exhaust pops on lift, braking and upshifts. Switching back to Stage restores the 52 ms cut on the six-speed sequential or 58 ms on the five-speed.
  - Arcade lowers its high-load upshift and downshift points to suit the Road rev limit, so it can shift up at full throttle. Stage restores the competition shift points. Both gearboxes use the Vivace rally sequential’s automatic clutch settings for pulling away.

**Rally engine MAPs**

| MAP | Mode | Pedal curve | ALS | Suggested use |
|---|---|---|---|---|
| 1 | Road | Progressive | Off | Road sections |
| 2 | Stage Soft | Subtle Linear | Off | Ice, snow or very slippery stages |
| 3 | Stage Low | Subtle Linear | Soft (14%) | Loose or slippery gravel |
| 4 | Stage Med | Subtle Linear | Medium (35%) | Firm gravel or wet tarmac |
| 5 | Stage High | Subtle Linear | Aggressive (100%) | High-grip stages, including dry tarmac |

ALS percentages give the available anti-lag power.

**RX1 and RX3 engine MAPs**

| MAP | Mode | Pedal curve | ALS | Suggested use |
|---|---|---|---|---|
| 1 | Road | Progressive | RX1 off / RX3 not fitted | Paddock and transit, zero target boost on RX1 |
| 2 | Wet | Progressive | RX1 10% / RX3 not fitted | Wet or low-grip laps |
| 3 | Race | Subtle Linear | RX1 60% / RX3 not fitted | Standard race setup |

Both RX cars keep the Road icon. The Wet and Race buttons now have white circular faces with cutout lettering that shows WET in rally blue and RACE in red.

The upper-left corner of the driver display reads `ROAD`, `WET` or `RACE` according to the selected mode. The MAP indicators on both cockpit displays match the HUD buttons, with MAP 2 in blue and MAP 3 in red.

RX3 Road and Wet share the Progressive pedal curve. Road caps combustion torque at 50% of the engine’s rated peak torque and Wet at 80%. Race allows full output (100%). While launch control is active, its preset sets the torque limit. Releasing the handbrake restores the current MAP’s limit.

### Electronic wastegate (eWasteGate)

The turbocharged rally cars and RX1 set a boost target from engine rpm and mapped throttle. At each engine speed there are two pressure targets, one with the throttle closed and one at full load. Opening the throttle progressively blends between them. For example, 50% mapped throttle takes the target 65% of the way from the closed-throttle value to the full-load value. All pressures below are gauge pressures.

| Car and turbo | Closed throttle requests zero boost up to | Full throttle first requests full boost at |
|---|---:|---:|
| WRC17 (Turbo A) | 4,800 rpm | 5,500 rpm |
| Rally1 2022 (Turbo A) | 5,500 rpm | 6,000 rpm |
| Rally1 2025 (Turbo A) | 5,200 rpm | 5,850 rpm |
| Rally2, Rally2 WRC Kit and WRC16 (Turbo B) | 4,250 rpm | 5,100 rpm |
| RX1 (Turbo RX) | 4,500 rpm | 2,200 rpm |

- **Braking and downshifting.** In WRC17 Stage with zero BOOST trim, a closed-throttle downshift from 6,000 to 6,500 rpm raises the target from about 0.45 to 0.87 bar. The brake pedal has no separate trigger. With left-foot braking, the ECU still reads how much throttle you are holding. The shaft takes time to accelerate, so the gauge and turbo whine can lag behind the target.
- **BOOST rotary.** The driver can subtract 0, 20, 40 or 80 mbar on the move. Turbo A and B have a nominal Stage target of 1.50 bar at full load, so selecting −80 mbar brings it to about 1.42 bar. Road requests zero boost and remembers the trim for the return to Stage. Boost control also works in Stage Soft with ALS off.
- **Free-revving.** At a standstill in neutral or with the clutch fully disengaged, the normal rally target is capped at 1.5 psi (about 0.10 bar). Engaging the clutch in gear or picking up road speed releases the cap progressively. During an active launch the ECU uses the same throttle and rpm curves with the free-rev cap and race BOOST trim suspended.

RX1 Wet and Race now request 43% of base boost on a closed throttle at 6,500 rpm and 47% at 7,500 rpm. On the bench, braking from 6,600 rpm in fourth and shifting to third after 1.83 seconds raised measured boost from about 0.96 to 1.18 bar in Race. Wet peaked at 0.98 bar on the same downshift. Road requests zero boost.

### Anti-lag (dynamicAntiLag)

On rally cars, the wastegate controller looks up the shaft speed needed to produce the requested pressure on the fitted turbo. ALS compares that speed with actual shaft rpm and adds turbine power while the shaft is short of target. The three ALS levels share the same target. Stage Low can request up to 14% of the available assist, Stage Med 35% and Stage High 100%. As the shaft catches up, the request falls. In Stage Soft the engine’s exhaust alone spins up the turbo.

**How much difference does the MAP make?** On the BeamNG bench, the Finland setups lifted at 6,600 rpm in fourth gear, braked lightly for 1.83 seconds, then went back to full throttle. The times below are estimated from the 60 Hz pressure trace and run until boost reaches 1.0 bar.

| Finland setup | MAP 2 / Off | MAP 3 / Soft | MAP 4 / Medium | MAP 5 / Aggressive |
|---|---:|---:|---:|---:|
| WRC17 | 0.68 s | 0.54 s | 0.42 s | 0.25 s |
| Rally2 | 0.60 s | 0.33 s | 0.24 s | 0.12 s |

**Exhaust pops.** On Stage, instant and sustained afterfire scale from ×1 at zero assist to ×20 at full assist. On WRC17 and Rally2 the base coefficients are 4.2 instant (as on the Vivace NGRC1) and 3 sustained. At maximum demand in Low, Med and High, that gives 15.37 / 32.13 / 84 instant and 10.98 / 22.95 / 60 sustained. WRC16 and both Rally1 ECUs keep their instant base of 60, reaching 1,200 in High. Turbo A and B also apply ×1.5 to sustained pop volume. Launch at idle has its own ignition behaviour, described below.

**Rallycross.** RX1 Wet and Race use the shaft speed corresponding to the current boost request. Wet can use up to 10% of the available ALS assist and Race up to 60%. The RX turbo uses a pressure rise rate of 80 psi/s. With the 45 mm restrictor, the same fourth-gear lift put both maps near 0.95 bar before reapplication. Half a second after full throttle, Wet reached 2.74 bar and Race reached 3.47 bar. During an active launch, the shaft target follows engine rpm and mapped throttle with the normal BOOST trim suspended. The naturally aspirated RX3 uses launch rpm and torque limits.

### Launch control (launchControl)

Each setup saves three pairs of settings for LC1, LC2 and LC3. Launch rpm is adjustable in 100 rpm steps. The torque cap ranges from 50% to 100% of peak engine torque on rally cars and from 40% to 100% on RX1 and RX3, in five-point steps. For example, WRC17 Finland ships with 6,100 / 6,500 / 7,000 rpm and Rally2 Finland with 5,900 / 6,200 / 6,600 rpm. All rally ECUs and vehicle presets default to 75% in LC1, 90% in LC2 and 100% in LC3. The LC preset sets rpm and torque. The engine MAP determines the available ALS power. RX1 and RX3 default to 40% of peak engine torque in LC1, 60% in LC2 and 80% in LC3.

1. **Select and arm.** Choose a preset with the LC icon or a bound input. The main dash briefly shows **LAUNCH CONTROL** and the preset. In Stage, at 1.8 km/h or less, press *Toggle Launch Control*. The button turns red and **LAUNCH READY** shows the selected rpm limit. While waiting for the handbrake, normal engine limits apply and ALS assist is zero.
2. **Pull to the handbrake release threshold and apply throttle.** On AWD cars, rear drive disconnect and launch activation share the center differential’s **Handbrake Release** setting, which defaults to 40%. The front-wheel-drive RX3 uses a fixed 40%. If the handbrake is already at or above the threshold when you arm, launch starts immediately. A 0% setting still requires some handbrake input. The torque cap takes effect and the temporary limiter cuts as the engine reaches the preset rpm. On rally cars, a closed-throttle idle can produce launch pops with ALS enabled while requesting zero turbine assist. Opening the throttle raises the boost target. The selected ALS level helps build pressure, or exhaust alone does the work with ALS off.
3. **Release and launch.** Dropping below the threshold or fully releasing the handbrake clears the launch limiter and torque cap and stops launch ALS. The red button and **LAUNCH READY** remain, so pulling back to the threshold before 10 km/h reapplies the same preset. At 10 km/h the system exits automatically. Pressing the button again or selecting Road also exits. To select another LC preset while armed, cancel first.

### Transmission and sound

- **Retuned the WRC17 active centre differential.** I tried 10, 20, 30 and 40 Nm of base preload and brake multipliers from 20× to 40×. I used the fixed-coupling Rally2 as a reference because even that car showed some front-to-rear shaft speed difference in the logs. Under hard braking I wanted the WRC17 to behave much like the Rally2. The part I paid closest attention to was what happened as I eased off the brake into a corner. On tarmac, I also found it easier to spin on the throttle out of a hairpin at 30 Nm than at 40 Nm.
  - The biggest difference in how I could use the pedals came from the shape of the maps. Halfway through each pedal’s **configured travel**, the old brake curve (`x^0.67`) had added 63% of the available increase in lock. The new curve (`1 − (1 − x)²`) has added 75% there. On throttle, `x^1.59` gave 33% at the midpoint, and `x²` gives 25%. That leaves more room to meter the throttle on exit while building most of the brake lock by mid-stroke.
  - I settled on a lighter base preload for coasting and used the brake multiplier to bring the axles together under braking. On Gravel Balanced, braking in a straight line with 60% pedal gives about 95% of the brake map’s maximum request. The map reaches its maximum at 74.5% pedal.
  - Base preload is 20 Nm before final-drive multiplication. All four gravel presets use the Gravel Balanced calibration with a 30× brake preload multiplier. All four tarmac presets use Tarmac Balanced with a 25× multiplier.

- **The WRC17 now has separate five-position throttle (THR) and brake (BRAKE) centre diff controls.** Both start at 3, which reproduces the calibration above. At half the configured throttle travel, positions 1–5 request 15%, 20%, 25%, 30% and 35% of the available increase in lock. The corresponding brake values are 65%, 70%, 75%, 80% and 85%. A higher THR setting adds more lock as you feed in throttle on exit. A higher BRAKE setting retains more lock as you ease off the brake on entry. All five curves meet at the ends of their effective travel.
  - Use `Ctrl+Left/Right` to lower or raise THR and `Ctrl+Down/Up` to lower or raise BRAKE. Each position can also be bound directly. The driver display shows both settings under `CENTER DIFF` and highlights the one you changed in cyan. The driving page returns 1.6 seconds after the last change. Launch Ready takes priority.
  - The [centre diff workbook](../../center_diff_rotary.xlsx) shows how each selector position changes lock through the pedal travel.

- All AWD cars now disconnect the propshaft at the rear differential input when the handbrake reaches the setup threshold (40% by default). Adjust **Handbrake Release** under **Differentials → Active Map 1.Master** on WRC17 or **Differentials → Center** with the other AWD centre transmissions. The centre transmission can keep the propshaft turning while the rear brakes lock the wheels. The WRC17 continues to apply its throttle, brake and coast lock maps. The RX1 keeps its mechanical centre LSD settings and existing engine-clutch assist.
  - On all AWD cars, the PEAL rear clutch opens at rate 32 when handbrake input reaches the threshold and re-engages at rate 8 when input falls below it. Reversing the lever mid-transition starts from the current clutch capacity.
  - At full engagement, the PEAL clutch can transmit about 3,059 Nm at the propshaft. This calibration takes the Rally2 fixed centre coupling’s 8,000 Nm limit and scales it by the output gear ratio (`8,000 × 13 / 34`). The powertrain diagram now shows the PEAL with the standard shaft icon.
  - In straight-line, third-gear coast tests from about 69 km/h on the Tarmac Balanced setups, the clutch retained about 1.2% of its torque capacity 150 ms after the handbrake pull. After a one-second hold, it recovered half its capacity in about 100 ms and 95% in about 390 ms. In the first 240 ms of the pull, average front wheel speed fell below vehicle speed by a peak of 0.65–0.89 km/h across two WRC17 runs and 3.63 km/h in both Rally2 runs.

- Raised the fixed centre coupling’s torque limit from 4,000 to 8,000 Nm on Rally2, the WRC Kit, WRC16 and both Rally1 prototypes. The centre coupling stays engaged when the rear clutch opens.

- On the RX1 preset, centre differential preload went from 20 to 40 Nm and rear preload from 40 to 45 Nm.

- Lengthened the Rally1 five-speed Type-A gearset and the WRC17 six-speed Type-B gearset. The race flywheel’s added inertia went from **0.0200 to 0.0265 kg·m²**, and the shared 1.6-litre’s base engine braking torque went from 35 to 40 N·m.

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

## Suspension

- The old Type-A valving is now the **Linear Piston**, and Type-B is the **Digressive Piston**. I tried making the shim stacks interchangeable, but a stiff stack on the digressive piston could give much the same curve as the linear setup. Each piston now comes with its own stack.

- On the **Linear Piston**, tightening high-speed compression (HSC) brings the second knee in earlier and steepens the curve beyond it. On the **Digressive Piston**, HSC moves the first knee over twice its previous range and keeps the original curve at the middle click.
  - From full soft to full hard, the tarmac Linear knee moves from 0.54 to 0.28 m/s. On gravel, the soft, middle and hard settings are 0.78, 0.62 and 0.46 m/s.

- I added high-speed compression to the Linear Piston on tarmac, gravel and RX. Tarmac changed the most. At the default tarmac settings (−12c and the middle HSC click), the second knee is still at 0.41 m/s. At 0.5 m/s each damper now makes 99 N more compression force. At 1.0 m/s it went from 4,499 to 5,148 N, a gain of 649 N. At 2.0 m/s the gain reaches 1,749 N.

- Widened the rebound adjuster’s effect on the LRS damping multiplier from ±0.05 to ±0.15 around the midpoint. I also softened the hydraulic rebound stops front and rear. WRC17 tarmac now uses 2,000 N·s/m, while WRC17 gravel, Rally1 gravel and RX1 use 1,000 N·s/m.

- Softened rebound by two clicks at both ends on Rally2 Tarmac Balanced, to −24R at the front and −18R at the rear.

- Softened RX1 rebound by two clicks at both ends, to −20R front and −26R rear. On RX3, front high-speed compression went from −5C to −7C and rear from −7C to −5C. Rear rebound went from −24R to −26R.

- Revised the camber and toe offsets in the Rally2, WRC17 and Rally1 suspension geometry.

- Stiffened the spring collar guides on both Rally2 tarmac front struts (RA60). Also stiffened the front and rear strut guides on Rally2, WRC17, Rally1 and RX.

- Retuned the tyres.
  - On the **GX and G gravel tyres**, the tread coefficient went from 0.88 to 0.90. I also adjusted the transition into sliding and the way grip changes under load.
  - On the **FX and F tarmac tyres**, I reduced the load-sensitivity slope more at the front than at the rear and revised the transition into sliding. The **ALP** got a smaller load-sensitivity change on the front axle.

## Misc

- Removed the WRC16 Gravel preset. The tarmac car now appears as **Rally2 WRC Tribute** under **Prototype / Testing** and loads without a livery.

- Both **Finland** setups now have stiffer springs. Rally2 runs 28.5 N/mm front and 26 rear, and WRC17 runs 27.5 front and 25 rear. Both use a 22.7 mm rear anti-roll bar in the first mounting hole. Up front, Rally2 uses the middle hole and WRC17 uses the first. I revised the damping on both cars, raised the Rally2 spring height settings by 3 mm at both ends and softened the WRC17 rear hydraulic bump stop by two clicks.

- Revised the front and rear differential setups across the rally presets. Rally2 and WRC17 now use a 50° front drive ramp on gravel, with 5+5 friction faces on Balanced and Arctic, 4+4 in Finland and 6+6 in Kenya. Both Finland cars run 45 Nm of front preload, with 75 Nm at the rear on Rally2 and 80 Nm on WRC17. On tarmac, both Croatia cars run 45/60 Nm and both Monte Carlo cars use 5+5 up front. WRC16 and Rally1 also got revised preload settings. The Rally2 WRC Kit now runs 35 Nm front and 40 Nm rear, with rear low-speed compression adjusted from −12c to −11c.

- Updated the **Circuit, Croatia and Monte Carlo** alignments for Rally2 and WRC17. Both Circuit setups now run 27 psi front and rear, down from 29. Rally2 Croatia now carries 10 kg of ballast at the front and 25 kg at the rear. Both Croatia setups also have revised rebound clicks.

- Retuned the **Kenya** dampers on Rally2 and WRC17. Both run −18c front and −16c rear, with revised high-speed compression and rebound. I also adjusted front toe on WRC17 Kenya.

- Added 5 Nm of rear differential preload to all four WRC17 gravel setups. Balanced and Arctic now run 65 Nm, Finland 80 Nm and Kenya 85 Nm. Rally2 Kenya runs 70 Nm.

- WRC17 rear torque split now depends on the setup. Tarmac Balanced, Tarmac Circuit and Gravel Finland send 63% to the rear. Croatia, Monte Carlo and the remaining gravel setups send 57%.

- Raised the front and rear spring height settings by 3 mm on WRC17 Croatia. I also softened high-speed compression at both ends and set the hydraulic bump stops to −4 clicks at the front and −6 at the rear.

- Raised the handbrake lever setting from 0.74 to 0.76 on the Finland, Kenya, Circuit, Croatia and Monte Carlo setups for both Rally2 and WRC17.

- Updated the [gearing and shift-light workbook](../../gearing_shiftlights.xlsx) with the six rally engine exports and the per-gear shift points. The figures on the power curves are in hp. The WRC16 sheet now uses the ratios fitted to the car. Removed six separate engine curve JSON exports and cleared obsolete ALS throttle, brake and rpm thresholds from ten vehicle presets.

- Updated the piston selector in all three damper workbooks and matched the Linear Piston curves to the in-game settings. The RAx0 workbook now plots shaft speeds up to 1.0 m/s.

- Updated the [aerodynamics workbook](../../aerodynamics.xlsx) with the component measurements and rear-wing crosswind tests. The Rally2 sheet now lets you select the standard car, the WRC16 wing swap or the WRC Kit. For the Kit, the parts gave an estimate of 1478 N of drag and 2050 N of downforce, within 3 N and 1 N of the complete car.

- Added a 500 Hz CSV recorder for the two front dampers. In the vehicle Lua console, run `extensions.astralDamperCsv.start()` to load the recorder and begin sampling shaft speed and length on both sides. Run `extensions.astralDamperCsv.stop()` to finish the file.
- Added a 100 Hz centre differential CSV recorder. It logs vehicle speed, pedal inputs and both shaft speeds, and accounts for the gearing when comparing front and rear speeds. Rear shaft speed is measured upstream of the disconnect clutch. On the WRC17 the recorder also logs both selector positions, effective curve exponents and pedal positions, steering reduction, target phase, blended lock request and applied centre preload.

- Standardized JBeam and Lua comment formatting and aligned the front and rear damper notes on total piston travel and effective damping travel.

- Retook the vehicle preview and the preset thumbnails at higher graphics settings.

[Compare 26.11.11 with main on GitHub](https://github.com/ProgUn1corn/qlourie_astral_r/compare/26.11.11...main)
