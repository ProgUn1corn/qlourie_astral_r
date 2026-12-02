# Qlourie Astral R — Next release (draft)

**English** | [简体中文](./draft.zh-CN.md)

**Back on a new PC, I finally rebuilt the dashboard that came out of Automation.** I also went back to the rally engines’ boost figures and spent a fair bit of time on the dampers, particularly on the fast landings in Finland.

## Chassis and bodywork

- **Rebuilt the dashboard mesh.** The original Automation export was topology gore from one end of the dash to the other. I redid the mesh and split out the centre console so it has its own flexbody attached to the chassis.

- Reshaped the A-pillars and roof. Reworked the lower edge of the windscreen to go with the new wiper, adapted from **EA SPORTS WRC's Yaris Rally1 model.**

- Repositioned the wiper and instrument cluster and resized the bonnet cut-out to improve the view from the driver’s seat.

- **Reworked the exterior lighting.**
  - After BeamNG switched to physically based lighting in 0.39, the Astral’s headlamps were too dim and projected the wrong beam pattern. Low and high beam now use BeamNG’s standard 25 W and 30 W white LED units. The low beams stay on with high beam to light the road close to the car. [BeamNG 0.39 lighting changes](https://www.beamng.com/game/news/patch/beamng-drive-v0-39/)
  - I used Lazer Lamps’ published figures for its four-lamp rally pod to set up the bonnet lights. The upper pair spreads light across the road and the lower pair throws two spots straight ahead. [Lazer Lamps four-lamp pod specifications](https://www.lazerlamps.com/eu/fiesta-mkii-4-lamp-rally-pod.html)
  - Bumpers with corner lamps add a wide beam on each side, aimed 25° outwards and 0.7° down to light the inside of bends and the verge. All fitted auxiliary lamps come on with high beam. Dipping the lights switches off both their beams and their visible glow.
  - Softened the edges of the bonnet beams so they blend across the road and rock faces. Fixed the red light that spilled across the front of the car with the pod fitted.
  - The tail and brake lights now project from four positions on the model. The outer pair stays on the body and the inner pair follows the steel or composite tailgate. The indicators and reversing lamps now use BeamNG’s amber and white LED units.
  - On the RX1 and RX3, the high-mounted brake light inside the rear window now casts red light behind the car under braking. The three segments share a single 325 cd LED source at the centre of the strip.

- Moved both onboard camera meshes from the body nodes to the front chassis nodes, keeping their roll cage attachments to reduce mesh jitter in replays.

- Retopologized all front lip meshes.

- Fixed the 5 kg that disappeared when fitting the driver with animated hands.

- Set the Rally1 dummy hybrid unit to **80 kg**, split equally between its two mounting nodes. Removing the unit takes 80 kg off the same car.

- Moved the middle pair of nodes on both front guards 10 mm higher and closer to the centreline. The Rally Sump Guard also has stiffer, more heavily damped travel limiters and stiffer connections to the splitter.

- **Fixed several left/right differences in the chassis and bodywork.**
  - Two right-hand chassis damping beams were attached to the left side. They now use the matching right-hand nodes. Both door variants also have the same centre chassis attachment on each side.
  - Moved the Rally1 left rear fender support node back to the left side and matched the deformation thresholds on its two front fenders. The left and right headlamp braces now also share the same deformation threshold on the standard and RX headlamps.
  - Matched the mounting points on all four sets of side skirts, added the missing attachment on the WRC17 rear bumper and aligned the front mud flaps and Rally2 Safari bull bar from side to side. Corrected the winding of one triangle on the left rear wheel arch patch.

- **Aerodynamics.**
  - **Retuned the bumpers and rear wings for more downforce and drag.** On the WRC17, the front bumper and diveplanes take a bigger share of the work. I also repositioned the rear diffuser nodes on the WRC17 and Rally1, restored the two aero triangles on the Rally1 rear undertray and increased the drag from the mud flaps.
  - Reshaped the Rally1 winglet triangles and retuned the endplates to reduce the side force on the tail in a slide. In a 90 km/h crosswind at 90°, fitting the wing added 137 N of side force on Rally1, 115 N on WRC17, 22 N on Rally2, 38 N on WRC16, 37 N on the WRC Kit and 36 N on RX1. I also removed the visible fin from the WRC16 and RX1 wings.
  - Complete-car readings at 180 km/h in a headwind, with the rally cars in tarmac trim and RX1 in race trim.

    | Car | Drag (N) | Downforce (N) |
    |---|---:|---:|
    | WRC17 | 2443 | 3909 |
    | Rally1 | 2006 | 3318 |
    | Rally2 | 1369 | 1769 |
    | Rally2 WRC Kit | 1475 | 2049 |
    | RX1 | 1623 | 2211 |

- **Rebuilt the cockpit instruments.**
  - Remodelled the cluster and cleaned up its topology. The rally cars share the TypeA cluster and RX uses TypeB. Both have an 800 × 480 Skia display and read the shift-light calibration from the fitted ECU.
  - Road puts speed first, with gear, engine rpm, coolant temperature and fuel alongside it. The turn arrows and headlamp indicators follow the exterior lights.
  - Stage puts gear and rpm in the centre. The coloured bands follow the physical shift lights, including the flash point for each gear. RX uses the Wet and Race labels on its competition pages.
  - The co-driver can press `\` (**Cycle Pages**) to switch between speed, boost, temperatures, fuel and the active MAP, or four disc surface temperatures and the two brake circuit pressures.
  - Changing MAP, BOOST or the launch preset brings up the selection for 1.6 seconds. The launch page takes priority and shows the selected rpm and torque limit. Its red lamp and **RELEASE OK** message mark two different points in the start procedure.
  - Both cockpit screens now work in BeamNG replays. Scrub the timeline to check gear, engine rpm, speed and boost at that point in the run. Older replays can also show the Road, Stage and launch pages when they contain the corresponding vehicle data.
  - Replays recorded with this version also remember which pages were on screen. You can see the MAP, BOOST, launch preset and WRC17 centre diff selections as they appeared, and when the co-driver switched from the powertrain page to the brake page.

<details>
<summary>Cockpit display previews</summary>

The previews use sample readings. The driver’s numbers refresh at up to 30 Hz, the Stage shift lights at up to 60 Hz and the co-driver’s pages at up to 15 Hz. Updating every number at 60 Hz put extra load on the renderer during testing.

| Display previews |   |
|---|---|
| ![Road](./1.png)<br>1. Road | ![Stage with shift lights off](./2.png)<br>2. Stage with shift lights off |
| ![Stage with all three bands lit](./3.png)<br>3. Stage with all three bands lit | ![Engine MAP selection](./4.png)<br>4. Engine MAP selection |
| ![BOOST adjustment](./5.png)<br>5. BOOST adjustment | ![Launch preset selection](./6.png)<br>6. Launch preset selection |
| ![Waiting for the handbrake](./7.png)<br>Launch standby | ![Handbrake applied at idle](./17.png)<br>Launch armed |
| ![Launch lamp lit](./8.png)<br>Armed, above the lamp threshold | ![Launch rpm reached](./18.png)<br>Ready to release |
| ![Co-driver powertrain](./9.png)<br>9. Co-driver powertrain | ![Co-driver brakes](./10.png)<br>10. Co-driver brakes |

</details>

## Engine and transmission (THIS IS EXTREMELY HUGE AGAIN!)

- **Corrected the rally boost pressure.** I had read 2.5 bar absolute as 2.5 bar on the boost gauge. The TR25A and TR25B now target **1.5 bar gauge (21.75 psi)**. Their compressor curves reach that pressure at about 162,500 shaft rpm and extend above it. The electronic wastegate regulates the pressure and both turbos use a 60 psi/s pressure-rise setting.
  - I folded the old Rally2 intake correction into the shared 1.6-litre engine, then refitted the ECU and restrictor curves to keep the power bands the cars had before. The 32 mm Rally2 makes **290 hp**, and the same engine and ECU with the Kit’s 33 mm restrictor makes **307 hp**.
  - Retuned shaft inertia and the exhaust drive curves separately for the two turbos. With ALS off, you can feel the delay when you pick up the throttle again.
  - Smoothed the dip around 2,000–2,500 rpm on the naturally aspirated curves and the step at 800–850 rpm on the rally ECUs.

- **RX1’s TR45A** reaches its **3.5 bar gauge (50.763 psi)** Race MAP target at 150,000 shaft rpm. On the BeamNG bench the 45 mm restrictor gave about 600 hp and 842 Nm. Taking it out on the same Race MAP and boost setting gave over 1,000 hp and about 1,134 Nm.

- Increased the time-based rev limiter’s cut setting from 0.015 to 0.10 s and set its maximum rpm drop to 100 rpm.

- **WRC16 now revs to 8,500 rpm in Stage.** It shares the Kit’s 33 mm restrictor and carries its own high-rpm intake correction in the ECU. Peak torque is 411 Nm at about 4,450 rpm. Peak power moved from around 6,000 to 6,740 rpm and now reaches 310.3 hp. Torque tails off to 267 Nm at 7,500 rpm, 238 at 8,000 and 199 just below the limiter. The Kit keeps its 7,500 rpm limit.
  - The sixth-gear shift light on both gearsets now flashes at 8,500 rpm. Each of the three WRC16 launch presets can be set from 4,500 to 8,500 rpm in 100 rpm steps.

- **Redesigned the engine maps.** Each MAP selects the pedal curve and competition settings. Road idles at 1,000 rpm and disables ALS and launch control. On turbocharged cars it requests zero boost.

    **Rally engine maps**

    | MAP | Mode | Pedal | ALS | Suggested use |
    |---|---|---|---|---|
    | 1 | Road | Progressive | Off | Road sections |
    | 2 | Stage Soft | Progressive | Off | Ice, snow or very slippery stages |
    | 3 | Stage Low | Subtle Linear | Soft (14%) | Loose or slippery gravel |
    | 4 | Stage Med | Subtle Linear | Medium (35%) | Regular gravel or tarmac |
    | 5 | Stage High | Aggressive | Aggressive (100%) | High-grip stages, including smooth dry tarmac |

    **RX engine maps**

    | MAP | Mode | Pedal | RX1 boost (gauge) | RX1 ALS assist | RX3 torque limit | Suggested use |
    |---|---|---|---:|---:|---:|---|
    | 1 | Road | Progressive | 0 bar | Off | 50% | Paddock and transit |
    | 2 | Wet | Progressive | 3.00 bar | 10% | 80% | Wet or low-grip laps |
    | 3 | Race | Subtle Linear | 3.50 bar | 100% | 100% | Standard race setup |

Every car spawns in **MAP 1 (Road)**. Press `Ctrl+Q` or click the icon beside the tachometer to advance one MAP. You can also bind each position to a rotary switch. Resetting the vehicle keeps the chosen MAP and BOOST trim. A fresh spawn starts in Road with zero trim.

- **Electronic wastegate.** The ECU uses engine rpm to look up a closed-throttle and a full-throttle pressure target. The mapped pedal request blends between them. These figures are targets with the competition MAP selected and zero BOOST trim.

  | Car | Zero target on a closed throttle through | Full target on an open throttle from |
  |---|---:|---:|
  | WRC17 | 4,800 rpm | 5,500 rpm |
  | Rally1 2022 | 5,500 rpm | 6,000 rpm |
  | Rally1 2025 | 5,200 rpm | 5,850 rpm |
  | Rally2 and WRC Kit | 4,550 rpm | 5,100 rpm |
  | WRC16 Tribute | 4,550 rpm | 5,300 rpm |
  | RX1 | 4,500 rpm | 2,200 rpm |

  - On a closed-throttle WRC17 downshift from 6,000 to 6,500 rpm, the target rises from about 0.45 to 0.87 bar. The brake pedal has no separate trigger. Left-foot braking still allows the driver to hold some throttle, and the boost gauge follows the pressure the turbo actually builds.
  - On Rally2 and the WRC Kit, the closed-throttle curve starts 500 rpm earlier, so a downshift can call for boost sooner.
  - RX1 now requests more boost at high rpm with the throttle closed. Braking in Race and downshifting from fourth at 5,250 rpm brought measured boost back from 1.60 to 2.01 bar. Wet’s lower ALS setting gave only a small rise on the same shift.
  - The BOOST rotary trims 0, 20, 40 or 80 mbar off the target. On either TR25, −80 mbar brings 1.50 bar down to about 1.42 bar at full load. Road remembers the trim for the return to competition. The wastegate also works with ALS off.
  - RX1 Wet scales its throttle and rpm targets to 3.00 bar. The BOOST dial keeps its position across MAP changes. At −80 mbar, full throttle requests 2.92 bar in Wet and 3.42 bar in Race. On the default keyboard, `;` lowers the boost level and `'` raises it.
  - Free-revving in neutral or with the clutch fully disengaged at a standstill caps the target at 1.5 psi (about 0.10 bar). Engaging the clutch in gear or gaining road speed progressively lifts the cap. With launch armed on the handbrake, the same rpm and throttle curves apply independently of the free-rev cap and the BOOST rotary.

- **Anti-lag.** Low, Medium and High now give three distinct responses when you get back on the throttle. They aim for the same shaft speed but allow different amounts of turbine assist. Here’s how long the Finland setups took to regain **1.0 bar gauge** after lifting at 6,600 rpm in fourth, braking lightly for 1.83 s, then going back to full throttle. Times are rounded from the 60 Hz BeamNG bench trace.

  | Finland setup | Off | Low | Medium | High |
  |---|---:|---:|---:|---:|
  | WRC17 | 0.82 s | 0.63 s | 0.48 s | 0.27 s |
  | Rally2 | 0.93 s | 0.63 s | 0.48 s | 0.27 s |

  - Instant and sustained exhaust afterfire now follow actual ALS demand. All rally ECUs use the same base coefficients, 4.2 instant and 3 sustained. At full assist they reach 84 and 60 respectively. Road suppresses afterfire, including the upshift pop.
  - The RX1’s TR45A builds boost a little more gradually in both maps. In the same fourth-gear test, Wet took **0.60 s** to reach 2.70 bar and Race took **0.53 s** to reach 3.15 bar, each 90% of its own target. At a steady 5,500 rpm, reducing Wet from 3.50 to 3.00 bar brought full-throttle combustion torque down from about 771 to 697 Nm.

- **Launch control.** Each preset sets launch rpm in 100 rpm steps and a cap of 50–100% of peak engine torque in five-percentage-point steps. The selected engine MAP supplies the ALS level.

  1. **Select a preset and press Start.** Cycle LC1–LC3 with `O` and press `/` to start in a competition MAP at 1.8 km/h or less. **LAUNCH STANDBY** means the system is waiting for the handbrake. Revving here uses normal engine limits and gives no launch ALS.
  2. **Apply the handbrake and build revs.** At the default setting, **LAUNCH ARMED** appears at 40% handbrake input. Applying the handbrake before pressing Start takes you straight here. The launch limiter and torque cap engage. The left panel turns red at 3,000 rpm. At the selected launch rpm the title changes to **RELEASE OK**. It stays ready for up to 0.25 seconds after revs drop below the limiter, so you can briefly lift as you release the lever.
  3. **Release on RELEASE OK.** The handbrake signal switches off three percentage points below the pull threshold (37% or less at the default setting). Launch control and the AWD rear driveshaft disconnect share this signal, so small lever movements around 40% leave both stable. The two-step limiter and launch ALS switch off, and the driving page returns without a separate “LC launched” notification. Above 1.8 km/h, pulling the handbrake again during the getaway cannot re-arm LC. The launch torque cap holds even if you lift or change competition MAP. At 10 km/h the ECU restores the current MAP’s torque limit.
  4. **Cancelling or retrying.** Releasing the handbrake early while stopped returns LC to standby. Rolling above 1.8 km/h before a ready release cancels preparation. Stop and press Start to try again. After a ready release, holding the car at or below 1.8 km/h for one second cancels LC. You can also cancel at any time by pressing Start again or selecting Road.

- **Fixed automatic shifting and reverse in Arcade mode.**
  - Road has a lower limiter. The automatic gearbox now scales the high-load upshift and downshift points to that limit, so it can reach the next gear at full throttle. To prevent hunting during the 150 ms Road upshift cut, the downshift threshold in the new gear is capped at 95% of the rpm expected after that shift. Switching back to a competition MAP restores the fitted gearset’s shift schedule and its normal powered-upshift cut (52 ms for the six-speed, 58 ms for the five-speed).
  - To reverse, release the accelerator and hold the brake as you come to a stop. Arcade selects reverse and uses the brake pedal to drive backwards. The Astral throttle curve now reads the throttle request after BeamNG swaps the pedals, so it also works in reverse. Press the accelerator to slow the car while reversing, then keep it pressed near a stop to select first and pull away.

- **Retuned the WRC17 active centre differential.**
  - I tried base preloads of 10, 20, 30 and 40 Nm and brake multipliers from 20× to 40×, using the fixed-coupling Rally2 as a reference. The WRC17 needed stability under hard braking but was prone to locking a rear wheel as I eased through 40–60% brake input on entry. On tarmac, 30 Nm also made it easier to spin out of a hairpin on power than 40 Nm.
  - Changing the pedal curves made the biggest difference. Halfway through the configured travel, the old brake curve (`x^0.67`) gave 63% of the available increase in lock. With `1 − (1 − x)²` it gives 75%. On throttle, changing `x^1.59` to `x²` took the midpoint from 33% to 25%. That gave me more control on exit and enough braking support to settle on 20 Nm of base preload before final-drive scaling.

- **The WRC17 now has separate five-position throttle (THR) and brake (BRAKE) centre diff controls.**
  - Both start at 3, which reproduces the calibration above. A higher THR setting adds more lock as you feed in throttle on exit. A higher BRAKE setting retains more lock as you ease off the brake on entry. All five curves meet at the ends of their effective travel.
  - The dash shows both settings under `CENTER DIFF` and highlights the one you changed in cyan. The driving page returns after 1.6 seconds. The launch page takes priority.
  - On the default keyboard, `Ctrl+Left` and `Ctrl+Right` change the throttle map. `Ctrl+Down` and `Ctrl+Up` change the brake map.
  - The [centre diff workbook](../../center_diff_rotary.xlsx) shows how each selector position changes lock through the pedal travel.

- **Rally2, the WRC Kit, WRC16 and both Rally1 prototypes now use BeamNG’s locked differential model for their fixed 4WD transfer case.** Both axles take drive torque equally when the driveline first loads with no twist. As axle loads change, the lock transfers torque between them. The locking torque limit rises from 4,000 to 12,000 Nm. The handbrake opens the rear PEAL clutch while the transfer case stays locked.

- **Added the PEAL rear driveshaft disconnect on AWD cars.** The handbrake opens the clutch at the rear differential input. The centre transmission can keep turning the propshaft while the rear wheels lock. WRC17 retains its active centre maps and RX1 its mechanical centre LSD and engine-clutch assist.
  - The clutch opens more quickly than it closes. Its fully engaged capacity is about 4,588 Nm at the propshaft, calculated from the Rally2 coupling’s 12,000 Nm calibration and the 13/34 output ratio.

- Lengthened the Rally1 five-speed TypeA gearset and the WRC17 six-speed TypeB gearset.

- The race flywheel’s added inertia went from **0.0200 to 0.0265 kg·m²**, and the shared 1.6-litre’s base engine braking torque went from 35 to 40 N·m.

- Recalculated the rally shift lights from the new full-load exports, fitted gear ratios and heavier flywheel.

- **Reworked the H4DPA and H4DPF engine and exhaust sounds.**
  - Standing in front of the car, I could hear the intake hiss clearly. Walking round to the back made the same engine sound muffled, and it lost a lot of volume from the driver’s seat. Swapping in BeamNG’s generic I4 samples gave me the same result. Both used the old `Engine>default` sound event.
  - The old event swept a low-pass filter across the whole engine sound as the listener moved around the car. BeamNG introduced separate events for mod engines and exhausts in 0.30. I kept the Astral recordings, switched the engines to `mod_engine` and the tailpipes to `mod_exhaust`, then balanced the engine gain and EQ by ear. Now the engine keeps its top end when you walk from the nose to the back of the car. [BeamNG 0.30 audio changes](https://www.beamng.com/game/news/patch/beamng-drive-v0-30/#audio)
  - I baked the common EQ into the engine and exhaust samples before export and left the smaller corrections in the game. With both layers playing, the high-rpm phasing is less pronounced. I can still hear a little of that flanger-like sweep.
  - One detail surprised me. With `mod_engine`, turning `intakeMuffling` all the way up mostly changes how far the engine carries. In an isolated FMOD test with a 4 kHz tone at a fixed angle, going from 0 to 1 took off only 0.2 dB at 2 m but about 9.5 dB at 40 m. I kept it at 0.5 and tuned the engine EQ and cabin filtering from the driver’s seat.
  - Cut the RX3 exhaust EQ by 3 dB at 250 Hz and 1.5 dB at 10 kHz.

- Fixed the double click on sequential shifts in the cockpit. The paddles and stick now share one sample that plays once as the gear changes, on both upshifts and downshifts.

- All three turbos now use a shaft whine volume setting of 0.025.

- Reduced the straight-cut gear whine on both sequential gearboxes.

- Revised the RX3’s second throttle map and its curve in the throttle workbook.

## Suspension

- **Reduced fore-and-aft wheel movement on landing.**
  - It showed up most clearly on the RX1 jumping from gravel onto tarmac. On two full-throttle runs the right-front wheel centre moved 21–24 mm forward relative to the floor within 32 ms of touchdown. Repeating the landing with nearly matched wheel and road speeds produced a much smaller swing. The rear upright also twisted appreciably under the first hit.
  - I doubled the damping in the longitudinal lower ball joint beams, revised the rear lower arm, moved both rear struts 30 mm outwards and added an internal torsion bar to each upright. In the same 118 km/h tarmac landing, the right-rear wheel centre’s fore-and-aft swing over the first 150 ms fell from 48.5 to 34.2 mm on the RX1 and from 42.5 to 33.9 mm on WRC17 Gravel Finland.
  - I recalibrated the camber spacers for the new hardpoints. At their saved settings, all 22 presets came within 0.02° per wheel of their pre-rework camber in a straight 15 km/h coast. The full write-up covers the jump recordings, the parts I tried and how the suspension responded in bump. [Suspension development notes](./suspension-landings.md#english)

- TypeA valving is now the **Linear Piston** and TypeB the **Digressive Piston**. I tried interchangeable shim stacks, but a stiff stack on the digressive piston gave much the same curve as the linear setup. Each piston now comes with its own stack.

- On the **Linear Piston**, tightening high-speed compression (HSC) brings the second knee in earlier and steepens the curve beyond it. On the **Digressive Piston**, HSC moves the first knee over twice its previous range and keeps the original curve at the middle click.
  - At the soft, middle and hard clicks, the Linear Piston’s second knee now sits at 0.54 / 0.41 / 0.28 m/s on tarmac, 0.78 / 0.62 / 0.46 m/s on gravel and 0.57 / 0.42 / 0.27 m/s on RX.
  - On gravel, each Linear Piston has 200 N·s/m less low-speed compression damping at the same click, front and rear.
  - The Digressive Piston’s first knee now spans 0.10–0.50 m/s on tarmac, 0.15–0.55 on gravel and 0.12–0.52 on RX. The middle settings are 0.30, 0.35 and 0.32 m/s respectively.

- **What changed on a landing?** At the default tarmac clicks, the Linear Piston’s second knee moved from 0.30 to 0.41 m/s. Beyond the knee the added damping rose from 2,000 to 3,000 N·s/m. Compared with 26.11.11, each damper produces **130 N less** compression force at 0.5 m/s, **370 N more** at 1.0 m/s and **1,370 N more** at 2.0 m/s. The curves cross at 0.63 m/s. On gravel, the earlier knee at the harder HSC settings helped smooth out landings in testing.

- Widened the rebound adjuster’s effect on the LRS damping multiplier from ±0.05 to ±0.15 around the midpoint. The final hydraulic rebound-stop settings are 4,000 N·s/m on WRC17 tarmac and 3,000 N·s/m on WRC17 gravel, Rally1 gravel and RX1, front and rear.

- **Revised the camber and toe offsets in the Rally2, WRC17 and Rally1 suspension geometry.**
  - After the camber check I made a final toe and bump-steer adjustment, including the RX. The affected outer tie-rod ends moved vertically by 0.5–2.2 mm, with separate corrections to the static toe offsets.

- **Softened the spring collar guides on all four corners** of Rally2, WRC17, Rally1 and RX. The front `fhe1` and rear `rhe1` slide nodes went from 1,001,000 to **651,000 N/m**, about 35% softer. Each collar also gained a longitudinal damping beam set to 12.5 N·s/m.

- **Mechanical compression stops.** On Rally2 tarmac, the front stop got stiffer and the rear softer. Compression damping fell from 5,950 to 2,950 N·s/m at both ends. The table shows the mechanical stop on each damper. The hydraulic stage on WRC17, Rally1 and RX1 has its own settings.

  | Suspension | Front spring rate (N/m) | Rear spring rate (N/m) | Compression damping, front and rear (N·s/m) |
  |---|---:|---:|---:|
  | Rally2 tarmac | 675,000 → 875,000 | 565,000 → 525,000 | 2,950 |
  | WRC17 and Rally1 tarmac | 651,000 → 751,000 | 551,000 | 2,227 |
  | RX1 | 654,100 → 754,100 | 551,000 → 531,000 | 2,227 |

- **Revised brake cooling and disc response.**
  - The two WRC17 front duct coefficients went from 1.48 and 1.40 to 1.25 and 1.15. The rear intake went from 1.36 to 1.20 on WRC17 and from 1.28 to 1.10 on Rally2.
  - Reduced front brake cooling through the Rally1 grille from 1.48 to 1.25, the standard Rally2 grille from 1.32 to 1.15 and the Rally2 VO1 grille from 1.05 to 1.00. The RX grille now uses a single 1.15 coefficient in place of the duplicate entries (previously 1.25 in effect).
  - At the default disc thickness, the mass used in the brake temperature calculation for the 300, 320, 355 and 370 mm discs fell from 8.2 / 8.6 / 9.6 / 9.9 kg per disc to 7.8 / 8.2 / 8.8 / 9.2 kg. The discs heat up faster for the same heat input.
  - Reduced `brakeSpring` on the 320 mm discs from 100 to 80, and on the 355 and 370 mm discs from 80 to 50, front and rear.

- **Retuned the tyre carcasses and grip.**
  - On both axles, the reinforcement beams (`wheelReinfBeamSpring`) got softer on the gravel tyres, from 24,500 to 22,800 N/m on GX and from 23,800 to 22,500 on G. The BRL ice tyre went the other way, from 22,100 to 23,100 N/m, as did the FX tarmac tyre, from 43,600 to 44,600.
  - On the **GX and G gravel tyres**, the tread coefficient went from 0.88 to 0.90. I also adjusted the transition into sliding and the way grip changes under load.
  - On the **FX and F tarmac tyres**, I reduced the load-sensitivity slope more at the front than at the rear and revised the transition into sliding. The **ALP** got a smaller load-sensitivity change on the front axle.

## Misc

- Added all 499 in-game text entries in Traditional Chinese, Japanese, German, Spanish, Korean, French, Russian, Portuguese and Polish. Spanish has separate Spain and Latin America versions, and Portuguese has Brazilian and European versions. This covers part names, tuning help, vehicle descriptions, key bindings and dashboard messages. The English and Simplified Chinese dictionaries and the shared name templates now use BeamNG’s current translation filenames.

- Updated the [gearing and shift-light workbook](../../gearing_shiftlights.xlsx) with the six rally engine exports and the per-gear shift points. The figures on the power curves are in hp. The WRC16 sheet now uses the ratios fitted to the car. Removed eight separate engine curve JSON exports, covering the six rally cars plus RX1 and RX3.

- Updated the piston selector in all three damper workbooks and matched the Linear Piston curves to the in-game settings. The RAx0 workbook now plots shaft speeds up to 1.0 m/s.

- Updated the [aerodynamics workbook](../../aerodynamics.xlsx) with the component measurements and rear-wing crosswind tests. The Rally2 sheet now lets you select the standard car, the WRC16 wing swap or the WRC Kit. For the Kit, the parts gave an estimate of 1478 N of drag and 2050 N of downforce, within 3 N and 1 N of the complete car.

- Added a 500 Hz CSV recorder for the front dampers. In the **vehicle Lua** console, run `extensions.load('astralDamperCsv')`, then `extensions.astralDamperCsv.start()` to record left and right shaft speed and length. Run `extensions.astralDamperCsv.stop()` to finish the file.

- Added a separate 500 Hz landing recorder for all four wheels. In vehicle Lua, load `astralLandingCsv` and call `extensions.astralLandingCsv.start()` before the jump and `extensions.astralLandingCsv.stop()` afterwards. The CSV separates tyre and rim deflection from movement at the hub, ball joint and arm mounts, alongside wheel speed, contact and damper travel.

- Added a 100 Hz centre differential CSV recorder. It logs vehicle speed, pedal inputs and both shaft speeds, and accounts for the gearing when comparing front and rear speeds. Rear shaft speed is measured upstream of the disconnect clutch. On the WRC17 the recorder also logs both selector positions, effective curve exponents and pedal positions, steering reduction, target phase, blended lock request and applied centre preload.

- Standardized JBeam and Lua comment formatting and aligned the front and rear damper notes on total piston travel and effective damping travel.

- For anyone packaging the mod from source, `Astral_release.cmd` builds the ZIP from `art`, `locales`, `lua`, `ui` and `vehicles` and checks the archive before replacing the previous build.

- **Vehicle presets (`.pc`).**
  - Removed the WRC16 Gravel preset. The tarmac car now appears as **Rally2 WRC Tribute** under **Prototype / Testing** and loads without a livery.
  - Removed the separate 5 kg rear ballast from the 2022 Rally1 gravel preset.
  - All 22 presets save three launch speeds and torque caps. The rally presets use 75% / 90% / 100% torque. On RX1 and RX3, LC1 stays at 50%, LC2 rises from 60% to 75%, and LC3 goes from 80% to full torque. The WRC Tribute launches at 6,500 / 7,000 / 7,500 rpm with LC1 / LC2 / LC3.
  - Revised springs, dampers and alignment across the presets. Both Finland cars have stiffer springs. The front/rear rates are 28.5/26 N/mm on Rally2 and 27.5/25 N/mm on WRC17. Both Finland setups also move the front and rear anti-roll bar mounts down one position.
  - Rally2 and WRC17 use a 50° front drive ramp on gravel. Axle differential preloads vary by preset.
  - The WRC17’s brake preload multiplier is 30× across the gravel presets and 25× on tarmac. Tarmac Balanced, Tarmac Circuit and Gravel Finland send 63% of the torque to the rear. Croatia, Monte Carlo and the other gravel presets send 57%.
  - WRC17 Gravel Balanced and Arctic move the front anti-roll bar from H to M. Both tarmac Circuit presets drop from 29 to 27 psi front and rear. Rally2 Croatia changes its front/rear ballast from 20/20 to 10/25 kg.
  - RX3 moves its balance bar from 62% to 65% front with the same master cylinders, pads and Max Pedal Force setting of 90. The calculated front share of service brake torque rises from about 67.0% to 69.8%.
  - RX1 now pairs its 17.8 mm front master cylinder with a 19.7 mm rear cylinder (previously 21.5 mm). Moving the balance bar from 58% to 64% raises the calculated front share of brake torque from 66.8% to 68.5%. With Max Pedal Force still at 90, total brake torque at full pedal increases by 7.6%.
  - RX1’s mechanical centre diff base preload goes from 20 to 40 Nm before final-drive scaling. Rear diff preload goes from 40 to 45 Nm. The saved handbrake lever ratios now match the rod mounting points, 0.76 on the rally cars and 0.62 on RX (previously 0.74 and 0.60).
  - Cleaned out obsolete ALS and startup MAP overrides and retook the vehicle and preset thumbnails at higher graphics settings.

## RESERVED FOR THE NEXT UPDATE

- I’d like to give the Rally1 hybrid a go next.

[Compare 26.11.11 with main on GitHub](https://github.com/ProgUn1corn/qlourie_astral_r/compare/26.11.11...main)
