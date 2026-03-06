# Stick Dead Zones

The Sticks tab lets you fine-tune how your thumbstick input is processed before it reaches games. You can adjust dead zones, anti-dead zones, and response curves for each stick independently.

![Stick Dead Zones](images/pad-sticks.png)

---

## Overview

Every physical thumbstick has some amount of natural drift -- small movements that happen even when you are not touching the stick. Dead zones filter out this unwanted input. PadForge gives you per-axis control over three parameters for each stick:

| Parameter | Range | What It Does |
|-----------|-------|--------------|
| **Dead Zone** | 0-100% | Input below this threshold is ignored (treated as centered). Removes stick drift. |
| **Anti-Dead Zone** | 0-100% | Adds an initial offset to output so you immediately get non-zero movement when you push the stick past the dead zone. Ensures you can reach full output range. |
| **Linear** | 0-100% | Controls the response curve. 0% = fully curved (more precision near center), 100% = fully linear (even response across the entire range). |

---

## Per-Axis Control

Each thumbstick has independent Dead Zone and Anti-Dead Zone settings for the X axis (horizontal) and Y axis (vertical). This means you can, for example, set a larger dead zone on the Y axis if your stick drifts vertically but not horizontally. The **Linear** parameter is shared across both axes of each stick.

---

## Center Offset Calibration

Some controllers have natural center drift — the stick rests slightly off-center even when you are not touching it. Instead of setting a larger dead zone to compensate, you can calibrate the center offset so the dead zone is centered on the actual rest position of your hardware.

### How to Calibrate

1. Leave the thumbstick untouched (resting position).
2. Click the **Calibrate Center** button next to the stick.
3. PadForge samples the raw hardware values for approximately 0.5 seconds (15 frames) and calculates the average offset.
4. The center offset is applied automatically to both X and Y axes.

After calibration, the dead zone circle in the live preview will be centered on the actual rest position of your stick, and the dot will sit at true center when the stick is at rest.

### Center Offset Values

Each axis shows its current center offset value. These can also be adjusted manually if needed. A value of 0 means no offset (theoretical center matches hardware center).

---

## Max Range

Each axis has a **Max Range** setting (0-100%) that controls how far you need to push the stick to reach full output.

If your controller's stick cannot physically reach the corners (common with some gamepads), the output will never hit 100% even at full deflection. Reducing the max range ensures you can reach full output within your stick's actual physical travel.

| Max Range | Effect |
|-----------|--------|
| 100% | Default — full physical range required for full output |
| 80% | Full output reached at 80% physical deflection |
| 50% | Full output reached at half deflection (very sensitive) |

Max range is applied per-axis (X and Y independently), after center offset and before dead zone processing.

---

## Live Circular Preview

Next to the sliders, a circular preview shows:

- **The dead zone region** as a shaded circle in the center. Any stick position within this circle is treated as zero.
- **The output position** as a dot that moves in real time, showing the processed result after dead zone and response curve are applied.

This preview makes it easy to see exactly how your settings affect the stick's behavior. Push your stick around and watch the dot to find the right balance between drift elimination and responsiveness.

---

## Setting Values

Each slider can be adjusted from 0% to 100%. You can:

- **Drag the slider** for quick adjustment
- **Type a value** directly into the number field next to the slider for precise control

Changes take effect immediately -- there is no apply button.

---

## Recommended Starting Points

| Use Case | Dead Zone | Anti-Dead Zone | Linear |
|----------|-----------|----------------|--------|
| Minimal drift, precise control | 5-10% | 0% | 50% |
| Noticeable drift (older controller) | 15-25% | 10-15% | 50% |
| Shooters (fast response) | 5-10% | 15-25% | 75-100% |
| Flight / racing (smooth curves) | 5% | 0% | 25-50% |

---

## Custom DirectInput Sticks

When a slot is set to DirectInput with the **Custom** preset, the Sticks tab dynamically shows dead zone controls for each thumbstick based on the **ThumbstickCount** setting:

- **0 sticks** -- The Sticks tab is empty.
- **1 stick** -- Shows dead zone controls for Stick 1 only.
- **2 sticks** -- Shows controls for Stick 1 and Stick 2 (same as Xbox 360 / DS4 presets).
- **3-4 sticks** -- Shows controls for each additional stick (each stick uses 2 of the 8 available axes shared with triggers).

Each stick gets its own independent dead zone, anti-dead zone, and linear settings along with its own circular preview.

---

## Related Pages

- [[Button and Axis Mappings]] -- Map physical stick axes to virtual outputs
- [[Trigger Dead Zones]] -- Similar settings for triggers
- [[3D and 2D Visualization]] -- See stick movement on the controller model
- [[Web Controller]] -- Use any touchscreen device as a virtual controller via the browser
