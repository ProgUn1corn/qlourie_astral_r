# Qlourie Astral R — Next update (draft)

**English** | [简体中文](./draft.zh-CN.md)

**We compared test results, data from real rally cars and driving impressions for this release.** We used `console.x64.exe` to run repeated bench tests with the native physics engine in BeamNG.drive. We measured acceleration times, suspension travel, downforce and drag. We used data from real cars to adjust acceleration in the simulation. We then drove 21 configurations to check how each car accelerated out of corners, recovered from slides and landed after jumps.

**You can leave the service area on electric power in the 2022 Rally1.** On a stage, the car can use energy from braking to give you motor boost.

We rewrote the code for turbocharging and anti-lag. We also fixed a sudden rise in spring force when the suspension reached the bump stops.

## Chassis and bodywork

- The headlights keep their original outline. The bumper has a smoother mesh around the lights and air intakes. The black frames sit in the openings.
- The rear lights on the tailgate now follow the panel joint. The clearance between the body and the outer lights is smaller.
- The WRC17 front bumper has smoother dive planes. The decals now follow the curves. The lettering on the upper dive plane sits in the center and stretches less around the bend.

**Headlights and rally lamp pod**

| Light setting | What you see |
| --- | --- |
| Off | The headlight lenses look dark. You can see both rows of LEDs through the pod cover. |
| Low beam | The headlights come on. The pod stays off. |
| High beam | The headlights become brighter. The full cover and the corner lights come on. |

The two rows in the pod have larger LEDs. The distance between their centers and the shape of the housing stay the same. The top row and corner lights continue to illuminate the road. Only the lower pair casts dynamic shadows. The 256-pixel shadow maps decrease the graphics load at night.

**Automatic high beam flashes.** This function is available with the Rally2 Safari Kit or the WRC17 Grille VO1. With the ignition on, select Stage (MAP 2–5). The two high beams flash together at 5 Hz. The white lenses are brighter during each flash. Select Road to stop the flashes. Turn the high beams on manually for a steady light. The lamp pod, turn signals and hazard lights operate as before.

**To open the hood with the pod installed**, click the front of the pod to release the lower clips. Then click one of the two hood pins. The pod moves up with the hood. If there is no pod, click one of the two hood pins to open the hood.

- The inside of the Rally1 rear bumper has a simpler mesh. It keeps the curves where the surfaces divide. The bottom of the bumper now changes shape with the rear guard.

- The Rally1 rear wing sits 50 mm farther back and 25 mm lower. Each end extends 25 mm farther out. The mount has a smoother joint with the lower surface. Both wing surfaces have new downforce settings.

- The lowest contact points on the side skirts sit 6 mm higher on the WRC17. They sit 8 mm higher on the Rally1, Rally2, RX1 and RX3. The lower edge of the standard Rally2 front bumper and the lip also sit 15 mm higher. The WRC Kit keeps its original clearance.

- TerraStride branding now appears on the tire sidewalls and body decals. The sidewall panels are shorter to fit the lettering. The lower dive planes carry larger white logos, and the red rear-bumper decals follow the bumper surface more closely. The [editable wordmark](../../../ui/astral_artwork/source/terrastride.svg) is included.

## Aerodynamics

**The gravel WRC17 now has less rear downforce in a fast slide than in a straight line.** The rear wing and the gravel diffuser have new settings. We measured rear axle downforce at 180 km/h on the test bench. We compared a straight run with 15° of sideslip. The table gives the difference. A positive value means that rear downforce increased in the slide.

| Change in WRC17 rear downforce | Before | After |
| --- | ---: | ---: |
| Gravel | +210 N | −81 N |
| Tarmac | +47 N | +9 N |

**Air resists sideways movement. It can also turn the nose back to the direction of travel.** We measure that turning effect as the aerodynamic restoring moment. The two WRC17 setups have almost the same restoring moment as before.

On the Rally1, Rally2 and RX1, air loads have changed across the front of the car. In the same test, resistance to sideways movement increased and the restoring moment decreased. The table shows two gravel setups.

| Restoring moment at 15° of sideslip | Before | After |
| --- | ---: | ---: |
| Rally1 HY gravel | 875 N m | 763 N m |
| Rally2 gravel | 416 N m | 360 N m |

- The Rally1 model calculates air loads independently for the front bumper and its joint with the fender. If the fender comes off, the attached part of the bumper continues to supply downforce.
- Gravel setups have new drag settings for the front lip and underbody. The mud flaps cause less drag. When you change the suspension, the lip and diffuser mounts adjust for differences in steering knuckle geometry. Downforce also changes with ride height.

The **Yaw** sheet in the [aerodynamics workbook](../../datasheet/aerodynamics.xlsx) includes straight runs and sideslip tests. It also includes crosswind tests with the car stopped. The table above uses an axis perpendicular to the road. The workbook also gives the Aero Debug readings about the vertical axis of the car. That axis tilts as the car rolls.

## Cockpit and mirrors

- The new Rally2 and WRC17 side mirrors keep their rounded tips. The edges of the glass fit inside the frames. With **Detailed Mirrors** off, the two mirrors use new reflection materials and texture coordinates.
- With **Detailed Mirrors** on, each side mirror now uses the center of its glass to aim the view. A black area no longer covers half the mirror from the driver’s seat. The interior mirror on the RX1 and RX3 now shows a level view of the road behind.

- Changing the steering wheel spacer now moves the wheel and hub together along the steering column. They stay aligned when you adjust the column angle.
- The steering wheel reference points are farther apart. The instruments and shift lights have new support locations. The wheel and instruments move less relative to the cockpit in replays. **Reflections in the side mirrors can still shake in replays**, especially when you look at distant cars.

- The RX1 and RX3 have a center safety net to the right of the driver. The middle of the net can move slightly with the car.
- Both cars use the new **TypeB** onboard camera by default. From behind the right shoulder of the driver, you can see the wheel, instruments and road. You can still select **TypeA** for the two original views.

- **Road (MAP 1) turns off the upshift lights and keeps the flashing stall warning.** Rally cars use the shift lights in Stage. RX cars use them in Wet and Race. The lights come on in sequence, first blue, then yellow, then red. Red comes on about **250 rpm** before the recommended upshift. The full row stays on at the shift point.

- The cockpit and replay displays have day and night settings. Push **Shift + Backslash** to change the two displays together. The day setting has a warm white background. Both screens have a rougher surface for softer reflections.

- **The Road dashboard now has a ten-segment rev bar** below the speed, gear and rpm readouts. Each segment covers 10% of the current rev limit. The first six are blue, the next two yellow and the last two red. The Rally1 HY shows the **E-KIT** setting and battery state of charge (**SOC**) next to the speed readout.

| Rally2, day | Rally1 HY, night |
| --- | --- |
| ![Road by day at 6,500 rpm](./9.png) | ![Road at night at 7,500 rpm](./10.png) |

## Rewritten turbo and anti-lag system

**When you lift off the accelerator, pressure on the co-driver display can fall quickly. Turbo speed can stay high.**

A valve in the intake pipe controls the air that goes into the engine. This valve is the **throttle**. Behind it, the **intake manifold** sends air to each cylinder. When you lift off, the throttle closes part of the way. The cylinders continue to pull air from the manifold. If manifold pressure falls below local air pressure, the boost gauge shows a negative value.

When you push the accelerator again, compressed air from the intercooler and pipes flows into the manifold first. Then the exhaust gas drives the turbo faster to supply more air. After a short lift, the pipes usually contain more air than after a long lift. This changes how quickly engine power increases at the same pedal position.

The **wastegate** lets some exhaust gas flow around the turbine. When you lift off, the **anti-lag system (ALS)** can add air and heat to the exhaust. This helps the turbo keep its speed.

All turbocharged cars share the same Lua code. JBeam supplies the hardware data and the settings for the engine control unit (ECU). The naturally aspirated RX3 keeps its original intake system.

### Turbo, throttle and boost gauge

- **The co-driver display and replays show absolute manifold pressure (`P_ABS_bar`).** Absolute pressure starts at zero in a vacuum. The boost gauge and the gauge pressure channels in the CSV use local air pressure as zero. Add local air pressure to the value on the boost gauge. For example, 0.98 bar plus 1.50 bar of boost gives 2.48 bar absolute. Absolute pressure can fall below local air pressure when you lift off. Earlier replays without absolute pressure data show `--`.
- [`turboFlow.lua`](../../../vehicles/qlourie_astral_r/lua/powertrain/turboFlow.lua) calculates how the turbo speed changes. Exhaust gas drives the turbine. The shaft turns the compressor. Air compression, bearing friction and drag on the blades all take energy from the shaft.
- The compressor map gives efficiency and pressure ratio for each shaft speed and airflow. This ratio is the absolute outlet pressure divided by the absolute inlet pressure. A narrow opening in the intake limits airflow. This restrictor and the pipes control how much air goes to the throttle.
- **The model calculates pressure on each side of the throttle independently.** The throttle plate moves at the rates set for the engine. Its open area and the pressure difference control how much air goes into the manifold. The controller sends commands at intervals of 10 ms. The model updates airflow, pressure and shaft speed at intervals of approximately 0.5 ms.
- **Rally cars use an absolute manifold pressure limit of 2.50 bar.** The ECU calculates the necessary boost from local air pressure. It keeps a margin of 12 mbar for throttle and wastegate control. At altitude, boost can be more than 1.50 bar. The restrictor, compressor and shaft speed limit the available pressure. The RX1 has different gauge pressure targets for Wet and Race.
- **In Road, the base boost target at full load increases from zero to +0.50 bar on all turbocharged cars.** Engine speed, throttle demand and BOOST LEVEL change the actual request. With the car stationary in neutral, the target still has a limit of approximately +0.10 bar.
- When the wheels touch the ground again, engine speed can drop suddenly. The throttle adjusts to the airflow into the cylinders to keep manifold pressure closer to the target. Only the pressure target before the throttle includes the pressure drop across it.
- Rally cars calculate extra torque from the ratio of manifold gauge pressure to local air pressure. The engine then applies the air density correction only once.
- Manifold boost changes engine torque. Shaft speed changes the pitch of the turbo whine. Pressure before the throttle changes the volume of the intake hiss and flutter. The new model no longer uses a table to find pressure from shaft speed. It also omits the pressure rate parameter.
- Air that flows back through the compressor can cause flutter. After an RX1 upshift, the model checks for full flow through the restrictor. If manifold pressure then increases and the turbo stops slowing down, the flutter stops.

### Wastegate and anti-lag

[`eWasteGate2.lua`](../../../vehicles/qlourie_astral_r/lua/controller/eWasteGate2.lua) replaces `eWasteGate.lua`. As the throttle opens, the wastegate controller gives more weight to manifold pressure. As it closes, the controller gives more weight to pressure before the throttle. The BOOST control can still decrease the target by 0, 20, 40 or 80 mbar.

At altitude, a steady throttle can put the compressor under high pressure at low airflow. The air can then flow back and forth. This is compressor surge. Rally2 and the WRC Kit also have a limit to decrease surge at low airflow. The controller divides target absolute manifold pressure by local air pressure and limits this ratio.

[`dynamicAntiLag2.lua`](../../../vehicles/qlourie_astral_r/lua/controller/dynamicAntiLag2.lua) replaces `dynamicAntiLag.lua`. **When you lift off, ALS can add heat to the exhaust while the turbo is still above its target speed.** Each setting has a base heat input, a target shaft speed and a heating limit. As speed falls farther below the target, the controller adds more heat. Airflow and exhaust temperature limit the actual heat input. Heating uses extra fuel. If the engine gets too hot, ALS stops temporarily.

The WRC16, WRC17 and RX1 divide the extra air between two paths when shaft speed changes. Some air goes through the cylinders. A separate valve sends the rest directly to the exhaust. All the extra air goes through the cylinders on the Rally1, Rally2 and WRC Kit. When you lift off in the WRC17, more compressed air can stay before the throttle. Manifold pressure can fall farther.

**At low engine speed, boost increases faster in the WRC17 after a lift.** The bench test used the same throttle curve and the strongest ALS setting on each car. The driver input went to zero for 0.8 seconds and then back to full throttle. The table shows the time from that request to +0.8 bar of manifold gauge pressure.

| Car | 3,000 rpm | 4,500 rpm |
| --- | ---: | ---: |
| WRC17 | 110 ms | 50–60 ms |
| Rally1 ICE, Rally2, WRC Kit | 190 ms | 50–60 ms |
| Rally1 HY | 220 ms | 50–60 ms |

On the Rally2 and WRC Kit, boost could increase slowly when you pushed the accelerator gradually. In some tests, weak ALS was slower than ALS off. To correct this, the two cars have a new turbine flow calibration and more base heat with weak ALS. The WRC16 uses the same turbo model and keeps its previous flow setting.

### Exhaust pops on lift-off

- **You can still hear exhaust pops with ALS off.** In stage or race modes, fuel left in the exhaust can cause pops when you lift off. Their volume changes with manifold pressure. With ALS on, the heat that ALS adds to the exhaust also changes the sequence of pops. Their frequency can change with engine speed and load at the same ALS setting.
- The shared exhaust part sets a **100 ms** interval before a series of pops can start. Turbocharged cars also need less fuel in the exhaust to start the sequence. The series can start sooner after the first pop. The time changes with the rate at which fuel collects in the exhaust. Gear changes, the rev limiter and launch control keep their own ignition cut logic.

### Launch control, upshifts and the rev limiter

#### How to use launch control in a turbocharged car

**Launch control (LC) sets the temporary rev limit from throttle demand.** The throttle curve gives throttle demand for each pedal position. As demand increases, the ECU skips fewer ignition events and increases the target speed. At 100% demand, the target is the selected preset speed.

This example uses the second WRC17 preset (LC2) with a Stage idle speed of 2,400 rpm.

| Demand from the throttle curve | 0% | 50% | 100% |
| --- | ---: | ---: | ---: |
| LC2 target speed | 2,400 rpm | 4,800 rpm | 7,200 rpm |

Stop the car. On a rally car, select Stage. On the RX1, select Wet or Race.

1. Pull the handbrake.
2. Push the clutch pedal.
3. Select first gear.
4. Turn on LC. The display shows **LAUNCH ARMED**.
5. Push the accelerator. At 100% demand, the display shows **RELEASE OK** when the engine is at the preset speed. Boost can still increase.
6. Release the handbrake. The temporary rev limit and launch heating stop immediately. The display still shows **RELEASE OK**.
7. Release the clutch to start. LC records a start if speed goes above 1.8 km/h within one second. The launch torque limit stays in effect until 10 km/h.

**When does each one-second period start?**

| Driver action | How LC responds |
| --- | --- |
| Hold the handbrake at full throttle. | The first period starts when engine speed falls below the limit. It can stay below the limit for up to one second. If you lift off, the display immediately goes back to **LAUNCH ARMED**. |
| Release the handbrake when the display shows **RELEASE OK**. | A new period starts when you release the handbrake. LC stops if speed stays at or below 1.8 km/h for the full second. If you stop and pull the handbrake again within that second, LC goes back to **LAUNCH ARMED**. |

LC and the rear axle disconnect use the same handbrake setting in the tuning menu. The default is 40%. At or above this value, the two systems read the handbrake as on. Below this value, they read it as off.

Launch control has its own wastegate and exhaust heating settings. Boost can increase at **RELEASE OK** with stage ALS off. The launch torque percentage sets an upper limit. Below this limit, the engine can supply all the torque available.

All 22 vehicle setups get three launch speeds from the ECU. If you saved your own launch speeds, the ECU uses them.

#### RX3 throttle and launch settings

- **The naturally aspirated RX3** uses one throttle curve in Road, Wet and Race. The previous torque limits were too low because of mechanical losses. The new limits apply to net crankshaft torque. Road and Wet now give up to **50% and 80%** of peak torque by default. Race gives full torque. Below the limit, the engine responds to the pedal as usual.
- In Wet and Race, the default speeds for LC1, LC2 and LC3 are **6,000 / 6,500 / 6,900 rpm**. You control engine speed with the pedal. LC starts to cut ignition only at the selected speed. There are no random cuts before that speed. When you release the handbrake, the launch rev limit stops immediately. The Wet torque limit stays in effect. LC is still off in Road.
- The RX3 no longer has a separate launch torque limit. The dash and the selection message show only the LC preset and engine speed.

#### Rev limits and gear changes on the move

- Turbocharged rally cars use [`engineMap.lua`](../../../vehicles/qlourie_astral_r/lua/controller/engineMap.lua) in Stage. The RX1 uses it in Wet and Race. When BeamNG detects the rev limit, the controller keeps throttle demand and briefly cuts ignition.
- Ignition starts again when engine speed falls **100 rpm** below the limit on 1.6 L engines. On the 2.0 L RX1, the difference is **250 rpm**. After **0.10 seconds**, ignition starts again even if engine speed is above that threshold. A shift in progress keeps its full ignition cut time. Road and normal driving in the RX3 still use the standard BeamNG limiter.
- **The WRC17 Stage limiter starts at 8,350 rpm.** As speed approaches 8,500 rpm, the ECU skips ignition more often. This decreases repeated large drops in engine speed at full throttle. The extra control stops during launch and shift cuts.
- During a launch or at the rev limit, a skipped ignition event stops power only for that calculation step. The previous torque limit then applies again. BeamNG previously treated these events as shift cuts. The interval after a shift no longer prevents exhaust pops from these events. Load changes and fuel in the exhaust still control the sound.
- During an ignition cut, the engine still pumps air but combustion supplies less heat to the exhaust. Cut time, pressure in the pipes and turbo speed determine how much boost falls.
- Turbocharged cars now use **throttle curve 2** by default in Road. In Road, upshifts under power now request a **200 ms** cut instead of 150 ms.
  - The clutch engages gradually during the first **100 ms** of the cut. The driver can still push the clutch pedal to disengage it further. The shift controller keeps the throttle request. Clutch control for downshifts and competition modes stays the same.

### Turbo telemetry

Version 12 of the new [`astralTurboCsv.lua`](../../../lua/vehicle/extensions/astralTurboCsv.lua) records 79 columns at approximately 100 Hz.

- Driver and vehicle data include pedal position, throttle plate travel and ground speed.
- Turbo data include pressure on each side of the throttle, shaft speed and wastegate position.
- Engine control data include ALS heat input, launch status and ignition cuts.

If the recorder and vehicle versions are different, a message tells you to reload the car with **Ctrl+R**. On turbocharged cars, [`astralStageCsv.lua`](../../../lua/vehicle/extensions/astralStageCsv.lua) adds 7 channels to show these changes at each corner. See the [recording instructions and channel guide](../../analytics/turbo_flow.md#录制与读数) in Chinese.

The time stamps in the Turbo and Stage CSV files now stay in sync on long runs. The last two columns in the Turbo CSV give the time step (`solver_dt_s`) and peak absolute manifold pressure (`manifold_peak_abs_bar`). The peak shows how high the pressure went between samples. On turbocharged cars, the Stage CSV now identifies ignition cuts during launch preparation and at the launch rev limit.

## Engine and transmission

- **All engines now use 1,200 rpm for base idle and Road idle**, including the 2.0 L RX1. On 1.6 L engines, the idle target changes by 2,000 rpm per second when you change maps. On the WRC17, a change from Road to Stage increases the target to 2,400 rpm in 0.6 seconds.
- **The Road rev limit is 1,000 rpm below the competition limit.** The Rally2 and WRC Kit have a Road limit of **6,500 rpm**. The WRC16, WRC17, Rally1, RX1 and RX3 have a Road limit of **7,500 rpm**. In Arcade mode, shift points at high load follow the Road rev limit. They go back to their previous values in competition modes.
- **All cars have new engine and exhaust sound settings.** The sound follows changes in engine speed at a rate of 40, down from 100. The rate for load changes goes from 40 to 20. The pitch changes less abruptly over curbs. You can still hear the drop in engine speed during shifts. The exhaust mix and the sample for repeated pops have changed. Exhaust heating also changes the launch sound.

### Engine output

The turbocharged cars have new torque curves at full throttle to match the new boost control. Peak torque stays at **450 Nm** on the WRC17 and **870 Nm** on the RX1. The Rally2 Safari has a snorkel kit, so it has a separate row. You can compare these cars with the naturally aspirated RX3 in the last row.

The figures come from static crankshaft curves at standard atmospheric pressure (101.325 kPa). Power is in mechanical horsepower (1 hp ≈ 745.7 W). These engine values do not include motor boost or drivetrain losses. The table gives the separate peaks for power and torque.

| Model | Peak power (hp) | Peak torque (Nm) |
| --- | ---: | ---: |
| Rally2 Balanced | 289.0 | 425.9 |
| Rally2 Safari | 287.6 | 423.9 |
| WRC Kit | 307.1 | 430.2 |
| WRC16 (WRC Tribute) | 311.0 | 410.7 |
| WRC17 | 379.8 | 450.0 |
| Rally1 2022 HY | 378.7 | 443.9 |
| Rally1 2025 ICE | 369.9 | 440.6 |
| RX1 | 599.4 | 870.0 |
| RX3 | 227.6 | 204.1 |

### Gearboxes and drivetrain

- **Type B has shorter lower gears.** The Rally2 and WRC17 have new ratios for first and second gears. The Rally1 uses first gear from Type A and new ratios for second through fourth. All three cars keep the previous top gear ratio.
- The WRC16 now has one set of six ratios, called **WRC**. The shift lights and automatic upshift points match these ratios.
- The clutches in the five-speed and six-speed sequential gearboxes have slightly less stiffness at lockup. This makes engagement smoother.
- The WRC17 has a new power curve at high rpm and new loss settings for the four-wheel drive system. The changes use data from 2021 tarmac stages.

### Rally1 hybrid system

**The 2022 Rally1 can now drive on electric power, recover energy during braking and use motor boost on a stage.** The motor drives the rear axle input through a 32:12 reduction gear. The rotor has a maximum torque of 180 Nm and a speed limit of 12,000 rpm. The 3.9 kWh battery starts at 80% charge.

On four-wheel drive cars, the rear output increases driveshaft speed by a factor of 32/12. The rear final drive decreases speed by the same factor. The 2025 ICE uses only the combustion engine as standard. You can still install 80 kg of test ballast in the hybrid unit slot.

#### Road modes

Road starts in **E-KIT 2**.

| E-KIT | Drive and energy recovery |
| --- | --- |
| 1 / ICE | Only the engine drives the car. The motor supplies no drive torque and recovers no energy. |
| 2 / HY | The engine drives the car. The motor charges the battery at up to 30 kW when you lift off. Recovery torque decreases as you push the accelerator again. |
| 3 / EV | The system stops the engine automatically. The motor drives the car forward in neutral or backward in reverse. It recovers up to 30 kW when you lift off. |

In EV, push the accelerator gradually. The motor first decreases recovery torque to zero, then starts to drive the wheels. The pedal position for zero torque changes with motor speed. The battery can supply up to 50 kW, which gives 47.5 kW at the motor shaft.

#### Energy recovery and motor boost in Stage

Select E-KIT 2 or 3 to use the hybrid system. Select 1 to turn it off. If you turn it off during a stage, wait 60 seconds before you turn it on again. The default settings are **KIT 2, REGEN 2 and BOOST 2**.

Select **E-REGEN** and **E-BOOST** before the start. E-REGEN sets the extra braking from the motor when you push the brake pedal. E-BOOST sets the motor torque limit for normal boost. Both selections lock when the car starts to move.

All three E-REGEN settings request up to **18 Nm** of recovery torque at the rotor when you lift off. At setting 1, the brake pedal adds no recovery. At settings 2 and 3, the controller converts the total brake request at all four wheels to motor torque.

Recovery power first increases quickly as you push the brake pedal. It increases more slowly near the **30 kW** battery limit. The brake percentages in the table set the strength of this response.

| Rally1 HY gravel and tarmac presets | Map 1 | Map 2 | Map 3 |
| --- | ---: | ---: | ---: |
| E-REGEN lift-off torque | 18 Nm | 18 Nm | 18 Nm |
| E-REGEN Brake | 0% | 40% | 100% |
| E-BOOST rotor torque limit | 40% / 72 Nm | 55% / 99 Nm | 70% / 126 Nm |

Both presets use 100% for E-REGEN Brake on Map 3. The hybrid unit itself defaults to 80% on that map.

#### How to get the next motor boost

The battery can charge under different conditions. Recovered energy counts toward the next boost only when all three conditions apply.

- The battery is charging.
- The estimated front brake pressure is **above 5 bar**. At exactly 5 bar, the counter does not increase.
- Throttle is **below 30%**.

The counter previously used a fixed threshold of 10% brake pedal travel. It now uses brake pressure. On the supplied Rally1 HY setups, 5 bar takes approximately **12.01%** pedal travel on gravel or **12.44%** on tarmac.

| Condition | What the system does |
| --- | --- |
| The counter reaches 3 kJ. | The previous boost allowance expires. |
| The counter reaches 30 kJ. | It gives you a new boost allowance. |
| Boost uses more than 0.5 kJ. | The energy counter goes back to zero. |
| Battery charge reaches 80%. | Stage energy recovery stops at this limit. You can also get a boost allowance at this point. |

The hybrid unit has a default allowance of **200 kJ** per normal boost. The supplied gravel setup gives **220 kJ** and the tarmac setup gives **200 kJ**.

#### Motor boost at the start of a stage

**The 2022 Rally1 keeps 1,000 kJ for the first start of a stage.** Select E-KIT 2 or 3. After LC confirms the start, the hybrid controller checks three conditions while LC is still active.

- The gearbox is in a forward gear.
- The driver pushes the accelerator.
- The foot brake is released.

When all three conditions apply, the controller gives you the start allowance. You can try again if you wait for the clutch or the car does not move for one second. At 80% battery charge, you can also have normal boost available. The start allowance takes priority.

The motor can supply up to 180 Nm during start boost. After you get the allowance, fully releasing the accelerator or pushing the brake pedal ends that boost. During normal boost, you can use both pedals together while the motor supplies drive torque. This lets you use the brakes to adjust the attitude of the car.

#### Hybrid displays and sound

The **Astral Hybrid HUD** shows power at the battery. When the battery supplies **100 kW**, the motor shaft supplies 95 kW. When the battery receives **30 kW**, the shaft absorbs approximately 31.6 kW. The system also uses battery energy to calculate recovery and boost allowances.

The pitch of the motor whine changes with rotor speed. Its volume changes with load. In Road EV, a separate warning sound at low speed fades out between 30 and 60 km/h.

**Road and Stage use the same layout.** The top shows **ICE / HY / EV** and the KIT setting. **BOOST** and **REGEN** show the selected settings and battery power in kW. The light purple **SOC** bar at the bottom shows battery charge.

In Stage, the backgrounds of the two columns replace the horizontal progress bars.

- The blue area in **REGEN** moves up as the energy counter increases. At 30 kJ, the column stays full even when charging power falls to zero. It clears when boost sets the counter back to zero.
- The orange area in **BOOST** shows the energy left. It moves down as the motor uses energy. Text changes color where the background passes over it.

The lower halves of the buttons show **BST, REG and KIT** in black on white. The upper halves use orange for 1, blue for 2 and gray for 3. Use the default Neo X buttons to select the next KIT or change BOOST and REGEN up or down. You can change all three assignments.

The Stage dash shows E-BOOST and E-REGEN on the two sides of the gear display. E-KIT is below the engine speed. The bars at the edges show recovery progress or the energy left for boost. The replay display also shows hybrid status.

The example uses a custom **180 kJ** allowance with KIT 3, REGEN 3 and BOOST 2. Each row shows the same state on both displays. Read the energy values on the left and the bars on the right.

| Hybrid HUD | Driver display |
| --- | --- |
| ![Road EV](./1.png)<br>Road EV | ![Road EV](./2.png) |
| ![Stage recovery, 20 of 30 kJ](./3.png)<br>Stage recovery, 20 of 30 kJ | ![Blue bars about two thirds full on the dash](./4.png) |
| ![Stage boost ready, 180 kJ](./5.png)<br>Stage boost ready, 180 kJ | ![Full blue bars on the dash](./6.png) |
| ![Stage deployment, 102 of 180 kJ remaining](./7.png)<br>Stage boost in use, 102 of 180 kJ left | ![Orange bars about 57% full on the dash](./8.png) |

## Suspension

### Smoother bump stop engagement

**The nose could kick back up after a landing while the damper still had travel left.** Near the end of the stroke, a rubber stop compresses to carry part of the load. Some dampers also use oil pressure to slow the piston. This part is the hydraulic bump stop (HBS).

Rally and RX cars calculate two forces differently. One comes from the rubber stop. The other comes from the small auxiliary spring next to the HBS.

Before contact, the old stops supplied no spring force. At contact, the old calculation included the distance the piston had already traveled to reach the stop. The force increased suddenly. The new calculation starts from zero at each point of contact.

For example, the front damper on a gravel Rally2 touches the rubber stop at 295 mm of compression. At 298 mm, the rubber carries the load from only **3 mm** of compression.

**How much did the force change?** On the BeamNG physics bench, the Rally2 Gravel Balanced car landed level from 1.05 m at 80 km/h. Both tests used the same 17.5 N/mm spring. Only the calculation changed.

We started the clock at the last sample before the left front auxiliary spring took a load. Its force was zero at that sample. After 10 ms, the old calculation gave **4,830 N** and the new calculation gave **235 N**. Both values apply only to the left front auxiliary spring. In both tests, the piston had yet to touch the rubber stop.

**The auxiliary spring stays in the car.** During fast compression, the oil in the HBS absorbs energy. If the suspension stays compressed, the piston slows down. The hydraulic force decreases, but the spring still supports the car.

Rally cars with HBS use the same auxiliary spring rate at both ends. The final rate is **5 N/mm on gravel** and **10 N/mm on tarmac**.

The Rally2 on tarmac uses only mechanical stops. On the Balanced setup, the rubber gets stiffer over the last 25 mm. Its nominal rate is **680 N/mm at the front and 520 N/mm at the rear**.

### Where the stops start to work

The table gives piston travel in mm from the position when the car first spawns. Pairs give front / rear values. A single value applies to both axles. On dampers with HBS, the oil and the rubber carry the load together for the last 10 mm. HBS travel includes these 10 mm.

| Example | HBS starts | Rubber takes load | End of stroke protection |
| --- | ---: | ---: | ---: |
| Rally2 gravel Balanced | 265 | 295 | 305 |
| WRC17 gravel Balanced | 280 | 315 | 325 |
| Rally1 HY gravel | 220 | 250 | 260 |
| Rally2 tarmac Balanced | None | 160 | 185 |
| WRC17 tarmac Balanced | 160 | 175 | 185 |
| RX1 | 270 | 295 | 305 |
| RX3 | 155 / 160 | 175 | 185 |

On tarmac, the WRC17 and Rally1 use rubber stops rated at 640 N/mm front and 560 N/mm rear. All three gravel rally cars use 680 N/mm front and 620 N/mm rear. The guards can still touch the ground on hard landings.

### Rebound stops and suspension geometry

- **Hydraulic rebound stops** slow the wheels near full extension. On the WRC17 tarmac setup, this distance decreased from 15 mm to 5 mm. On the gravel WRC17 and Rally1, the distance decreased from 20 mm to 10 mm.
- The linear tarmac valves now give a wider range of damping when the piston moves quickly in compression. With low-speed compression at −12 and a piston speed of 1 m/s, each damper gives approximately 3.8 to 6.3 kN. This range goes from the softest to the hardest setting.
- On tarmac setups, the wheel centers and brake discs start 5 mm lower when the car spawns. Shorter installed lengths of the main springs compensate for the change in static ride height.

- The outer ends of the front tie rods have new positions and toe corrections. Several cars have new camber shim ranges. The setup sheet notes give the tie rod correction for each shim step.
- To change front caster, open the front alignment settings under **Subframes**. Adjust the length of the diagonal arm on the front lower control arm. The length range is ±20 mm in steps of 1 mm.
- The inside front wheel on the **RX1 and RX3** can turn approximately 36°. The RX1 has corrected positions for the left front and right rear hydraulic stops and auxiliary springs. All four corners now measure travel from the same starting point. You can adjust HBS travel from 30 to 40 mm. The default is 35 mm.
- The **RX3** has new wheel center and steering knuckle positions. The tops of the front wheels now move outward less as the suspension compresses. HBS travel is fixed at 30 mm in front and 25 mm at the rear.

### Guards, front lip and bumper

**Eight front guard supports take a load earlier on landing.** The left and right `fg2 → chs4` supports keep their previous settings. The rear row of the shared floor sits 8 mm higher. The middle and front rows sit 2 mm higher. Four chassis points above the floor sit 10 mm higher to give clearance at rest.

**How high did the front wheels bounce after landing first?** The bench test kept the same floor and chassis. Only the front guard supports changed. The WRC17 Tarmac Balanced car landed on the front wheels first after a large jump. When both front wheels left the ground again, peak clearance decreased from **7.6 mm to 4.5 mm**. Total time above 2 mm decreased from **51.5 ms to 17 ms**.

In the same test, peak clearance on the Rally2 stayed near 16 mm. After a 30 cm jump, neither car had both front wheels leave the ground again.

**The flexible front lip folds upward less under load.** Its supports at the bumper have new positions. The vertical beams are stiffer. This change applies to the WRC17 including VO, Rally1, RX1 and RX3. It also applies to the standard Rally2, its VO version and the WRC Kit.

**The standard Rally2 front bumper stays attached more reliably where a steep slope meets level ground.** Three mounts on each side now connect to the chassis rail on that side.

The bench test used the Rally2 Balanced, Rally2 Croatia and RX3 at 100 km/h on a sharp 16° change in slope. Each car crossed straight ahead, then with the nose 3° left and 3° right. None of the 48 mounting beams broke. In a separate test, the bumper still came off in a frontal impact with a wall at 40 km/h.

### Suspension supports and spring platforms

- The front and rear H1 control arm links now have **1,500 N s/m** of longitudinal damping. This helps the wheels settle after a forward or rearward impact. The spring platform and auxiliary spring guides connect to the chassis with 10 N s/m of damping. These connections no longer use a damping filter.

- The installed length of the 17.2 N/mm Rally2 gravel front spring increased by 6 mm. This compensates for the weight of the Safari kit. We compared the softer spring and full Safari kit with the standard spring and no kit. At the same platform setting, front ride height differed by only 0.2 mm.

- Both WRC17 tarmac spring platforms now have an adjustment range 3 mm lower than before. The range is **−15 to +18 mm** from the original default position, in steps of 3 mm. On gravel, the rear platform maximum increased from 42 to 48 mm.

## Tires

**The Strata GX goes into a slide more smoothly on gravel.** It slides a little farther at large angles in a hairpin. When the car slides onto tarmac, the tires are less likely to grip suddenly. You can use the accelerator and steering to hold the slide.

The Strata G and GX have new tread stiffness and damping settings. The effect of wheel load on grip has also changed. The front and rear Strata G tires now have the same casing stiffness.

| Gravel tire | Base friction coefficient | Tread coefficient | Sliding friction coefficient |
| --- | ---: | ---: | ---: |
| Strata G | 1.00 | 0.88 | 1.12 |
| Strata GX | 1.00 | 0.90 | 1.14 |

**Tarmac tires** also have a new curve for the change from grip to sliding. The Rally2 Tarmac Balanced, Catalunya and Croatia setups now use the same **Vector FX** tires as the WRC17. Monte Carlo keeps the **Rime ALP**.

**Winter tires** have different changes for each surface. When a tire starts to slide, friction changes with sliding speed. The Stribeck exponent controls the shape of this curve.

- **Arctic Rime BRL studded tires** go into a slide more gradually. The tread is softer in the direction of rotation. The tread coefficient and the effect of wheel load have changed. The sliding friction coefficient increased from 1.15 to 1.22. The Stribeck exponent decreased from 1.60 to 1.20.
- **Monte Carlo Rime ALP tires** have softer casing reinforcement and circumferential beams. The tread is slightly stiffer across the tire. The sliding friction coefficient increased from 1.02 to 1.05. The low load coefficient is now 1.95 and the load sensitivity slope is 0.000225. The tread coefficient and Stribeck settings stay the same.

## Vehicle selection and factory setups

- The vehicle selector has a new default thumbnail and new thumbnails for all 22 setups.
- The gravel hybrid now appears as **Rally1 2022 HY**. The tarmac car with only a combustion engine appears as **Rally1 2025 ICE**. All 13 translations for the 2022 car again include the full prototype history and hybrid specifications.
- To find the new **Rally1 2022 HY - Tarmac**, show auxiliary configurations in the vehicle selector.
- The Rally2 and WRC17 Circuit setups now have the name **Catalunya**. Only the WRC17 has an Arctic setup. It has no livery. Show auxiliary configurations in the vehicle selector. Then open **Prototype Testing**.
- The setup sheets list the new factory settings for the affected rally and RX cars.

- The optional Rally2 **(Occupant Test)** seat works with the standard BeamNG occupant system. In free roam, you can add a co-driver manually. Push **C** to select the 46° co-driver view. The default setups keep their original crew and seats.

## Instruments and tuning menu

On the active center differential controls, orange shows the throttle setting (**THR**). Blue shows the brake setting (**BRK**). Each control has settings **1 to 5**. The Astral Hybrid thumbnail in the UI Apps selector now shows the new Stage HUD.

The tuning menu has three new categories at the top level.

| Category | Available settings |
| --- | --- |
| **Engine Maps** | Select the ALS level and throttle curve for each of the five rally engine modes. You can also turn ALS off. The RX1 has these controls for Road, Wet and Race. On the RX3, each mode has a torque limit from 50% to 100%. |
| **Hybrid Maps** | Set E-BOOST Torque and E-REGEN Brake separately for each map. Both ranges go from 0% to 100%. |
| **Launch Control Maps** | Set each of the three presets separately. Turbocharged cars have controls for launch speed and torque limit. The RX3 has only a launch speed setting. |

Under **Hybrid Boost**, set **Maximum Release Energy** from 100 to 250 kJ in steps of 10 kJ. All three E-BOOST settings share this limit. Start boost has a separate allowance.

Fuel volume is under **Chassis and Interior**. The handbrake settings are under **Brakes**. **Dampers and Springs** and **Subframes** use the part names as category titles.

In the parts menu, open the damper assembly for the axle you want to change. Select **Front Brake** or **Rear Brake**. You can now select the disc, pads and four-piston calipers together for that axle. The discs keep their part IDs.

**Brake Linearity Bias (`$pedalRatio`) is obsolete.** Brake force now increases in proportion to pedal travel. At full pedal travel, the new brake settings give the same torque as before within rounding limits. At partial travel, braking is slightly softer. The handbrake works as before.

## Setup sheets and measurement tools

**All 22 factory setups have sheets in English and Chinese.** Ride height, alignment and wheel loads come from bench measurements. The notes on each sheet give any special test conditions.

| Workbook | Setups | Coverage |
| --- | ---: | --- |
| [Rally2](../../setup/setup_sheet_rally2.xlsx) | 8 | Includes WRC Kit |
| [WRC17](../../setup/setup_sheet_wrc17.xlsx) | 8 | Includes Arctic |
| [WRC16](../../setup/setup_sheet_wrc16.xlsx) | 1 | WRC Tribute |
| [Rally1](../../setup/setup_sheet_rally1.xlsx) | 3 | ICE and both HY setups |
| [RX](../../setup/setup_sheet_rx.xlsx) | 2 | RX1 and RX3 |

### Export your setup on Windows

1. Keep all files in the `docs/setup` folder together.
2. Drag a WRC17, Rally2 or Rally1 `.pc` file onto [Astral_setup_sheet.cmd](../../setup/Astral_setup_sheet.cmd).
3. After export, find the `.xlsx` file in `current/setup_sheets` in your BeamNG user folder. This is the default location.

The tool uses the BeamNG physics console. You can keep the game closed. You do not need to install Python.

**How does the tool measure ride height and alignment?** The car coasts to a stop several times. The tool discards samples if ride height still changes. The tire tread tends to stop in two stable positions. The tool finds the median reading for each position. It adds the two medians and divides by two to give each position equal weight.

### Brake pressure and optional equipment

The sheets show **Full pedal pressure** above the brake balance bar. A change in master cylinder bore or balance bar setting updates front and rear pressure in bar. The co-driver display still uses full front pressure as 100% for both brake circuits.

All four wheels use 32/38 mm four-piston calipers. The estimate starts at **70 bar** for a 19 mm reference master cylinder. It then uses maximum pedal force, the balance bar setting and the master cylinder factors.

The [setup KPI workbook](../../setup/setup_kpi.xlsx) covers the Rally2 and WRC17 on tarmac and gravel, plus the RX1 and RX3. Select the springs and anti-roll bars for each axle. The table shows the front share of the roll moment and the body roll angle for the same applied moment.

The **Option RH** sheet in the [spring and ride-height workbook](../../datasheet/springs_RH.xlsx) gives 15 comparisons for gravel and tarmac side by side. The options include lights, spare tires, fuel, ballast, tools and the equivalent weight of the hybrid unit. The sheet also covers sump guards, floor protection and the Safari kit. Each comparison shows changes in mass and in front and rear ride height. The workbook no longer includes **Preset RH**. See the setup sheets for each car.
The reference car was a WRC17 Balanced. It coasted in neutral on level ground. We recorded ride height at 15 km/h. The first spare tire lowered the rear by approximately 5.1 mm on gravel and 2.0 mm on tarmac. The floor test did not include rear ballast. We did a different test on the Rally2 for the Safari kit.
