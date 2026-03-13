# Stick Dead Zones

The Sticks tab lets you fine-tune how your thumbstick input is processed before it reaches games. You can adjust dead zones, anti-dead zones, and response curves for each stick independently.

![Stick Dead Zones](images/pad-sticks.png)

---

## Overview

Every physical thumbstick has some amount of natural drift — small movements that happen even when you are not touching the stick. Dead zones filter out this unwanted input. PadForge gives you per-axis control over several parameters for each stick:

| Parameter | Range | What It Does |
|-----------|-------|--------------|
| **Dead Zone X / Y** | 0-100% | Input below this threshold is ignored (treated as centered). Removes stick drift. Set independently for horizontal (X) and vertical (Y) axes. |
| **Anti-Dead Zone X / Y** | 0-100% | Adds an initial offset to output so you immediately get non-zero movement when you push the stick past the dead zone. Set independently per axis. |
| **Linear** | 0-100% | Controls the response curve. 0% = fully curved (more precision near center), 100% = fully linear (even response across the entire range). |
| **Dead Zone Shape** | Dropdown | Selects the algorithm used to calculate the dead zone region (see below). |
| **Sensitivity X / Y** | Preset or Custom | Per-axis sensitivity curve that reshapes the response after dead zone processing (see below). |

---

## Per-Axis Control

Each thumbstick has independent Dead Zone, Anti-Dead Zone, Sensitivity Curve, and Max Range settings for the X axis (horizontal) and Y axis (vertical). This means you can, for example, set a larger dead zone on the Y axis if your stick drifts vertically but not horizontally, or apply a more aggressive sensitivity curve on one axis than the other. The **Linear** parameter is shared across both axes of each stick.

---

## Dead Zone Shape

The **Dead Zone Shape** dropdown selects the algorithm that determines how stick input within the dead zone region is handled. The default is Scaled Radial.

| Shape | Behavior |
|-------|----------|
| **Scaled Radial** (default) | Applies a circular dead zone and rescales the remaining range so output starts at zero just outside the dead zone edge. Provides smooth, natural-feeling movement in all directions. |
| **Radial** | Applies a circular dead zone without rescaling. Input jumps from zero to a non-zero value at the dead zone boundary. Simple but can feel abrupt. |
| **Axial** | Applies dead zones independently on each axis (X and Y). Creates a cross-shaped dead zone region. Movement along one axis is unaffected by the other axis. Good for games where you need precise horizontal or vertical movement without bleed. |
| **Hybrid** | Combines a circular dead zone in the center with axis-aligned wedge regions. The center circle kills all input, while the wedge regions snap diagonal movement to the nearest axis. Balances radial smoothness with axial precision. |
| **Sloped Scaled Axial** | Uses sloped wedge-shaped dead zone regions along each axis with rescaling applied. Provides axis-aligned filtering with a smoother transition at the boundaries than pure axial. |
| **Sloped Axial** | Uses sloped wedge-shaped dead zone regions along each axis without rescaling. Similar to Sloped Scaled Axial but without output normalization. |

The live preview updates in real time to show the shape of the dead zone region as you change the selection. Axial shapes display as a cross, radial shapes as a circle or ellipse, and sloped/hybrid shapes as wedge regions.

A reset button next to the dropdown restores the default (Scaled Radial).

![Stick settings showing dead zone shape dropdown and sensitivity curves](images/pad-sticks.png)

---

## Sensitivity Curves

Each stick has independent **Sensitivity X** and **Sensitivity Y** curve editors that let you reshape how stick deflection translates to output after dead zone processing. This gives you fine-grained control over precision and responsiveness on each axis independently.

### Preset Dropdown

Select a preset from the dropdown to instantly apply a predefined curve shape:

| Preset | Effect |
|--------|--------|
| **Linear** | No modification — output matches input 1:1. |
| **Smooth** | Gentle S-shaped curve that adds precision near center without sacrificing max output. |
| **Aggressive** | Amplifies small inputs — more responsive near center, reaches full output quickly. |
| **Instant** | Near-digital response — even a small deflection produces high output. Good for fast reactions. |
| **S-Curve** | Pronounced S-shape with extra precision at low deflection and a steep ramp near full deflection. |
| **Delay** | Output stays low until the stick is pushed further, then ramps up. Adds a "dead feel" at the start without being a true dead zone. |
| **Custom** | Appears automatically when you manually add or move control points on the curve editor. |

### Interactive Curve Editor

Below the preset dropdowns, two small curve charts appear side by side — one for the X axis and one for the Y axis. Each chart shows a line representing how input (horizontal axis of the chart) maps to output (vertical axis):

- **Double-click** anywhere on the chart to add a new control point.
- **Drag** an existing control point to reshape the curve.
- **Right-click** a control point to remove it.

When you manually edit control points, the preset dropdown automatically switches to "Custom."

A **reset button** next to each preset dropdown restores the curve to Linear (no modification).

The chart also shows a live indicator that tracks your stick's current position on the curve in real time, so you can see exactly where your input falls on the response curve as you move the stick.

---

## Center Offset Calibration

Some controllers have natural center drift — the stick rests slightly off-center even when not being touched. Instead of using a larger dead zone, you can calibrate the center offset so the dead zone is centered on the actual rest position.

### How to Calibrate

1. Leave the thumbstick untouched (resting position).
2. Click the **Calibrate Center** button in the stick section.
3. PadForge samples the raw hardware values for approximately 0.5 seconds and calculates the average offset.
4. The center offset is applied automatically to both X and Y axes.

After calibration, the dead zone circle in the live preview centers on the actual rest position, and the dot sits at true center when the stick is at rest.

### Manual Adjustment

Each stick shows separate center offset values for X and Y. These can be adjusted manually via slider or text input. Range: -100 to 100%.

---

## Max Range

Each stick has a **Max Range** setting per axis (X and Y independently) that controls how far you need to push the stick to reach full output.

If your controller's stick cannot physically reach the corners (common with some gamepads), the output will never hit 100% at full deflection. Reducing the max range ensures you can reach full output within your stick's actual physical travel.

| Max Range | Effect |
|-----------|--------|
| 100% | Default — full physical range required for full output |
| 80% | Full output reached at 80% physical deflection |
| 50% | Full output reached at half deflection |

Max range is applied per-axis after center offset and before dead zone processing.

---

## Per-Direction Max Range

Each stick axis supports independent max range values for each direction of travel. Instead of one range slider per axis, there are separate controls for:

- **Min Range X (Left)** — How far left you must push to reach full negative output
- **Max Range X (Right)** — How far right you must push to reach full positive output
- **Min Range Y (Down)** — How far down you must push to reach full negative output
- **Max Range Y (Up)** — How far up you must push to reach full positive output

All range from 1% to 100%, defaulting to 100%.

**When to use:** If one side of your stick doesn't reach full deflection (common with worn controllers), reduce that direction's max range so full output is reached earlier. For example, if the stick only reaches 80% to the right, set "Max Range X (Right)" to 80%.

---

## Live Preview

Next to the sliders, a preview shows:

- **The dead zone region** as a shaded shape in the center. When X and Y dead zones are equal, this is a circle. When they differ, it becomes a rectangle reflecting the independent per-axis thresholds. Any stick position within this region is treated as zero.
- **The output position** as a dot that moves in real time, showing the processed result after dead zone and response curve are applied.

This preview makes it easy to see exactly how your settings affect the stick's behavior. Push your stick around and watch the dot to find the right balance between drift elimination and responsiveness.

---

## Reset Buttons

Every setting row has a small **reset button** (circular arrow icon) on the right side. Click it to restore that individual setting to its default value. There is also a **Reset All** button at the top of each stick section that resets all settings for that stick at once (dead zone shape, center offsets, dead zones, anti-dead zones, linear, sensitivity curves, and max range).

---

## Setting Values

Each slider can be adjusted from 0% to 100% with **0.1% precision** (one decimal place). You can:

- **Drag the slider** for quick adjustment
- **Type a percentage** directly into the number field next to the slider
- **Type a digit value** into the second number field for hardware-level precision — values in raw axis units (0–32768) for exact dead zone boundaries

Changes take effect immediately — there is no apply button.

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

- **0 sticks** — The Sticks tab is empty.
- **1 stick** — Shows dead zone controls for Stick 1 only.
- **2 sticks** — Shows controls for Stick 1 and Stick 2 (same as Xbox 360 / DS4 presets).
- **3-4 sticks** — Shows controls for each additional stick (each stick uses 2 of the 8 available axes shared with triggers).

Each stick gets its own independent dead zone, anti-dead zone, and linear settings along with its own circular preview.

---

## Related Pages

- [[Button and Axis Mappings]] — Map physical stick axes to virtual outputs
- [[Trigger Dead Zones]] — Similar settings for triggers
- [[3D and 2D Visualization]] — See stick movement on the controller model
- [[Web Controller]] — Use any touchscreen device as a virtual controller via the browser
