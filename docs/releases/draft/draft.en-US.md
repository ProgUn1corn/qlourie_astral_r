# Qlourie Astral R — Next update (draft)

**English** | [简体中文](./draft.zh-CN.md)

## Liveries and wheels

You can now choose a livery and its colors separately. Select one of five designs under **Skin**. Four use **Paint 1**, **Paint 2** and **Paint 3**. **Development Camo** keeps its black and white pattern.

- **Default liveries**
  - The WRC17 uses **Qlourie Motorsport WRT** in **Heritage WRT** colors. The Arctic version has no livery.
  - The Rally2 gravel and tarmac cars use **Meridian Rally Team** in **Xi 105** colors.
  - The Rally2 WRC Tribute uses **Astral Presentation** in **Heritage WRT** colors.
  - The RX1 and RX3 use **Qlourie Meridian RX** in **Crimson** colors.
  - The Rally2 WRC Kit and both generations of the Rally1 use **Development Camo**. The pattern continues across the center of the car. The rear wing stays in bare carbon fiber.

- **Paint and decals**
  - Choose from 33 factory colors and 14 three-color combinations. Try **Xi 105** for a white body with cobalt blue and yellow graphics.
  - Moved sponsor logos clear of the wider wheel arches. Adjusted the graphics around the door handles, front fenders and rear wing.
  - If a saved configuration loses its livery, select it again under **Skin** and save the configuration.
  - To make your own livery, start with the [Affinity file](../../livery_experimental/astral_liveries.af) and the [body panel guide](../../livery_experimental/guide.png).

- **Meridian CP wheels**
  - **Scheme-A** and **Scheme-B** use **Paint 2** for the colored sections. The black sections stay black. **Scheme-C** uses **Paint 2** for the entire rim.
  - The standard RC15A gravel wheels are metallic gray. Changes to the body colors leave the roll cage and spare wheels unchanged.

## Chassis and bodywork

- Adjusted the door stops to reduce springback when you open a door. The mechanism now pushes the tailgate open for 1.5 seconds instead of 1 second.

- Corrected the WRC17 shift paddle animation. The paddle turns about its pivot as the linkage moves back and forth.

- **Lights**
  - Moved the rear turn signals next to the white reverse lights. The lower red strips now serve as taillights and brake lights.
  - The turn signals cast less light on the road at night. Their range is 8 m at the front and 5 m at the rear.
  - The upper lamps on the lamp pod have a range of 600 m. The lower lamps reach 1000 m and the side lamps reach 300 m. Peak intensity is unchanged.

- Adjusted the suspension stops on the Rally2 and WRC17 Croatia setups. Updated the tread settings on both sizes of Terrastride Flux tires.

## Engine and transmission

### Engine output

- The Rally2 WRC Kit now makes **305 hp**, down from 307 hp. I adjusted the turbo model for the 33 mm restrictor. The WRC Tribute has its own ECU calibration to keep its previous output. The standard Rally2 with the 32 mm restrictor is unchanged.
- The RX3 now has less torque in the middle of the rev range. The peak torque range in the vehicle selector narrowed from 5500–7950 rpm to **6300–7900 rpm**. Peak power stays at **227 hp** and peak torque at **204 Nm**.

### Launch control

On the WRC17, Rally2 and Rally1, launch preset 2 sets the torque limit to **90%** for gravel setups and **100%** for tarmac setups.

If you released the handbrake just before the clutch engaged, the engine could go above the selected launch rpm. Launch control (LC) now keeps the launch rev limit active for up to 1 second after you release the handbrake.

1. Switch on LC at idle. The dash shows **LAUNCH STANDBY**. On turbo cars, the engine starts to skip some ignition events.
2. Pull the handbrake to the set threshold (40% by default). The dash shows **LAUNCH ARMED**. On turbo cars, the ECU opens the throttle to at least 20%.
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

## Misc

- **Sound**
  - The alternator whine fades in over 80 ms and fades out over 240 ms. Reduced the volume of sustained exhaust pops.

- Added the names of all five liveries in 13 languages. Corrected descriptions of the cars and suspension settings.

- **Dash in replays**
  - The dash now shows the same LC messages in replays and while driving. The red LC panel follows the **RELEASE** message in both cases.
  - In Road mode, the rpm bar and the Rally1 hybrid battery charge now appear in replays that contain these readings.
