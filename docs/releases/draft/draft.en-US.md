# Qlourie Astral R — Next update (draft)

**English** | [简体中文](./draft.zh-CN.md)

**The 2022 Rally1 can leave service on electric power and earn its next boost under braking.** This update rewrites the turbo and anti-lag system, fixes a sharp rise in spring force as the suspension reached its bump stops and revises the event setups.

## Chassis and bodywork

- Kept the original headlight outline and cleaned up the bumper mesh around the lamps and intake openings. The lamp housings have a recessed black surround. The rear lamps now follow the tailgate shut line more closely, and the bodywork fits more snugly around the outer lamps.
- Smoothed the WRC17 front bumper dive planes and realigned the decals. The lettering on the upper plane now sits in the centre and stretches less around the bend.

- **Reworked how the headlights and rally lamp pod look with the lights off, on low beam and on high beam.** With the lights off, the projectors look dark and the individual LEDs are visible through the pod cover. Low beam lights the headlights alone.
  - Enlarged the LEDs in both rows without changing the spacing between their centres or the shape of the housing. On high beam, the headlights shine brighter, the whole face of the pod lights up and the corner lamps come on.
  - With the Rally2 Safari Kit or the WRC17 Grille VO1 fitted, both high beams flash together at 5 Hz in Stage (MAP 2–5) with the ignition on. Switch back to Road to stop the flashing or turn on the high beams manually for steady light. The lamp pod, indicators and hazard lights work as usual. The white lenses now glow brighter during automatic flashes.

- With the rally lamp pod fitted, click the front of the pod to release its lower clips, then click either hood pin. The pod lifts with the hood. Without the pod, just click either hood pin to open the hood.
  - The upper row and corner lamps still light the road. Only the lower pair on the pod casts dynamic shadows, with 256-pixel shadow maps to reduce the cost of running high beams at night.

- Simplified the inside of the Rally1 rear bumper while keeping the curves where the surfaces split. Its underside mesh now attaches to the rear guard nodes.

- Moved the Rally1 rear wing 50 mm back and 25 mm down, extending it by 25 mm on each side. Smoothed the mount where it meets the lower element and retuned downforce on both elements.

- Raised the lowest side skirt contact points by 6 mm on WRC17 and 8 mm on Rally1, Rally2, RX1 and RX3. The standard Rally2 front bumper and lip also sit 15 mm higher at the lower edge. The WRC Kit retains its original clearance.

- TerraStride branding now appears on the tyre sidewalls and body decals. The sidewall panels are shorter to fit the lettering. The lower diveplanes carry larger white logos, and the red rear-bumper decals follow the bumper surface more closely. The [editable wordmark](../../../ui/astral_artwork/source/terrastride.svg) is included.

## Aerodynamics

- **Rear downforce on the gravel WRC17 now drops in a high-speed slide.** We retuned the rear wing and the gravel diffuser. At 180 km/h and 15° of sideslip, the gravel car went from 210 N more rear downforce than in a straight line to 81 N less. On tarmac, the gain fell from 47 N to 9 N. The aerodynamic restoring moment of the whole car stayed close to its previous value on both setups.
- **The Rally1, Rally2 and RX1 now distribute aerodynamic loads differently across the front end.** Air resists sideways motion more strongly but exerts less torque to turn the nose back towards the direction of travel. In the same test, the restoring moment fell from 875 to 763 N m on the gravel Rally1 HY and from 416 to 360 N m on the gravel Rally2.
- The Rally1 front bumper and its joint with the fender now generate aerodynamic forces separately. Losing a fender leaves the main bumper surface producing downforce if it is still attached.
- Revised drag at the front lip and underbody on gravel setups and reduced drag from the mud flaps. When swapping suspension, the lip and diffuser mounts now account for differences in knuckle geometry. Changes in ride height still affect downforce.

The **Yaw** sheet in the [aerodynamics workbook](../../datasheet/aerodynamics.xlsx) covers straight runs, moving sideslip and stationary wind tests. The moments quoted here are about the vertical axis of the test surface. The sheet also lists Aero Debug readings about the car’s own vertical axis, which tilts as the car rolls.

## Cockpit and mirrors

- Rebuilt both the Rally2 and WRC17 wing mirrors. The housings retain their rounded tips, with the edges of the glass tucked inside the frames. With **Detailed Mirrors** off, the glass on each side uses revised reflection materials and UV mapping.
- With **Detailed Mirrors** on, each wing mirror now uses the centre of its own glass as the reference point. This fixes a black patch that could obscure half the view from the driver’s seat. The interior mirror on the RX1 and RX3 now shows a level view of the road behind.

- Changing the steering wheel spacer now moves the wheel and hub together along the steering column. They stay aligned when you adjust the column angle.
- Spaced the steering wheel reference points further apart and repositioned the supports for the instruments and shift lights to reduce movement relative to the cockpit during replays. **Reflections in the wing mirrors can still jitter in replays**, especially when looking at cars in the distance.

- The RX1 and RX3 now have a centre safety net to the driver’s right. The middle of the net can flex as the car moves. Both cars default to the new **TypeB** onboard camera, which looks over the driver’s right shoulder to show the wheel, instruments and road ahead. The original **TypeA** setup with two onboard views remains available.

- **Road (MAP 1) turns off the upshift lights but keeps the flashing stall warning.** In Stage on rally cars and in Wet and Race on RX cars, the shift lights come on in sequence from blue to yellow to red. Red comes on about **250 rpm** before the recommended upshift. The full row stays lit at the shift point.

- Added matching day and night themes to the cockpit and replay dashboards. Press **Shift + Backslash** to switch both displays. The light theme uses an off-white background. Both instrument-screen materials also have a rougher finish to soften reflections.

- **The Road dashboard now has a ten-segment rev bar** below the speed, gear and rpm readouts. Each segment covers 10% of the current rev limit. The first six are blue, the next two yellow and the last two red. The Rally1 HY shows the **E-KIT** setting and battery **SOC** next to the speed readout.

| Rally2, day | Rally1 HY, night |
| --- | --- |
| ![Road by day at 6,500 rpm](./9.png) | ![Road at night at 7,500 rpm](./10.png) |

## Rewritten turbo and anti-lag system

**Manifold pressure can fall below atmospheric pressure while the turbo is still spinning fast.** Lift on the way into a corner and the throttle closes down. The cylinders keep drawing air out of the intake manifold, so its pressure falls. The intercooler and pipes upstream of the throttle still hold compressed air. When you get back on the power, that air fills the manifold first. The turbo then builds boost as exhaust energy picks up. A quick lift and a long coast can now give different responses at the same pedal position.

All turbocharged cars share the same Lua code. JBeam supplies the hardware parameters and ECU calibration. The naturally aspirated RX3 retains its existing intake system.

### Turbo, throttle and boost gauge

- The new [`turboFlow.lua`](../../../vehicles/qlourie_astral_r/lua/powertrain/turboFlow.lua) calculates how the turbo responds to changes in load. Exhaust gas drives the turbine. The compressor draws power from the shaft, which also loses energy to bearing friction and aerodynamic drag. The compressor map gives pressure ratio and efficiency at the current shaft speed and airflow. The restrictor and pipework affect how much air reaches the throttle.
- **The model tracks pressure on each side of the throttle separately.** The throttle plate uses the engine’s opening and closing rates. Its effective opening and the pressure difference across it determine airflow into the manifold. The controls update every 10 ms, with airflow, pressure and shaft speed calculated in steps of about 0.5 ms.
- **The co-driver display now shows absolute manifold pressure as `P_ABS_bar` in live driving and replays.** With 0.98 bar of atmospheric pressure, 1.50 bar of boost reads 2.48 bar absolute. The reading can fall below atmospheric pressure on lift-off. Older replays without this channel show `--`. The boost gauge and gauge-pressure channels in the CSVs still read relative to local atmospheric pressure.
- **Rally cars now use a 2.50 bar absolute manifold pressure limit.** The ECU calculates the boost request from local atmospheric pressure and leaves 12 mbar for the throttle and wastegate to respond. Gauge boost can exceed 1.50 bar at altitude. The restrictor, compressor and turbo speed determine how much pressure the engine can recover. RX1 retains separate Wet and Race gauge pressure targets.
  - **The base full-load boost target in Road rises from zero to 0.50 bar above atmospheric pressure** on turbocharged cars. The request still varies with engine speed, throttle and BOOST LEVEL. Revving in neutral at a standstill still limits the request to about 0.10 bar.
- When the wheels regain grip and revs fall sharply, the throttle meters air to match cylinder demand. This reduces pressure overshoot. Only the upstream pressure target includes the pressure drop across the throttle. Rally cars calculate the extra torque from boost relative to ambient pressure so the engine’s air density correction does not reduce the boost contribution twice.
- Manifold boost contributes to engine torque. Turbo whine follows shaft speed, while the volume of intake hiss and flutter depends on pressure upstream of the throttle. Removed the old boost lookup curve and pressure rate setting.
- Reverse airflow can produce flutter. After an RX1 upshift, flutter now ends when the restrictor reaches its flow limit, the manifold refills and the shaft stops slowing down.

### Wastegate and anti-lag

- [`eWasteGate2.lua`](../../../vehicles/qlourie_astral_r/lua/controller/eWasteGate2.lua) replaces `eWasteGate.lua`. The wastegate controller gives more weight to manifold pressure as the throttle opens and to pressure ahead of the throttle as it closes. Rally2 and the WRC Kit now also reduce the requested pressure ratio at low airflow to limit sustained compressor surge at altitude. The BOOST control still trims the target by 0, 20, 40 or 80 mbar.
- [`dynamicAntiLag2.lua`](../../../vehicles/qlourie_astral_r/lua/controller/dynamicAntiLag2.lua) replaces `dynamicAntiLag.lua`. **On a lift, ALS can start heating the exhaust while the turbo is still above its target speed.** Each setting has a base heat input, a shaft speed target and a heating limit. As shaft speed drops below target, the controller adds more heat. Airflow and exhaust temperature limit the heat available. Heating uses extra fuel, and overheating suspends ALS.
- The WRC16, WRC17 and RX1 split the extra air between the cylinders and a fresh-air valve that feeds the exhaust directly. The split varies with shaft speed. On both Rally1 cars, Rally2 and the WRC Kit, all the extra air passes through the cylinders. This explains how the WRC17 can hold more compressed air ahead of the throttle while showing a deeper manifold vacuum on a lift.
- **The WRC17 has its clearest advantage after a lift at low rpm.** On the bench, we used the same throttle curve and the strongest ALS setting, lifted completely for 0.8 seconds and went back to full throttle. At a steady 3,000 rpm, manifold boost returned to +0.8 bar in 110 ms on the WRC17, 190 ms on the Rally1 ICE, Rally2 and WRC Kit, and 220 ms on the Rally1 HY. At 4,500 rpm all five cars took just 50–60 ms.
- Rally2 and the WRC Kit now have their own turbine flow calibration. More base heat on the lowest ALS setting addresses cases where rolling back onto the throttle brought boost back more slowly than with ALS off. The WRC16 keeps its previous flow calibration on the shared turbo.

### Exhaust pops on lift-off

- **You can still hear exhaust pops with ALS off.** In stage or competition modes on turbocharged cars, residual fuel from the engine can produce afterfire on overrun. Its contribution varies with manifold pressure. With ALS active, the heat it actually adds to the exhaust also affects sustained afterfire. The same ALS setting can produce different bursts as engine speed and load change.
- The shared exhaust now sets the sustained afterfire delay to **100 ms**. Turbocharged cars also need less fuel in the exhaust to trigger a burst after the first pop. The time you hear it still depends on how quickly that fuel accumulates. Shifts, rev limiting and launch control retain their separate ignition-cut logic.

### Launch control, upshifts and the rev limiter

- **Launch control on turbocharged cars** has its own wastegate and exhaust heating settings. The car can build boost once the launch system is ready, even with stage ALS off. Releasing the handbrake ends launch heating. The launch torque cap follows its existing release conditions.
- **Launch rpm now follows throttle demand on every turbocharged car.** Hold the handbrake, select neutral or disengage the clutch, then arm LC. During preparation the ECU skips some firing events. As demand rises, it skips fewer and raises the rpm target from the current idle to the selected preset. Full launch rpm requires 100% demand after the throttle curve. Boost can still be building when the dash shows **RELEASE OK**.
  - In WRC17 LC2, the target starts at 2,400 rpm, reaches 4,800 rpm at half demand and tops out at 7,200 rpm. The torque percentage sets a ceiling. Below that ceiling the engine can deliver all the torque currently available.
  - All 22 supplied setups now take their three launch speeds from the ECU. Custom launch speeds in existing player setups still take precedence.
- **The naturally aspirated RX3** now uses the same throttle response in Road, Wet and Race. Corrected the torque limits to account for mechanical losses. Road and Wet now cap net crankshaft torque at **50% and 80%** of peak by default. Race allows full torque. Below each cap, the engine responds normally to the pedal.
  - In Wet and Race, LC1, LC2 and LC3 default to **6,000 / 6,500 / 6,900 rpm**. Use the throttle to raise engine speed. Ignition cuts start only at the selected limit, with no random cuts during preparation. Releasing the handbrake immediately clears the launch limiter. The Wet torque cap remains in effect. Launch control stays disabled in Road.
  - Removed the separate launch torque settings on the RX3. The dash and preset messages now show only the LC preset and rpm.
- [`engineMap.lua`](../../../vehicles/qlourie_astral_r/lua/controller/engineMap.lua) uses BeamNG’s limiter trigger in Stage on turbocharged rally cars and in Wet and Race on RX1. At the limit, it holds throttle demand and briefly cuts ignition. The recovery threshold is **100 rpm** below the limit on the 1.6 L engines and remains **250 rpm** below it on the 2.0 L RX1. The cut ends at that threshold or after **0.10 seconds**, whichever comes first. An upshift already in progress keeps its full cut duration. Road and normal driving on the RX3 retain the stock limiter logic.
  - **The WRC17 Stage limiter starts intervening at 8,350 rpm.** The ECU skips firing events more often as revs approach 8,500 rpm to reduce repeated large drops in rpm at full throttle. This extra control stays out of launch and shift cuts.
  - Limiter and launch cuts suspend combustion torque for the affected physics steps, then restore the previous torque ceiling. This keeps those cuts out of the gear-change afterfire cooldown. Engine load changes and fuel in the exhaust still determine when the exhaust pops.
- During an ignition cut, the engine keeps pumping air as combustion heat falls away. The drop in boost depends on cut duration, pressure in the pipework and shaft speed at the shift. Road now defaults to **throttle curve 2** on turbocharged cars. Road upshifts under power request a **200 ms** cut, up from 150 ms.
  - On a powered Road upshift, the clutch re-engages progressively over the first **100 ms** of the cut. The driver can still disengage it further with the pedal. The shift leaves the throttle request alone. Clutch control on downshifts and competition maps is unchanged.

### Turbo telemetry

The new [`astralTurboCsv.lua`](../../../lua/vehicle/extensions/astralTurboCsv.lua) records 79 columns in v12, including ground speed, pedal input, throttle plate position, pressures on both sides of the throttle, shaft speed, wastegate opening, ALS heat input, launch state and ignition cuts at about 100 Hz. If the recorder and vehicle versions differ, it prompts you to reload the car with **Ctrl+R**. [`astralStageCsv.lua`](../../../lua/vehicle/extensions/astralStageCsv.lua) adds seven channels on turbocharged cars so you can match boost behaviour to individual corners. See the [recording instructions and channel guide](../../analytics/turbo_flow.md#录制与读数) in Chinese.

Fixed a timing drift between Turbo and Stage CSVs on long runs. Turbo CSV now appends the solver interval `solver_dt_s` and the highest absolute manifold pressure within each sample interval `manifold_peak_abs_bar`. The Stage CSV ignition cut flag now includes launch preparation and launch limiter cuts on turbocharged cars.

## Engine and transmission

- **All 1.6 L engines now use 1,200 rpm for both base and Road idle.** On MAP changes, the idle target moves at 2,000 rpm per second. In the WRC17 it takes 0.6 seconds to reach 2,400 rpm when switching from Road to Stage. The 2.0 L RX1 still idles at 1,000 rpm in Road.
- **Road now limits engine speed to 1,000 rpm below the competition limit.** The Rally2 and WRC Kit run to **6,500 rpm** in Road. The WRC16, WRC17, Rally1, RX1 and RX3 run to **7,500 rpm**. Arcade mode scales its high-load upshift and downshift points to the Road limit and restores them when you switch back to a competition map.
- **Revised engine and exhaust audio across the range.** The audio response rates for rising and falling rpm go from 100 to 40, and load response rates go from 40 to 20. This softens rapid pitch changes over kerbs while keeping the drop in revs audible during shifts. Updated the sustained afterfire sample and the exhaust mix. Launch audio now also reflects exhaust heating.

### Engine output

Recalibrated the full-throttle torque curves for the new boost control. Peak torque remains **450 Nm** on the WRC17 and **870 Nm** on the RX1. The Rally2 Safari has a snorkel kit and is listed separately. The naturally aspirated RX3 is included for comparison.

These figures come from the static crankshaft curves at standard atmospheric pressure (101.325 kPa). Power is in mechanical horsepower (1 hp ≈ 745.7 W), before drivetrain losses and excluding hybrid assistance. Power and torque peaks are taken independently.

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

- **Shorter lower gears for Type B.** Rally2 and WRC17 have revised first and second gears. Rally1 uses Type A first gear with revised ratios in second through fourth. All three retain their previous top gear. WRC16 now has a single six-speed set called **WRC**, with shift lights and automatic upshift points matched to it.
- Slightly reduced clutch lock-up stiffness on the five- and six-speed sequential gearboxes for gentler engagement.
- Revised the WRC17 high-rpm power curve and AWD drivetrain losses using 2021 tarmac stage telemetry.

### Rally1 hybrid system and launch procedure

- **The 2022 Rally1 now has a working hybrid unit at the rear axle input.** The motor drives through a 32:12 reduction, with up to 180 Nm at the rotor and a 12,000 rpm limit. The 3.9 kWh battery starts at 80% charge. The AWD rear output now steps up shaft speed by 32/12, and the rear final drive reduces it by the same factor. The 2025 ICE retains its combustion-only setup, and the 80 kg test dummy is still available in the hybrid unit slot.

- **Road mode has three E-KIT settings.**
  - **1 / ICE** leaves both propulsion and braking to the conventional drivetrain and brakes.
  - **2 / HY** leaves propulsion to the engine. Lifting off can recover up to 30 kW, and opening the throttle progressively releases that braking torque. This is the setting for recovering energy on a road section.
  - **3 / EV** shuts down the engine and drives the car electrically, including forward drive in neutral and reverse when selected. Lift off for up to 30 kW of regeneration. Squeezing the throttle eases out of regeneration before the motor starts driving. The pedal position for zero motor torque varies with rotor speed. Road EV caps drive power at 50 kW at the battery, or 47.5 kW at the motor shaft.

- **Stage mode lets you choose how to recover and spend energy.** E-KIT 1 switches the system off, while 2 and 3 enable it. Select E-REGEN and E-BOOST before the start. Those two selections lock once the car sets off. Switching the kit off during a stage starts a 60-second wait before it can be re-enabled. The default selections are **KIT 2, REGEN 2 and BOOST 2**. Road starts in HY. Select KIT 3 for electric drive. E-BOOST sets the torque limit for normal boosts. E-REGEN sets how much extra braking the motor contributes when you press the brake pedal.
  - All three maps request up to **18 Nm** at the rotor on lift-off. Map 1 adds nothing under braking. Maps 2 and 3 use the combined service brake demand at all four wheels, converted to rotor torque. Recovery rises fastest with light braking and tapers as it approaches the **30 kW** battery limit. The percentages below set the strength of that response.

| Rally1 HY gravel and tarmac presets | Map 1 | Map 2 | Map 3 |
| --- | ---: | ---: | ---: |
| E-REGEN lift-off torque | 18 Nm | 18 Nm | 18 Nm |
| E-REGEN Brake | 0% | 40% | 100% |
| E-BOOST rotor torque limit | 40% / 72 Nm | 55% / 99 Nm | 70% / 126 Nm |

Both presets use 100% for E-REGEN Brake on Map 3. The hybrid unit itself defaults to 80% on that map.

- **How to earn a boost.** Energy going into the battery counts towards the next boost only when estimated front brake pressure is **above 5 bar** and throttle is **below 30%**. This replaces the fixed 10% brake input threshold. With the supplied Rally1 HY setups, 5 bar corresponds to about **12.01% pedal travel on gravel** and **12.44% on tarmac**. Outside these conditions the battery can still charge without advancing the counter.
  - At 3 kJ of valid recovery the remaining allowance expires. At 30 kJ a new one becomes available. Deploying more than 0.5 kJ resets the recovery counter. The hybrid unit defaults to **200 kJ** per normal boost. The supplied gravel and tarmac setups use **220 kJ** and **200 kJ** respectively. Stage recovery stops at 80% charge, where a high-charge allowance also becomes available.

- **On turbocharged cars, launch control gives you one second to release the clutch after the handbrake.** LC and the rear driveline disconnect use the same adjustable handbrake threshold (40% by default). The signal turns on at or above the threshold and off below it.
  - Hold the handbrake and reach the selected launch rpm to see **RELEASE OK**. At full throttle, a dip below the limiter has a one-second grace period. On turbocharged cars, lifting off with the handbrake held immediately returns the system to **LAUNCH ARMED** so you can build revs again.
  - Release the handbrake while **RELEASE OK** is displayed. The two-step limiter and launch ALS disengage immediately. The dash keeps showing **RELEASE OK** while you let the clutch bite. Cross 1.8 km/h within one second and the launch torque cap stays active until 10 km/h. If you stay at or below 1.8 km/h for the whole second, LC switches off. Pulling the handbrake again during that window while stopped re-arms LC.

- **The 2022 Rally1 reserves 1,000 kJ for its first stage launch.** With E-KIT 2 or 3 selected, the hybrid controller grants the allowance once LC confirms the getaway, while launch control is still active, with a forward gear engaged, throttle applied and the foot brake released. Waiting on the clutch or letting the one-second window expire leaves the allowance available for a retry. At 80% battery charge the normal stage allowance can also be available, but the 1,000 kJ launch takes priority.
  - During launch boost the motor can use the full 180 Nm. Once the allowance is granted, lifting fully off throttle or touching the foot brake ends it. Ordinary stage boosts still allow overlapping throttle and brake while the motor delivers drive torque.

- The HUD reports power at the battery terminals. A **100 kW** discharge supplies 95 kW at the motor shaft. A **30 kW** charge absorbs about 31.6 kW at the shaft. The recovery and release counters use the same battery-side energy. Mechanical whine follows rotor speed and motor load. Road EV also has a low-speed warning sound that fades between 30 and 60 km/h.

- **The Astral Hybrid HUD** keeps the same layout on Road and Stage. The header shows **ICE / HY / EV** and the selected KIT. **BOOST** and **REGEN** show the selected maps and live battery power in kW. The lavender **SOC** bar shows the battery charge.
  - **On Stage, the column backgrounds replace the two thin energy bars.** Blue fills **REGEN** from the bottom up as valid recovery accumulates. At 30 kJ it stays full even after charging stops, until deployment clears the counter. During boost, orange fills **BOOST** to show the remaining allowance and recedes from the top down as the motor uses it. The text changes colour where the fill passes behind it.
- The hybrid buttons show **BST, REG and KIT** in black on white. Map numbers 1–3 sit above them on orange, blue and grey backgrounds respectively. The default Neo X bindings cycle KIT and step BOOST and REGEN up or down. All three selectors are bindable. The Stage dashboard shows E-BOOST and E-REGEN on either side of the gear and E-KIT below the rpm readout. The bars along both edges show recovery progress or the remaining boost allowance. Hybrid status is also available in replay.

The examples below use KIT 3, REGEN 3 and BOOST 2 with a 180 kJ allowance. The HUD and driver display show the same state in each row.

| Hybrid HUD | Driver display |
| --- | --- |
| ![Road EV](./1.png)<br>Road EV | ![Road EV](./2.png) |
| ![Stage recovery, 20 of 30 kJ](./3.png)<br>Stage recovery, 20 of 30 kJ | ![Stage recovery, 20 of 30 kJ](./4.png) |
| ![Stage boost ready, 180 kJ](./5.png)<br>Stage boost ready, 180 kJ | ![Stage boost ready, 180 kJ](./6.png) |
| ![Stage deployment, 102 of 180 kJ remaining](./7.png)<br>Stage deployment, 102 of 180 kJ remaining | ![Stage deployment, 102 of 180 kJ remaining](./8.png) |

## Suspension

### Smoother bump stop engagement

**A landing could kick the nose back up even with travel left in the damper.** We corrected how the rubber bump stops and the small springs alongside the hydraulic bump stops (HBS) build force on the rally and RX cars.

The old stops exerted no spring force before contact. In the first few millimetres after contact, however, the force calculation included the distance the damper had already travelled to reach the stop. Each spring now measures compression from its own point of contact. On Rally2 gravel, for example, the front rubber stop engages at 295 mm. At 298 mm it builds force progressively over **3 mm** of compression.

> **How much difference did that make?** On the BeamNG physics bench, we dropped the Rally2 Gravel Balanced car level from 1.05 m at 80 km/h. Over the same 10 ms window as the left front auxiliary spring engaged, its force rose from zero to **4,830 N** with the old calculation and **235 N** with the fix. Neither run had reached the rubber stop yet. These figures are for that spring alone. Both runs used the same 17.5 N/mm test spring to isolate the change.

**We kept the auxiliary spring.** During a fast impact, hydraulic damping absorbs energy. If the suspension stays compressed and the piston slows down, the hydraulic force falls away while the spring continues to support the car. The final rally settings use **5 N/mm on gravel** and **10 N/mm on tarmac** at both ends. Rally2 tarmac keeps its purely mechanical stops. The rubber builds up resistance over 25 mm, with nominal rates of **680 N/mm front and 520 N/mm rear**.

### Damper travel by setup

All figures are in mm of compression from the JBeam spawn position. Pairs read front / rear. A single value applies to both axles. On the rally setups with HBS, the rubber and hydraulics work together for the last 10 mm. Those 10 mm are included in the hydraulic travel.

| Setup | HBS starts | Rubber engages | Piston end protection |
| --- | ---: | ---: | ---: |
| Rally2 Tarmac Balanced | None | 160 | 185 |
| WRC17 Tarmac Balanced | 160 | 175 | 185 |
| Rally2 Tarmac Catalunya | None | 164 / 162 | 185 |
| WRC17 Tarmac Catalunya | 164 / 162 | 175 | 185 |
| Rally1 2025 ICE Tarmac | 173 / 175 | 190 | 200 |
| Rally1 2022 HY Tarmac | 175 / 173 | 190 | 200 |
| Rally2 Gravel Balanced | 265 | 295 | 305 |
| WRC17 Gravel Balanced | 280 | 315 | 325 |
| Rally1 2022 HY Gravel | 220 | 250 | 260 |
| RX1 | 270 | 295 | 305 |
| RX3 | 155 / 160 | 175 | 185 |

WRC17 and Rally1 tarmac use rubber stops rated at 640 N/mm front and 560 N/mm rear. All three gravel cars use 680 N/mm front and 620 N/mm rear. The guards can still scrape on heavy landings.

### Rebound stops and suspension geometry

- **Hydraulic rebound stops** slow the wheels near full extension. This zone is now 5 mm on WRC17 tarmac, down from 15 mm, and 10 mm on WRC17 and Rally1 gravel, down from 20 mm.
- The linear tarmac valves offer a wider high-speed compression (HSC) adjustment range. With low-speed compression set to −12 and the piston moving at 1 m/s, each damper produces about 3.8 to 6.3 kN from the softest to the firmest setting. Tarmac wheels and brake discs spawn 5 mm lower, with shorter main spring installed lengths to compensate for static ride height.

- **Front alignment** has revised outer tie-rod pickup points and toe compensation. Several cars also have revised camber shim ranges. The setup sheet notes list the tie-rod correction for each shim step.
- **Front caster** now adjusts through the length of the diagonal link on the lower control arm. The front alignment section under Subframes offers ±20 mm in 1 mm steps.
- **RX1 and RX3** now turn the inside front wheel about 36° at full lock. On RX1, the front-left and rear-right hydraulic bump stops and their auxiliary springs now use the same travel reference as the other two corners. HBS travel is adjustable from 30 to 40 mm. Both the part and the supplied setup default to 35 mm.
- **RX3** has revised hub and upright positions to reduce positive front camber gain under compression. HBS travel is fixed at 30 mm front and 25 mm rear, starting at 155 and 160 mm of compression respectively. At both ends, rubber support starts at 175 mm and end-of-stroke protection starts at 185 mm. The preset adds a 0.4 mm camber shim at each end and runs about 1 mm of toe-out per front wheel.

- **Revised how the guards carry a landing impact.** The shared full floor sits 8 mm higher at the rear row and 2 mm higher at the middle and front rows. Four chassis nodes above it moved up 10 mm to give the floor clearance at rest. Eight front guard supports engage earlier, with the left and right `fg2 → chs4` supports retaining their previous setting. Revised the bumper supports and vertical beams on the flexible front lips for WRC17 (including VO), Rally1, Rally2 (standard, VO and WRC Kit), RX1 and RX3 to reduce upward folding.
  - With the same floor and chassis, changing the front guard supports alone brought the WRC17 tarmac Balanced front tyres’ second lift from **7.6 to 4.5 mm** on a front-first heavy landing. The time both tyres spent more than 2 mm off the ground fell from **51.5 to 17 ms** in total. Rally2 still peaked at about 16 mm in the same test. Neither car lifted both front tyres again in the 30 cm drop.

- **The standard Rally2 front bumper stays attached more reliably where a steep descent meets flat ground.** Three mounts on each side now connect to the chassis rail. In the 100 km/h test at a sharp 16° transition, all 48 mounting beams held on Rally2 Balanced, Rally2 Croatia and RX3, including runs angled 3° to either side. The bumper still detached in the 40 km/h frontal impact test.

- Raised longitudinal damping in the front and rear H1 control-arm links to **1,500 N s/m** to help the wheels settle after a fore-aft impact. The spring-platform and helper-spring guide links to the chassis now use 10 N s/m of damping without a cutoff filter.

- Lengthened the Rally2 17.2 N/mm front gravel spring by 6 mm in its installed-length setting. It brings the nose back up with the Safari kit fitted. In the matched platform test, the kit and this spring together put the front within 0.2 mm of the standard spring without the kit.

- Moved the WRC17 tarmac spring platform adjustment window down one 3 mm step on both axles. From the same default position, the tuning screen now offers **−15 to +18 mm**. The WRC17 gravel rear platform also gains two upward steps, taking its maximum setting from 42 to 48 mm.

## Tyres

- Rally2 Tarmac Balanced, Catalunya and Croatia now run the same **Vector FX** tyres as WRC17. Monte Carlo keeps the **ALP**. Revised the transition from grip to sliding on tarmac tyres.
- **Strata G and GX** gravel tyres have revised tread stiffness, damping and load sensitivity. Fixed a mismatch in carcass stiffness between the front and rear G tyres. Both compounds use a base friction coefficient of 1.00. Tread and sliding friction coefficients are 0.88 and 1.12 for G, and 0.90 and 1.14 for GX.
- **Strata GX** tyres break away more progressively on gravel and slide a little more at large slip angles in hairpins. When a slide carries onto tarmac, the tyres regain grip less abruptly, making it easier to hold the slide with steering and throttle.
- **Arctic's Rime BRL studded tyres** have softer circumferential beams, a revised tread coefficient and updated load sensitivity. Sliding friction increased from 1.15 to 1.22 and the Stribeck exponent dropped from 1.60 to 1.20 for a more gradual transition into a slide.
- **Monte Carlo's Rime ALP winter tyres** have softer carcass reinforcement and circumferential beams, with slightly stiffer transverse tread beams. Sliding friction increased from 1.02 to 1.05. The low-load coefficient is now 1.95 and the load sensitivity slope is 0.000225. The tread coefficient and Stribeck settings are unchanged.

## Misc

- Refreshed the default vehicle selector thumbnail and the thumbnails for all 22 configurations.
- The vehicle selector now lists the hybrid gravel setup as **Rally1 2022 HY** and the combustion-only tarmac setup as **Rally1 2025 ICE**. The 2022 entry includes the full prototype background and hybrid specifications in all 13 supported languages.
  - Added **Rally1 2022 HY - Tarmac** as an auxiliary configuration. Enable auxiliary configurations in the vehicle selector to find it. The tarmac HY runs #3M front and #3H rear anti-roll bars, while the ICE runs #3L front and #3M rear. Both use 35 Nm of front differential preload. Rear preload is 60 Nm on the HY and 40 Nm on the ICE.

- **Catalunya** replaces Circuit on Rally2 and WRC17. The remaining Arctic preset is the WRC17, now without a livery in **Prototype Testing**.

- Rally2 now offers **(Occupant Test)** as an auxiliary seat option for the built-in occupant system. In free roam you can add a co-driver manually and press C to switch to the 46° co-driver view. The standard presets keep their existing crew and seats.

- The active centre differential controls show the selected map from **1 to 5**, with an orange number field for throttle (**THR**) and a blue one for braking (**BRK**). The UI Apps selector now previews the updated Astral Hybrid Stage HUD.

- **Reorganized the tuning menu.** Engine Maps, Hybrid Maps and Launch Control Maps now have their own top-level categories.
  - **Engine Maps** lets you choose the ALS level (including Off) and throttle curve separately for each of the five rally maps. RX1 offers the same controls for Road, Wet and Race. On RX3, each map has an engine torque limit adjustable from 50 to 100%.
  - **Hybrid Maps** groups E-BOOST Torque (0–100%) and E-REGEN Brake (0–100% additional braking strength) by map number. Under **Hybrid Boost**, **Maximum Release Energy** sets the energy available per normal stage boost. All three E-BOOST maps share this limit, adjustable from 100 to 250 kJ in 10 kJ steps. The start boost has its own allowance.
  - **Launch Control Maps** groups settings by preset. Each of the three presets lets you adjust launch rpm on the RX3 and both rpm and torque limit on turbocharged cars.
  - Fuel volume is under **Chassis and Interior**. Handbrake adjustments are under **Brakes**. **Dampers and Springs** and **Subframes** are listed directly under those names.

- Open **Front Brake** or **Rear Brake** under the corresponding damper assembly to select the disc, pads and four-piston calipers together for that axle. Existing disc part IDs are unchanged.

- **Obsolete — Brake Linearity Bias** (`$pedalRatio`). The brake pedal now has a linear response. The updated brake constants preserve full-pedal torque on existing presets within rounding. Partial braking is slightly softer. The handbrake is unchanged.

- **Bilingual setup sheets now cover all 22 presets.** [Rally2](../../setup/setup_sheet_rally2.xlsx) covers eight setups including the WRC Kit. [WRC17](../../setup/setup_sheet_wrc17.xlsx) covers eight including Arctic. [WRC16](../../setup/setup_sheet_wrc16.xlsx) has its own WRC Tribute sheet, [Rally1](../../setup/setup_sheet_rally1.xlsx) includes the ICE and both HY setups, and [RX](../../setup/setup_sheet_rx.xlsx) covers RX1 and RX3. Ride height, alignment and wheel loads come from bench measurements. Individual sheets note any exceptions to the standard test procedure.
  - **Export your own setup.** On Windows, keep the `docs/setup` folder intact and drag a WRC17, Rally2 or Rally1 `.pc` onto [Astral_setup_sheet.cmd](../../setup/Astral_setup_sheet.cmd). It runs the BeamNG physics console and saves an `.xlsx` in `current/setup_sheets` under your user folder by default. You can leave the game closed. No Python installation is required. The bench rejects stops with drifting ride height and averages the medians of the two stable tyre resting positions for ride height and alignment.
  - All 20 rally sheets now use 90% maximum pedal force. RX1 stays at 90% and RX3 at 85%. **Full pedal pressure** appears directly above the brake balance bar. Changing the master cylinder bore or balance bar recalculates front and rear pressure in bar. The co-driver display still shows both circuits relative to full front pressure.
  - All four wheels share a 32/38 mm four-piston caliper specification. The pressure estimate starts at **70 bar** for a 19 mm reference master cylinder, then applies the maximum pedal force setting, balance bar and master cylinder factors. Tarmac Balanced gives **43.1 / 23.4 bar** front/rear for Rally2 and **40.2 / 25.8 bar** for WRC17.

- The [setup KPI workbook](../../setup/setup_kpi.xlsx) covers Rally2 and WRC17 on tarmac and gravel, plus RX1 and RX3. The tables show how spring and anti-roll bar choices change the front share of roll moment and the total roll angle under the same applied moment.

- **Option RH** in the [spring and ride-height workbook](../../datasheet/springs_RH.xlsx) puts gravel and tarmac side by side. Its 15 comparisons show changes in weight and front and rear ride height for lamps, spares, fuel, ballast, tools, equivalent hybrid weight, sump guards, underfloor protection and the Safari kit. **Preset RH** has been removed. The setup sheets carry the individual car measurements.
  - The reference is WRC17 Balanced coasting in neutral at 15 km/h on level ground. Fitting the first spare lowers the rear by about 5.1 mm on gravel and 2.0 mm on tarmac. Underfloor comparisons exclude rear ballast. The Safari kit was measured separately on Rally2.

- **Updated the supplied setups.**
  - **Rally1 2022 HY gravel** runs 22.5 N/mm springs at both ends, with 42 mm front and 54 mm rear platform offsets and #2L front and #3M rear anti-roll bars. The front differential uses 5+5 friction faces, rear preload is 65 Nm and rear rebound is set to −26.
  - **Rally2 and WRC17** share #2M front and #3M rear bars on Gravel Balanced. WRC17 Arctic uses the same bars. Finland runs #2L / #3M on Rally2 and #2M / #3H on WRC17. Both Finland setups drop the extra rear toe-in.
  - **Rally1 2022 and 2025** have 7,200 / 7,500 / 7,800 rpm launch presets with engine torque limits of 75 / 100 / 100%.
  - **Safari** uses Type A gearing, #1M front and #2H rear bars, and 60 / 80 Nm differential preload on both cars. Damper settings below read low-speed compression, high-speed compression and rebound.
    - Rally2 runs −15c −8C −26R front and −13c −8C −32R rear, with both platforms at +21 mm.
    - WRC17 runs −15c −17C −40R front and −13c −16C −44R rear, with platforms at +21 mm front and +24 mm rear.
  - **RX1 and RX3** use #1M / #2M and #1L / #3M bars respectively. RX1 has a 70° front coast ramp and −26R / −22R rebound. RX3 uses 60 Nm of front differential preload and −20R rear rebound.
  - **Tarmac presets** have revised anti-roll bars and damper settings. Each pair below reads front / rear. The number identifies the bar size and the letter identifies the mounting point.

    | Tarmac setup | Rally2 preload (Nm) | WRC17 preload (Nm) | Rally2 ARBs | WRC17 ARBs |
    | --- | ---: | ---: | --- | --- |
    | Balanced | 35 / 40 | 35 / 60 | #2H / #3L | #3M / #3M |
    | Catalunya | 35 / 90 | 35 / 120 | #2H / #3L | #3L / #3M |
    | Croatia | 45 / 40 | 45 / 60 | #3L / #3L | #3H / #3M |
    | Monte Carlo | 35 / 60 | 35 / 60 | #1H / #2H | #1H / #2H |

    For Catalunya, WRC17 uses 59 / 54 N/mm main springs and Rally2 gains 6 mm of rear spring platform height. Both Monte Carlo setups use 0.4 mm thinner front camber shims for more negative camber, with a target of 1 mm of toe-out per front wheel.
    Both Catalunya setups use 21 / 23 mm of stop travel. Rally2 uses rubber stops and WRC17 uses HBS. Low-speed compression is −11c / −12c on Rally2 and −10c / −12c on WRC17. Rally1 ICE Tarmac uses −13c front low-speed compression and −16R rear rebound.

    The Rally2 WRC Kit runs #3L / #3M bars and 35 / 40 Nm differential preload. WRC16 (Rally2 WRC Tribute) runs #2H / #3M and 35 / 60 Nm.
