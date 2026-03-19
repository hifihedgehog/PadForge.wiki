# Force Feedback

The Force Feedback tab controls how rumble and vibration from games gets sent to your physical controllers. You can adjust overall strength, per-motor balance, and test that everything is working.

![Force Feedback](images/pad-forcefeedback.jpg)

---

## Overview

When a game sends rumble commands to the virtual controller, PadForge forwards them to your physical controller. The Force Feedback tab lets you customize how that happens.

---

## Settings

### Overall Gain

The **Overall Gain** slider (0-100%) controls the master vibration strength. At 100%, the full rumble signal from the game is passed through. At 50%, all vibration is half strength. At 0%, rumble is completely disabled.

### Per-Motor Strength

Most controllers have two vibration motors:

- **Left Motor (Low-frequency)** — The heavy, rumbly motor. Typically used for large impacts, explosions, and engine vibrations.
- **Right Motor (High-frequency)** — The lighter, buzzy motor. Typically used for gunfire, subtle feedback, and UI haptics.

Each motor has its own strength slider (0-100%) so you can independently control the balance between them.

### Swap Motors

Enable the **Swap Motors** option to reverse which physical motor receives the left and right signals. This can be useful if a game's rumble feels backwards on your particular controller, or for creative effect tuning.

---

## Test Rumble

Click the **Test Rumble** button to send a short vibration pulse to your physical controller. This confirms that:

1. Your device supports rumble
2. PadForge is correctly forwarding force feedback
3. Your gain and motor strength settings produce the effect you want

---

## Live Motor Activity

Real-time activity bars show the current vibration intensity for each motor. When a game sends rumble commands, you can see the left and right motor bars respond in real time. This is helpful for visualizing what a game is doing and for tuning your strength settings.

---

## Haptic Fallback

Some controllers do not have traditional rumble motors but do support SDL haptic effects (such as certain arcade sticks or specialty controllers). PadForge automatically detects this and uses haptic feedback as a fallback:

- **LeftRight effects** are preferred when available (direct motor control)
- **Sine wave effects** are used as a secondary fallback
- **Constant force effects** are used as a last resort

This happens automatically — you do not need to configure anything. If your device supports neither rumble nor haptic effects, the Force Feedback tab will indicate that vibration is not available for that device.

---

## DirectInput Force Feedback

When a slot is set to DirectInput output, force feedback works through DirectInput instead of ViGEm:

- Games send DirectInput force feedback effects (ConstantForce, Sine, etc.) to the virtual device.
- PadForge receives these effects and translates them into rumble commands for your physical controller.
- Overall Gain, per-motor strength, and Swap Motors settings all apply.

The underlying vJoy driver includes full PID (Physical Interface Device) descriptor support, so DirectInput games can discover and use the force feedback capabilities of your virtual controller.

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| No vibration at all | Check that Overall Gain is above 0%. Click Test Rumble to verify your device supports it. |
| Vibration too weak | Increase Overall Gain and per-motor strength sliders. |
| Vibration too strong | Decrease Overall Gain or reduce individual motor strength. |
| Rumble feels reversed | Enable Swap Motors. |
| Rumble stops working intermittently | Make sure no other software (like Steam) is also trying to control the controller's vibration. |

---

## Directional Haptic Forces

For controllers that rely on haptic effects rather than native rumble motors, PadForge preserves the direction of force feedback effects rather than reducing them to a single magnitude value. This provides more accurate feedback:

- FFB effects include polar direction data (0--360 degrees) that indicates which direction a force should be felt.
- PadForge converts polar direction into a left/right motor split, so directional forces feel different depending on their angle. For example, a force aimed left produces stronger vibration in the left motor, and vice versa.
- This conversion is handled internally and applies automatically to any haptic-only device.

The result is that haptic devices receive more nuanced force feedback compared to a simple "vibrate at this strength" approach.

---

## Condition Effects

PadForge supports FFB condition effects, which are position- or velocity-dependent forces rather than constant forces:

| Effect | Description |
|--------|-------------|
| **Spring** | Pulls the input back toward a center point — strength increases with displacement |
| **Damper** | Resists motion — strength increases with velocity |
| **Friction** | Constant resistance to motion in any direction |
| **Inertia** | Resists changes in velocity — simulates mass |

These condition effects are received through the DirectInput FFB pipeline (via vJoy's HID PID descriptor) and processed through the same force feedback pipeline as other effect types. Games that use condition effects (common in racing and flight simulators) will have those effects forwarded to your physical controller alongside standard rumble and constant force effects.

---

## Audio Bass Rumble

PadForge can drive controller vibration from system audio. When enabled, it captures audio playing through your speakers, extracts bass frequencies, and converts them to rumble motor commands — creating audio-reactive haptic feedback that works with any game, music player, or video.

### Enabling Audio Rumble

1. Go to the **Force Feedback** tab for the device you want to configure
2. Check **Enable Audio Rumble**
3. Adjust the sliders to fine-tune the effect

### Settings

| Setting | Range | Default | Description |
|---------|-------|---------|-------------|
| **Sensitivity** | 1–20 | 4 | Multiplier for bass intensity. Higher values produce stronger rumble from quieter audio. |
| **Bass Cutoff** | 20–200 Hz | 80 | Low-pass filter cutoff. Lower values isolate only deep sub-bass (explosions); higher values include kick drums and bass guitar. Uses a steep 48dB/octave filter for precise frequency isolation. |
| **Left Motor** | 0–100% | 100% | Scale for the left (low-frequency) rumble motor. |
| **Right Motor** | 0–100% | 100% | Scale for the right (high-frequency) rumble motor. |

A real-time **Level** meter shows current bass energy so you can tune settings while audio plays.

### Tips

- Start with default sensitivity (4) and increase if rumble feels too weak
- Lower cutoff (40–60 Hz) for dramatic sub-bass only (explosions, thunder)
- Higher cutoff (100–150 Hz) for music-reactive rumble including bass guitar
- Audio rumble combines with game rumble — it fills gaps without fighting native force feedback
- Each device can have independent audio rumble settings
- Reset individual sliders with the reset button, or use **Reset All** to restore defaults

---

## Related Pages

- [[Button and Axis Mappings]] — Map your controller's inputs
- [[Trigger Dead Zones]] — Pair trigger adjustments with rumble tuning
- [[Troubleshooting]] — More help with rumble issues
