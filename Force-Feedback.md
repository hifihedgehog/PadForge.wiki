# Force Feedback

The Force Feedback tab controls rumble and vibration. Adjust overall strength, balance each motor, test feedback, or generate vibration from system audio.

![Force feedback settings with motor strength sliders and test button](images/pad-forcefeedback.png)

The tab is shown on every slot type, including Keyboard+Mouse and MIDI. Those types do not emit force feedback upstream to games, but the tab is still meaningful: Audio Rumble feeds into the same combined-vibration buffer that gets routed to whatever physical device is mapped to the slot, and the per-(slot, device) scaling (Overall, Left, Right, Swap Motors) applies on the way out. **Test Rumble** fires haptics on the currently-selected device only — not every device on the slot — so you can verify a specific pad's settings without rumbling the others. A Keyboard+Mouse slot with Audio Rumble enabled still vibrates whichever controller is selected in its assigned-devices dropdown.

The Force Feedback tab is **per (slot, device)**. Each physical pad mapped to the slot carries its own Overall / Left / Right / Swap / Audio Rumble settings. Selecting a different device in the assigned-devices dropdown re-binds the tab to that device's configuration.

---

## How Rumble Works

Most controllers have two vibration motors:

| Motor | Character | Typical Use |
|-------|-----------|-------------|
| **Left (low-frequency)** | Heavy, deep thump | Explosions, collisions, engine vibration |
| **Right (high-frequency)** | Light, sharp buzz | Gunfire, road texture, UI feedback |

Games blend both motors for varied effects. A wall collision slams the left motor while gently buzzing the right for debris. A machine gun pulses the right motor rapidly while leaving the left idle.

---

## Rumble Signal Flow

Games never talk to your physical controller directly:

1. **Game** sends rumble to PadForge's virtual controller (Xbox, PlayStation, or Extended).
2. **PadForge** receives the left and right motor values.
3. **Your settings** are applied: gain, per-motor strength, motor swap.
4. **PadForge** forwards the adjusted rumble to your physical controller.

This runs at PadForge's polling rate (hundreds of times per second), so feedback feels instantaneous.

### Multi-Slot Rumble

When one physical controller is assigned to multiple virtual slots, PadForge takes the highest motor value from any active slot. No rumble signals are lost.

---

## Rumble Settings

| Setting | Range | Default | Description |
|---------|-------|---------|-------------|
| **Overall Gain** | 0–100% | 100% | Master vibration strength. Scales both motors equally. 0% disables rumble. |
| **Left Motor** | 0–100% | 100% | Low-frequency motor strength. |
| **Right Motor** | 0–100% | 100% | High-frequency motor strength. |
| **Swap Motors** | On/Off | Off | Reverses which physical motor receives left vs. right signals. Useful when rumble feels backwards. |

---

## Test Rumble

Click **Test Rumble** to send a short vibration pulse to your physical controller. Confirms your device supports rumble, PadForge is forwarding correctly, and your settings produce the desired effect. The button label uses full-contrast text (BaseHighBrush) for readability in both light and dark themes.

When multiple physical devices share a slot, the test pulse targets only the device you are configuring.

---

## Live Motor Activity

The real-time **Motor Activity** bars show current vibration intensity for each motor as games send rumble commands (left bar = low-frequency, right bar = high-frequency). Bar backgrounds use theme-aware colors (ChromeMediumLow in light mode, BaseLow in dark mode) for consistent visibility.

Use them to:

- See which motor a game favors and how intense its signals are
- Tune strength settings by watching how adjustments scale the output
- Confirm audio bass rumble is firing when expected

---

## Haptic Fallback

Some devices (racing wheels, arcade sticks, flight sticks) lack rumble motors but support haptic force feedback. PadForge detects these automatically and translates rumble into haptic effects.

Strategy priority:

| Priority | Strategy | Behavior |
|----------|----------|----------|
| 1st | **Left/Right effects** | Two independent vibration channels, closest to dual-motor rumble |
| 2nd | **Sine wave effects** | Periodic vibration. Slow oscillation for heavy motor, fast buzz for light. |
| 3rd | **Constant force effects** | Steady force matching the strongest motor signal. Less nuanced but still usable. |

No configuration needed. If a device supports neither rumble nor haptics, vibration is skipped.

### Directional Forces

For haptic devices (wheels, joysticks), PadForge preserves force direction instead of collapsing it to a single value:

- **Joysticks** with 2+ haptic axes receive true 2D directional forces. A leftward force produces stronger feedback on the left side.
- **Racing wheels** with a single axis receive forces projected onto the steering axis. A rightward force pushes the wheel clockwise, leftward pushes counterclockwise.

Directional forces apply to constant, ramp, and all periodic effect types (sine, square, triangle, sawtooth up/down). If a device lacks a requested effect type, PadForge falls back to scalar rumble.

---

## Condition Effects

Condition effects are position- or velocity-dependent forces used in racing and flight sims. Unlike constant rumble, they react to how you move your controller or wheel.

| Effect | Feel | Common Use |
|--------|------|------------|
| **Spring** | Centering force, stronger farther from center | Wheel self-centering, joystick return-to-neutral |
| **Damper** | Speed-dependent resistance | Hydraulic steering simulation |
| **Friction** | Constant resistance in any direction | Road surface feel |
| **Inertia** | Resistance to speed changes | Heavy steering column or flight yoke mass |

Overall Gain scales condition effect intensity. These effects work best with force feedback wheels and joysticks; standard gamepads receive them as simplified rumble.

---

## Extended (HID PID) Force Feedback

When a slot uses **Extended** output, force feedback flows through the HID PID 1.0 pipeline:

- Games send DirectInput effects (constant force, sine, ramp, sawtooth, condition effects) to the Extended virtual controller via its HID PID descriptor.
- PadForge decodes the effect blocks and translates them into rumble or haptic commands for your physical controller.
- All settings (Overall Gain, per-motor strength, Swap Motors) apply normally.

The Extended virtual controller advertises full PID FFB capability. DirectInput games discover and use it automatically.

---

## Sony Report 0x01 Rumble Passthrough

When a slot uses **PlayStation** output (DualShock 4 or DualSense) and the source physical device is itself a DS4 or DualSense, PadForge passes Sony Report 0x01 through HIDMaestro instead of remapping the rumble signal.

- Game writes left/right rumble to the virtual DualShock 4 or DualSense.
- HIDMaestro forwards the output report to the source device verbatim, including rumble bytes.
- Vibration fires on the physical Sony controller with the same character the game intended, so the source device feels rumble identical to using it directly.

The same passthrough path also delivers gyroscope, accelerometer, touchpad, and battery state from the source device into the virtual PlayStation output, so games receive the live sensor stream alongside the game-driven rumble.

---

## Audio Bass Rumble

PadForge generates controller vibration from any system audio (games, music, video). It captures audio via Windows loopback, isolates bass with a steep 48 dB/octave low-pass filter, and converts bass energy into motor speed. The result is vibration that pulses in sync with bass-heavy sounds.

Audio bass rumble **combines with game rumble**: PadForge uses whichever signal is stronger at any moment. Audio rumble fills gaps during cutscenes, menus, or quiet gameplay where native rumble is absent.

PadForge follows your default audio output device automatically. Switching outputs (e.g., speakers to headphones) requires no reconfiguration.

### Enabling Audio Rumble

1. Open the **Force Feedback** tab for the desired controller slot.
2. Check **Enable Audio Rumble**.
3. Adjust sliders while audio plays and watch the Level meter to fine-tune.

### Settings

| Setting | Range | Default | Description |
|---------|-------|---------|-------------|
| **Sensitivity** | 1.0–20.0 | 4.0 | Bass intensity multiplier. Higher = stronger rumble from quieter audio. |
| **Bass Cutoff** | 20–200 Hz | 80 Hz | Low-pass filter cutoff. Lower = deep sub-bass only; higher = wider bass range. |
| **Left Motor** | 0–100% | 100% | Audio-driven low-frequency motor scale. |
| **Right Motor** | 0–100% | 100% | Audio-driven high-frequency motor scale. |

The real-time **Level** meter shows current bass energy as audio plays.

### Practical Scenarios

| Scenario | Sensitivity | Bass Cutoff | Notes |
|----------|-------------|-------------|-------|
| Action games without native rumble | 4.0 | 80 Hz | Increase sensitivity if rumble feels subtle |
| Music listening | 6–8 | 100–150 Hz | Picks up kicks and bass guitar. Right motor at 50% for deeper feel. |
| Movies and video | 4.0 | 40–60 Hz | Isolates deep cinematic rumble (thunder, explosions, LFE) |
| Racing games with weak rumble | 4.0 | 40–60 Hz | Adds engine rumble and collision impacts from game audio |
| Horror / atmospheric games | 2–3 | 30–50 Hz | Subtle vibrations from ambient bass drones |

---

## Constant Force

A per-device override that drives a continuous force on the assigned physical device until the user toggles it off. Configured as a **toggle** + a **2D grid** plus signed X / Y sliders below the grid; click or drag inside the grid to set the direction and strength of the force vector. The grid origin is centered, with the dot's distance from center setting magnitude and its angle setting direction (0 → +1 vertical = forward, 0 → +1 horizontal = right).

**Override-with-resume rule.** While the toggle is on, PadForge keeps applying the configured force as long as no game or program is sending non-zero force to that device-slot pair. The moment a game sends any non-zero rumble or PID effect, the game's force takes over; the moment the game returns to silence, the constant force resumes. Macro rumble layers via `max()` ahead of constant force, so a macro pulse behaves the same as game force for resume purposes.

**Routing.**
- **FFB-capable devices (wheels, joysticks)** receive a real `DICONSTANTFORCE` through the existing `SetDirectionalHapticForces` pipeline. Single-axis devices (wheels) project the angle onto the steering axis exactly like the DXSDK FFConst sample.
- **Rumble-only devices (Xbox-style pads, generic gamepads)** get a quadrant motor mapping: `|Y|` drives the heavy / low-frequency motor, `|X|` drives the light / high-frequency motor, with a half-bleed across so diagonals engage both.
- **Sony pads (DualShock 4 / DualSense / DualSense Edge)** route through the `UserEffectsDispatcher` per-device rumble pump (the dispatcher remains the sole writer of effect packets to Sony pads — `SDL_RumbleJoystick` is never reintroduced for those).

**Persistence.** Per-device, per-slot. Stored in `PadSetting` as `ConstantForceEnabled`, `ConstantForceX`, `ConstantForceY`. Survives PadForge restarts.

**Use case.** Centered originally for issue #29: a real wheel mapped to a virtual Xbox controller for a game that doesn't speak DirectInput, where the wheel needs a centering pull that the game itself cannot send. Set X / Y to point at the wheel's resting position and the wheel returns to center between corrections.

The Motor Activity meter on the FFB tab reflects the constant force when it's the active source — what you see on the meter is what the device receives.

---

## Reset Controls

Each slider has an individual **reset button** that restores its default. **Reset All** restores everything in its section:

- **Rumble Reset All**: Gain 100%, both motors 100%, Swap Motors off
- **Audio Rumble Reset All**: Disabled, sensitivity 4.0, cutoff 80 Hz, both motors 100%
- **Constant Force Reset All**: Toggle off, X = 0, Y = 0

---

## Tips

- **Start with defaults.** 100% gain passes through exactly what the game sends. Only reduce if vibration is too strong.
- **Watch the motor activity bars.** During gameplay, see which motor a game favors, then adjust.
- **Lower the right motor for less buzz.** 60-80% keeps deep thumps while softening high-frequency buzz.
- **Tune during gameplay, not just Test Rumble.** Real games use varied patterns the test pulse cannot replicate.
- **Audio rumble works alongside game rumble.** It only activates when bass exceeds the game's own signal.
- **Each device gets independent settings.** Tune force feedback per controller on each slot.
- **Use Extended output for racing wheels.** Condition effects and directional forces are only available through the HID PID pipeline.

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| No vibration at all | Verify Overall Gain > 0%. Click Test Rumble to confirm device support. |
| Vibration too weak | Increase Overall Gain and per-motor sliders. |
| Vibration too strong | Decrease Overall Gain or individual motor strength. |
| Rumble feels reversed | Enable Swap Motors. |
| Rumble stops intermittently | Check that no other software (Steam Input, etc.) is competing for vibration. |
| Audio rumble not working | Confirm audio plays through your default output. Check Level meter. Increase sensitivity if it barely moves. |
| Audio rumble too aggressive | Reduce sensitivity or lower bass cutoff. |
| Wheel FFB feels wrong | Use an Extended output slot, not Xbox or PlayStation. |
| Condition effects feel weak | Increase Overall Gain. Condition effects scale with it. |

---

## Related Pages

- [[Controller Slots]]: Create and configure virtual controllers
- [[Button and Axis Mappings]]: Map your controller's inputs
- [[Stick Deadzones]]: Thumbstick deadzone and response curves
- [[Trigger Deadzones]]: Pair trigger adjustments with rumble tuning
- [[Devices]]: Check device rumble and haptic capabilities
- [[Troubleshooting]]: More help with rumble issues
