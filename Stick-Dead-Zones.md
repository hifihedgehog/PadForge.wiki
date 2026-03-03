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
