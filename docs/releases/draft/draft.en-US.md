# Qlourie Astral R — Next update (draft)

**English** | [简体中文](./draft.zh-CN.md)

**This update focuses on the 3D model.** Some small flaws were easy to miss from a fixed camera angle. They stood out as the reflections moved from the door handles to the rear wheel arches.

I thought I had an audio problem, too. **Why did the turbo flutter again just as I got back on the throttle after braking?** I repeated the same pedal inputs on the test bench. Air really was flowing backward through the compressor!

## Bodywork and cockpit

- **Rally1 rear bumper**
  - I tried several liveries. The graphics always broke in the same places on either side of the exhaust. I lined up the bumper seams so the graphics continue from the center to both corners. I also straightened the TerraStride logos.\
    ![Rear view of the Rally1 bumper graphics and TerraStride logos](./1.png)
  - Reshaped the folded edges on both sides of the exhaust. They no longer stick through the bumper when you look from the rear quarter.\
    ![Rally1 exhaust surround and lower bumper edge from the rear quarter](./2.png)

- **Body panels**
  - The honeycomb pattern broke up in front of the rear wheel arches on the RX1 and RX3. I adjusted the spacing on both sides to match the front grille.\
    ![Honeycomb grille ahead of the RX rear wheel arch](./3.png)
  - Fixed the break in the reflection above each door handle and the sharp streak of light below it. Removed a dark patch along the bottom edge of each door.
  - Smoothed the reflections above the rear wheel arches. I moved a few vertices and kept the original mesh layout.\
    ![Reflections across the door handle recess and rear wheel arch](./4.png)

- **Doors and tailgate**
  - Added pull handles inside both doors. Adjusted the clickable areas to fit the handles. Click the inside or outside handle to open or close the door.\
    ![Inside pull handle with the door open](./5.png)
  - The doors now spring out less when you release the latch. The revised door stops slightly reduce the maximum opening angle and springback.
  - Closing both doors at once could break the buffer beams at the latches. I fixed this on both doors.
  - Increased tailgate travel. The mechanism now pushes the tailgate open for 1.5 seconds instead of 1 second.

- **Onboard camera and steering wheel**
  - Want the view from between the seats that you see on rally broadcasts? Select **Type A** under **Onboard Camera**, then switch to **POV2**.
  - I moved the camera between the seats and tilted it down. I increased the field of view from 40° to 69°. You can now see the road, both side windows, the steering wheel and the center console in the same shot.\
    ![Type A POV2 view from between the seats](./6.png)
  - Added a camera mount on the roll cage. Type A and Type B share the same mount. The view from Type B is unchanged.\
    ![Onboard camera and roll cage mount between the seats](./7.png)
  - Rebuilt the coiled cable behind the steering wheel and adjusted its mounts and damping. Corrected the WRC17 shift paddle animation. The paddle turns about its pivot as the linkage moves back and forth.\
    ![Coiled cable, shift paddle and linkage behind the WRC17 steering wheel](./8.png)

- **Co-driver’s light**
  - Added a warm light above the co-driver’s seat. With **Two Seats** or **(Occupant Test)** selected, low or high beam illuminates the co-driver’s lap. The single-seat version has no lamp.\
    ![Co-driver’s light at night as seen from between the seats](./9.png)

- **Lights**
  - Moved the rear turn signals next to the white reverse lights. The lower red strips now serve as taillights and brake lights.
  - After a reload with **Ctrl+R**, the taillights sometimes turned black. With the lights on, only a thin strip was visible. I made the lenses opaque and kept the glossy finish. When you release the brake, the full surface of each taillight now returns to normal brightness.
  - Added the missing materials for both rear turn signals when they are off.\
    ![Red taillight strips, rear turn signals and reverse lights](./10.png)
  - The turn signals cast less light on the road at night. Their range is 8 m at the front and 5 m at the rear.
  - The upper lamps on the pod cast a wide beam up to 600 m. The lower lamps now concentrate the beam over a range of 1000 m. Repositioned the cornering lamps on the bumper and set their range to 300 m.
  - Made the LEDs and lenses on the auxiliary lights brighter and adjusted the flares. Peak beam intensity on the road is unchanged.\
    ![Lamp pod and bumper cornering lamps on high beam at night](./11.png)

## Liveries and wheels

You can now choose a livery and its colors separately. Select one of five designs under **Skin**. Four use **Paint 1**, **Paint 2** and **Paint 3**. **Development Camo** keeps its black and white pattern.

- **Default liveries**
  - The WRC17 uses **Qlourie Motorsport WRT** in **Heritage WRT** colors. The Arctic version has no livery.
  - The Rally2 gravel and tarmac cars use **Meridian Rally Team** in **Xi 105** colors.
  - The Rally2 WRC Tribute uses **Astral Presentation** in **Heritage WRT** colors.
  - The RX1 and RX3 use **Qlourie Meridian RX** in **Crimson** colors.
  - The Rally2 WRC Kit and both generations of the Rally1 use **Development Camo**. The pattern continues across the center of the car. The rear wing stays in bare carbon fiber.

- **Paint and decals**
  - All five liveries now use pre-baked DDS textures instead of PNG files.
  - Choose from 33 factory colors and 14 three-color combinations. Try **Xi 105** for a white body with cobalt blue and yellow graphics.
  - Redrew the TerraStride logo on all four liveries with adjustable colors. Added sponsor decals to both sides, the hood, the tailgate and the rear bumper of the RX.
  - The QLOURIE and MOTORSPORT lettering on the hood of the **Astral Presentation** livery was too tall. I restored the original proportions of both lines.\
    ![QLOURIE MOTORSPORT lettering on the Astral Presentation hood](./12.png)
  - Replaced ASTRAL RX with QLOURIE on the hood of the **Qlourie Meridian RX** livery. Kept the badge above it and the Meridian logo below.\
    ![Badge and QLOURIE lettering on the Qlourie Meridian RX hood](./13.png)
  - Moved sponsor logos clear of the wider wheel arches. Adjusted the graphics around the door handles, front fenders and rear wing.
  - If a saved configuration loses its livery, select it again under **Skin** and save the configuration.
  - To make your own livery, start with the [Affinity file](../../livery_experimental/astral_liveries.af) and the [body panel guide](../../livery_experimental/guide.png).

- **Meridian CP wheels**
  - **Scheme-A** and **Scheme-B** use **Paint 2** for the colored sections. The black sections stay black. **Scheme-C** uses **Paint 2** for the entire rim.\
    ![Meridian CP wheel schemes with the same paint color](./14.png)
  - The standard RC15A gravel wheels are metallic gray. Changes to the body colors leave the roll cage and spare wheels unchanged.

- **Spare wheels**
  - Both the single and twin spares now use the new rims. I kept the rim details and simplified the black gravel, tarmac and snow tires. The spare snow tires have no studs.\
    ![Twin spare wheels, rims and straps with the tailgate open](./15.png)

## Chassis and tires

- **RX1 and RX3**
  - I tuned the TerraStride Flux HYB11 tires separately for each size. The RX1 uses 225/640R17 tires and the RX3 uses 205/620R17 tires. The sidewalls resist stretching and the tread flexes more easily. I also adjusted how the tread pattern and the load on each tire affect grip.
  - Adjusted camber and toe on both cars. On the RX3, camber is approximately −1.26° at the front and −0.81° at the rear. Rear toe is close to zero.
  - All three RX1 spring options are stiffer. The default front rate increased from 36.5 to 40.5 N/mm. The rear rate increased from 32.5 to 36.5 N/mm.
  - Retuned the RX1 dampers. The front and rear hydraulic bump stops now act over the last 30 mm of travel, down from 35 mm. Moved the front anti-roll bar links from position M to L.
  - Reduced the RX1’s rear torque split from 57% to 54%. Moved the handbrake pushrod to give more rear braking force for the same pull.

- **Rally cars**
  - Went one step stiffer on the springs for both Rally1 tarmac presets. Lowered the front and rear spring seats by 3 mm. The 2025 ICE uses 49 N/mm at the front and 44 N/mm at the rear. The 2022 hybrid uses 49 N/mm at both ends.
  - As I came out of the turn around the barrel, the tires gripped again sooner than I wanted. I softened the 235/40R18 TerraStride Vector tarmac tires slightly and reduced sliding friction. I also adjusted how grip changes with tire load. The Monte Carlo winter tires are unchanged.
  - Moved the front anti-roll bar links from position H to M on the standard Rally2 tarmac setup.
  - Adjusted front and rear compression damping on the Rally2 WRC Kit. Lowered the rear spring seats by 3 mm.
  - Adjusted the suspension stops on the Rally2 and WRC17 Croatia setups. Reduced the front ballast on the Rally2 Monte Carlo setup from 20 kg to 15 kg.

- Adjusted the front subframe damping. You can now adjust **Max Pedal Force** in steps of one percentage point.

- Updated the [5 setup sheets](../../README.md#setup-sheets) covering all 22 presets and the [RAx8 damper curves](../../datasheet/damping_curve_RAx8.xlsx).

## Engine and transmission

### RX3

**Was a peak torque range of 5500 to 7950 rpm a bit too wide for a front-wheel-drive car?**

I took a little torque out of the middle of the rev range. I just tried the RX3 again. **When I get back on the throttle out of a corner, the car is noticeably less likely to run wide!**

The vehicle selector now shows a peak torque range of **6300–7900 rpm**. Peak power is still **227 hp** and peak torque is still **204 Nm**.

### Turbo response when you lift and get back on the throttle

When you lift, the throttle closes while the turbo is still spinning fast. The cylinders take in less air. Some air can flow back through the compressor. That’s the flutter you hear.

**So why did it happen when I pressed the accelerator again?** Anti-lag keeps extra air flowing when you lift. Previously, the system started to reduce that flow before the cylinders could take in enough air. On the RX1, air even flowed backward through the compressor while the bypass valve was still open.

- On the Rally1, Rally2 and Rally2 WRC Kit, the system holds the throttle open until your pedal input alone lets enough air through.
- On the WRC17, WRC Tribute and RX1, a bypass sends fresh air directly to the exhaust. The valve now reduces that flow as the cylinders take in more air. I also adjusted the wastegate to keep turbo speed from dropping too quickly.

I repeated the same pedal inputs on the test bench. These figures cover only the moment I got back on the throttle after braking in second gear.

| Peak reverse flow through the compressor | Before | After |
| --- | ---: | ---: |
| RX1 | 51.9 g/s | 0 g/s |
| WRC17 | 40.5 g/s | 0 g/s |
| WRC Tribute | 35.2 g/s | 0 g/s |

In this test, none of the three cars triggered the extra flutter as I got back on the throttle. All three still triggered it when I lifted again.

### Differentials

- Added friction faces on each side of the front differential to resist differences in front wheel speed. Eleven presets went from 4 to 5 faces per side. Another 6 went from 5 to 6. The rear differentials are unchanged.
- The Rally2 and WRC17 Kenya presets keep 6 friction faces per side at the front. I changed the power ramp angle from 50° to 46° for more lock under acceleration.
- Slightly increased torque loss in the WRC17 active center differential.

### Other engine and transmission changes

- Corrected a rounding error in the transfer case and rear final drive ratios. The front and rear axles now have the same overall ratio. The console no longer shows repeated warnings about a mismatch.
- Adjusted sixth gear on the RX1 from 1.140 to 1.141.
- The Rally2 WRC Kit now makes **305 hp**, down from 307 hp. I adjusted the turbo model for the 33 mm restrictor. The WRC Tribute has its own ECU calibration to keep its previous output. The standard Rally2 with the 32 mm restrictor is unchanged.
- Adjusted the gasoline engine in the 2022 Rally1 hybrid. The vehicle selector now shows **380 hp and 444 Nm** for both gravel and tarmac setups.
- Reduced the stiffness of the clutch lock spring on the five-speed and six-speed sequential gearboxes.

### Launch control

On the WRC17, Rally2 and Rally1, launch preset 2 sets the torque limit to **90%** for gravel setups and **100%** for tarmac setups.

RX1 launch presets 1, 2 and 3 use **5700, 5900 and 6200 rpm** respectively. The three RX3 launch presets limit engine speed only. I lowered their default limits to **5500, 6000 and 6500 rpm** respectively.

If you released the handbrake just before the clutch engaged, the engine could go above the selected launch rpm. Launch control (LC) now keeps the launch rev limit active for up to 1 second after you release the handbrake.

1. Switch on LC at idle. The dash shows **LAUNCH STANDBY**. On turbo cars, the engine starts to skip some ignition events.
2. Pull the handbrake to the set threshold (40% by default). The dash shows **LAUNCH ARMED**. The ECU opens the throttle to at least 40% on the WRC17 and both generations of the Rally1. The minimum is 20% on the Rally2 and RX1.
3. Press the accelerator. On turbo cars, the target rpm increases with pedal travel. The RX3 uses the selected launch rpm directly.
4. At the selected launch rpm, the LC panel turns red and shows **RELEASE**. This also works when the ECU requests less than 100% throttle. At idle, the panel no longer turns red.
5. When you see **RELEASE**, release the handbrake and engage the clutch. The dash immediately returns to **STAGE**.

- If you hold the handbrake and engine speed stays below the launch limit for 1 second, the dash returns to **LAUNCH ARMED**.
- If you release the handbrake while **RELEASE** is on, you have 1 second to exceed **1.8 km/h**. Launch anti-lag stays active during this time on turbo cars.
- As soon as the car exceeds **1.8 km/h**, the launch rev limit and launch anti-lag stop. The launch torque limit stays active until **10 km/h**. The RX3 has only a launch rev limit.
- If 1 second passes and the car has not exceeded **1.8 km/h**, LC switches off and removes all launch limits.

### Engine controls

- The MAP button now reads its icon and color from the selected engine map. It updates when you change maps or the game refreshes the controls.
- The throttle controller now uses only the pedal curves in the ECU. Removed the duplicate curves from Lua.
- The electronic wastegate controller now converts the BOOST setting only at startup, on reset or when you adjust BOOST.
- Removed the old anti-lag calculation from the turbo model. All current anti-lag maps use turbo shaft speed to determine how much heat to add to the exhaust.

## Sound

### Engine and exhaust

I made the engine and exhaust samples from the same recording in REAPER. So why did the sound get thinner as I moved the camera?

Both tracks were exactly **4.8 seconds** long, but the firing pulses didn’t line up. I checked the off-throttle recording of the 1.6 L engine at 4000 rpm. In one section, the exhaust sound came **about 213 milliseconds** before the engine sound! When the two tracks played together, some frequencies canceled out.

I aligned all **156 pairs of samples** for the 1.6 L and 2.0 L engines. I also filled short gaps at the end of some off-throttle samples and smoothed the loop points.

Then I remembered something else. **I made separate recordings in Engine Simulator with the throttle open and closed!** The game mixes those recordings as you drive. At each rpm, I matched the firing pulses in the two recordings as closely as I could. I moved the off-throttle engine and exhaust tracks together to keep the two in phase.

- Increased engine and exhaust volume when you lift. Adjusted the mix of the on-throttle and off-throttle samples.
- Reduced muffling on the intake, exhaust and afterfire sounds. Turned down sustained exhaust pops.

### Gearshifts and turbo flutter

When I moved the replay camera away, the engine and exhaust got quieter. Why could I still hear every thump from the shifter?

I gave that sound its own volume curve with a maximum distance of **30 m**. Sometimes the game loaded the sound before it read the distance settings. The mod now checks those settings before it loads the shift sound as the car spawns. I also cut some of the midrange and kept the low-end punch.

- Turbo flutter volume now follows changes in intake pressure and airflow. Even a short pulse between video frames can trigger the sound. I also added 3 dB of gain.
- Replays now play flutter at the engine’s position using the recorded volume. Older replays without this data cannot reproduce the sound.

### Cockpit and other sounds

- Reduced the filtering of outside sounds in the cockpit. Type A POV1 and Type B POV now use interior audio.
- Moved the gear whine to the gearbox at the front of the car. The RX3 now uses the same sound source. Increased the volume of the whine on both the five-speed and six-speed gearboxes.
- Turned down the alternator whine in Type A POV1. The whine can start only above 1.8 km/h. Fade-in and fade-out each take 240 ms.
- Moved the sound source for pulling and releasing the handbrake. Changed the default horn from **Horn 06** to **Horn 09** on all presets.

## Misc

- Updated the thumbnails and engine output figures in the vehicle selector.

- Added the names of all five liveries in 13 languages. Corrected descriptions of the cars and suspension settings.

- **Dash and replays**
  - In Stage mode, the first shift light now comes on 500 rpm below the target shift point, up from 300 rpm. The target shift points are unchanged.
  - The Road and Stage pages now share the same warning lights and header icons. During launch control, the dash shows **TQ** and the torque limit as a percentage. On the RX3, it shows **RPM**.
  - The dash now shows the same LC messages in replays and while driving. The red LC panel follows the **RELEASE** message in both cases.
  - In Road mode, the rpm bar and the Rally1 hybrid battery charge now appear in replays that contain these readings.
