# Qlourie Astral R — Next update (draft)

**English** | [简体中文](./draft.zh-CN.md)

**This update focuses on the 3D model.** Some small flaws were easy to miss from a fixed camera angle. They stood out as the reflections moved from the door handles to the rear wheel arches.

## Bodywork and cockpit

- **Body panels**
  - Fixed a break in the reflection along the top of each door handle. Removed a dark patch along the bottom edge of each door.
  - Smoothed the reflections above the rear wheel arches. I moved a few vertices and kept the original mesh layout.

- **Doors and tailgate**
  - Added pull handles inside both doors. Click the inside or outside handle to open or close the door.
  - The doors now spring out less when you release the latch. The revised door stops slightly reduce the maximum opening angle and springback.
  - Closing both doors at once could break the buffer beams at the latches. I fixed this on both doors.
  - The mechanism now pushes the tailgate open for 1.5 seconds instead of 1 second.

- **Onboard camera and steering wheel**
  - Want the view from between the seats that you see on rally broadcasts? Select **Type A** under **Onboard Camera**, then switch to **POV2**.
  - I moved the camera between the seats and tilted it down. I increased the field of view from 40° to 69°. You can now see the road, both side windows, the steering wheel and the center console in the same shot.
  - Added a camera mount on the roll cage. Type A and Type B share the same mount. The view from Type B is unchanged.
  - Rebuilt the coiled cable behind the steering wheel. Corrected the WRC17 shift paddle animation. The paddle turns about its pivot as the linkage moves back and forth.

- **Lights**
  - Moved the rear turn signals next to the white reverse lights. The lower red strips now serve as taillights and brake lights.
  - After a reload with **Ctrl+R**, the taillights sometimes turned black. With the lights on, only a thin strip was visible. I made the lenses opaque and kept the glossy finish. When you release the brake, the full surface of each taillight now returns to normal brightness.
  - Added the missing materials for both rear turn signals when they are off.
  - The turn signals cast less light on the road at night. Their range is 8 m at the front and 5 m at the rear.
  - The upper lamps on the lamp pod have a range of 600 m. The lower lamps reach 1000 m and the side lamps reach 300 m. Peak intensity is unchanged.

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
  - Redrew the Terrastride logo on all four liveries with adjustable colors. Added sponsor decals to both sides, the hood, the tailgate and the rear bumper of the RX.
  - Moved sponsor logos clear of the wider wheel arches. Adjusted the graphics around the door handles, front fenders and rear wing.
  - If a saved configuration loses its livery, select it again under **Skin** and save the configuration.
  - To make your own livery, start with the [Affinity file](../../livery_experimental/astral_liveries.af) and the [body panel guide](../../livery_experimental/guide.png).

- **Meridian CP wheels**
  - **Scheme-A** and **Scheme-B** use **Paint 2** for the colored sections. The black sections stay black. **Scheme-C** uses **Paint 2** for the entire rim.
  - The standard RC15A gravel wheels are metallic gray. Changes to the body colors leave the roll cage and spare wheels unchanged.

## Chassis and tires

- **RX1 and RX3**
  - I adjusted the Terrastride Flux tires separately for each size. The RX1 uses 225/640R17 tires and the RX3 uses 205/620R17 tires. The sidewalls are stiffer in tension, and the tread flexes more easily.
  - Adjusted camber and toe on both cars. On the RX3, camber is approximately −1.26° at the front and −0.81° at the rear. Rear toe is close to zero.
  - All three RX1 spring options are stiffer. The default front rate increased from 36.5 to 40.5 N/mm. The rear rate increased from 32.5 to 36.5 N/mm. Adjusted the dampers, anti-roll bars and torque split between the front and rear axles.
  - Updated the [RX setup sheet](../../setup/setup_sheet_rx.xlsx).

- **Rally cars**
  - Adjusted front and rear compression damping on the Rally2 WRC Kit. Lowered the rear spring seats by 3 mm.
  - Adjusted the suspension stops on the Rally2 and WRC17 Croatia setups. Reduced the front ballast on the Rally2 Monte Carlo setup from 20 kg to 15 kg.

- Adjusted the front subframe damping.

## Engine and transmission

### RX3

**Was a peak torque range of 5500 to 7950 rpm a bit too wide for a front-wheel-drive car?**

I took a little torque out of the middle of the rev range. I just tried the RX3 again. **When I get back on the throttle out of a corner, the car is noticeably less likely to run wide!**

The vehicle selector now shows a peak torque range of **6300–7900 rpm**. Peak power is still **227 hp** and peak torque is still **204 Nm**.

### Other engine and transmission changes

- Corrected a rounding error in the transfer case and rear final drive ratios. The front and rear axles now have the same overall ratio. The console no longer shows repeated warnings about a mismatch.
- The Rally2 WRC Kit now makes **305 hp**, down from 307 hp. I adjusted the turbo model for the 33 mm restrictor. The WRC Tribute has its own ECU calibration to keep its previous output. The standard Rally2 with the 32 mm restrictor is unchanged.
- Adjusted the gasoline engine in the 2022 Rally1 hybrid. The vehicle selector now shows **380 hp and 444 Nm** for both gravel and tarmac setups.
- Reduced the stiffness of the clutch lock spring on the five-speed and six-speed sequential gearboxes.

### Launch control

On the WRC17, Rally2 and Rally1, launch preset 2 sets the torque limit to **90%** for gravel setups and **100%** for tarmac setups.

The three RX3 launch presets limit engine speed only. I lowered the default limits for presets 1, 2 and 3 to **5500, 6000 and 6500 rpm** respectively.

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
- Removed the old anti-lag calculation from the turbo model. All current anti-lag maps use turbo shaft speed and the heat added to the exhaust. The settings are unchanged.

## Sound

I made the engine and exhaust samples from the same recording in REAPER. So why did the sound get thinner as I moved the camera?

Both tracks were exactly **4.8 seconds** long, but the firing pulses didn’t line up. I checked the off-throttle recording of the 1.6 L engine at 4000 rpm. In one section, the exhaust sound came **about 213 milliseconds** before the engine sound! When the two tracks played together, some frequencies canceled out.

I aligned all **156 pairs of samples** for the 1.6 L and 2.0 L engines. I also filled short gaps at the end of some off-throttle samples and smoothed the loop points.

- Reduced the filtering of outside sounds in the cockpit.
- Moved the gear whine to the gearbox at the front of the car. The RX3 now uses the same sound source. Increased the volume of the whine on both the five-speed and six-speed gearboxes.
- The alternator whine can start only above 1.8 km/h. Fade-in and fade-out each take 240 ms. Reduced the volume of sustained exhaust pops.

## Misc

- Updated the thumbnails and engine output figures in the vehicle selector.

- Added the names of all five liveries in 13 languages. Corrected descriptions of the cars and suspension settings.

- **Dash and replays**
  - In Stage mode, the first shift light now comes on 500 rpm below the target shift point, up from 300 rpm. The target shift points are unchanged.
  - The Road and Stage pages now share the same warning lights and header icons. During launch control, the dash shows **TQ** and the torque limit as a percentage. On the RX3, it shows **RPM**.
  - The dash now shows the same LC messages in replays and while driving. The red LC panel follows the **RELEASE** message in both cases.
  - In Road mode, the rpm bar and the Rally1 hybrid battery charge now appear in replays that contain these readings.
