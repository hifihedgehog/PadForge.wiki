# Stick Dead Zones

The Sticks tab controls how thumbstick input is processed before reaching games. Each stick has independent settings for dead zones, anti-dead zones, response curves, sensitivity, max ranges, and center offsets.

![Stick Dead Zones](images/pad-sticks.jpg)

---

## Parameter Reference

| Parameter | Range | Description |
|-----------|-------|-------------|
| **Dead Zone X / Y** | 0–100% | Input below this threshold is ignored. Removes stick drift. Set per axis. |
| **Anti-Dead Zone X / Y** | 0–100% | Minimum output the instant the stick crosses the dead zone. Defeats in-game dead zones. Set per axis. |
| **Linear** | 0–100% | Blends between the anti-dead zone curve (0%) and pure linear response (100%). Shared across both axes. |
| **Dead Zone Shape** | Dropdown | Geometric shape of the dead zone region — circle, cross, wedges, or hybrid. |
| **Sensitivity X / Y** | Preset or Custom | Per-axis curve applied after dead zone processing. Reshapes output across stick travel. |
| **Center Offset X / Y** | -100–100% | Shifts the dead zone center to match the stick's actual resting position. Applied first. |
| **Max Range X / Y** | 1–100% | Physical deflection treated as full output. Per-direction for asymmetric sticks. |

### Processing Order

1. **Center Offset** — corrects hardware drift
2. **Dead Zone** — zeroes input within the dead zone region
3. **Max Range** — caps input ceiling
4. **Sensitivity Curve** — reshapes response
5. **Anti-Dead Zone** — adds minimum output floor
6. **Linear** — blends between curved and linear response

---

## Dead Zone Shape

The shape dropdown selects the geometric algorithm for filtering stick input. The default is Scaled Radial.

### Scaled Radial (default)

Circular (or elliptical) dead zone. Output is **rescaled** so movement starts smoothly from zero at the dead zone edge and ramps to full output. No sudden jump at the boundary.

- **Best for:** Most games and players. Treats all directions equally, preserves diagonals, feels natural.
- **Example:** Third-person movement feels consistent whether pushing forward, sideways, or diagonally.

### Radial

Same circular region as Scaled Radial, but **without rescaling**. Output jumps to the raw magnitude when crossing the boundary.

- **Best for:** Raw stick feel with drift filtering only. Useful when the game already applies its own rescaling.

### Axial

Dead zones applied **independently per axis**. The region forms a cross (vertical and horizontal strips). Each axis is unaffected by the other.

- **Best for:** Games requiring precise single-axis movement — 2D platformers, top-down strategy, menu navigation.
- **Example:** In a side-scroller, vertical wobble does not bleed into horizontal movement.

### Hybrid

Two-stage algorithm. First, Scaled Radial eliminates center noise. Then, Sloped Scaled Axial adds wedge-shaped axis filtering on top. Combines smooth center behavior with axis-snapping precision.

- **Best for:** Competitive shooters needing clean center behavior and precise cardinal-direction tracking.
- **Example:** Tracking a target moving horizontally without vertical aim drift, while diagonals still feel natural.

### Sloped Scaled Axial

Wedge-shaped dead zone regions. The effective dead zone on each axis **grows** as the other axis deflects further. Pushing hard in one direction widens the dead zone on the perpendicular axis. Output is rescaled.

- **Best for:** Racing, flight sims — strong axis-locking for clean straight-line input.
- **Example:** Steering hard right filters out minor Y-axis wobble automatically.

### Sloped Axial

Same wedge regions as Sloped Scaled Axial, but **without rescaling**. Output may jump at the boundary.

- **Best for:** Same scenarios as Sloped Scaled Axial when the game handles its own rescaling.

### Visual Comparison

The live preview updates in real time as you change the shape:

| Shape | Preview |
|-------|---------|
| Scaled Radial / Radial | Circle (ellipse when X and Y differ) |
| Axial | Cross pattern |
| Sloped / Sloped Scaled / Hybrid | Wedge regions |

A reset button next to the dropdown restores Scaled Radial.

![Stick settings showing dead zone shape dropdown and sensitivity curves](images/pad-sticks.jpg)

---

## Anti-Dead Zone

Many games have built-in dead zones you cannot disable. Even after PadForge removes drift, the game may still ignore small inputs. Anti-Dead Zone solves this by guaranteeing a minimum output the instant the stick crosses PadForge's dead zone boundary.

### How It Works

With Anti-Dead Zone at 20%:

| Stick Position | Output |
|----------------|--------|
| Inside dead zone | 0% |
| Just past dead zone | Jumps to 20% |
| Full deflection | 100% |
| In between | Spread across 20–100% |

**Formula:** `output = antiDeadZone + (stickInput x (1 - antiDeadZone))`

### Recommended Values

| Anti-Dead Zone | Effect | Use When |
|----------------|--------|----------|
| **0%** | No offset — output starts at zero | Game has no internal dead zone |
| **5–10%** | Small boost past minor game dead zones | Slight sluggishness when first moving the stick |
| **15–25%** | Guarantees immediate response | Noticeable game dead zone eating small aim adjustments |
| **30–50%** | Significant initial jump | Very aggressive built-in dead zones (older titles, some ports) |

### Finding the Right Value

1. Set the dead zone just high enough to eliminate drift.
2. Slowly push the stick and watch the preview dot. If the dot moves but nothing happens in-game, the game's dead zone is eating your input.
3. Increase anti-dead zone in 5% increments until the game responds immediately.
4. Stop once the game responds — going higher compresses your usable range.

---

## Linear Response

The **Linear** slider blends between two response modes:

| Linear | Behavior |
|--------|----------|
| **0%** (default) | Output follows the anti-dead zone curve. More precision near center, compressed range near full deflection. |
| **25–50%** | Moderate blend — some curve remains. Good middle ground for precision and speed. |
| **75–100%** | Nearly or fully linear. Every millimeter of stick travel produces equal output change. Preferred by players who want direct muscle-memory-to-output translation. |

If anti-dead zone is at 0%, the Linear slider has no effect — the response is already linear.

---

## Sensitivity Curves

Each stick has independent **Sensitivity X** and **Sensitivity Y** curve editors. These reshape how deflection maps to output after dead zone processing.

### Presets

| Preset | Feel | Best For |
|--------|------|----------|
| **Linear** | 1:1 input-to-output. Predictable, consistent. | Raw control with no reshaping |
| **Smooth** | Extra precision near center, full output at edge | General-purpose — most games |
| **Aggressive** | Small inputs produce large output. Twitchy, responsive. | Fast reactions over fine control |
| **Instant** | Near-digital — small flick produces almost full output | Quick 180 turns, quick-scoping |
| **S-Curve** | Precision at low deflection, steep ramp at full | Competitive shooters — fine aim + fast turns |
| **Delay** | Output stays low until ~80% deflection, then surges | Sniping — extremely fine aim, slower quick movements |
| **Custom** | User-defined control points | Appears when you manually edit the curve |

### Interactive Curve Editor

Two curve charts appear side by side — one per axis. Input maps horizontally, output maps vertically.

- **Double-click** to add a control point
- **Drag** a control point to reshape the curve
- **Right-click** a control point to remove it

Editing control points switches the preset to "Custom." A reset button restores Linear.

A **live indicator dot** tracks your stick's current position on the curve in real time, showing the exact output value as you move the stick.

---

## Center Offset Calibration

Some controllers drift at rest — the stick's resting position is not at the electrical center. The typical fix is a larger dead zone, but that wastes usable range.

Center offset shifts the dead zone to the stick's actual resting position. This lets you use a smaller dead zone while fully eliminating drift. It is applied **before** all other processing.

### When to Use

- The raw readout shows a non-zero value at rest
- The preview dot sits off-center when the stick is untouched
- You need a larger-than-expected dead zone to stop drift
- The controller is worn or aged

### Automatic Calibration

1. Place the controller on a flat surface. Do not touch the stick.
2. Click **Calibrate Center** for that stick.
3. PadForge samples raw values for ~0.5 seconds (15 readings) and calculates the average offset.
4. Center offset X and Y are set automatically to negate the measured drift.

### Manual Adjustment

Each axis has a Center Offset slider ranging from -100% to +100%:

| Value | Effect |
|-------|--------|
| **Positive** | Shifts center right (X) or up (Y) |
| **Negative** | Shifts center left (X) or down (Y) |
| **0%** | No correction (default) |

---

## Max Range

Max Range controls how far you must push the stick to reach full (100%) output.

Many controllers cannot physically reach 100% deflection, especially in corners. Sticks may also lose range with wear. Reducing Max Range tells PadForge to treat a lower physical deflection as full output.

| Max Range | Effect |
|-----------|--------|
| **100%** | Default — full physical range required |
| **85%** | Full output at 85% deflection — good for sticks that cannot reach the corners |
| **70%** | Full output at 70% — limited travel or shorter throw preference |
| **50%** | Full output at half deflection — very sensitive |

### Finding the Right Value

1. Push the stick to its physical limit in each direction.
2. Note the highest raw percentage displayed.
3. Set Max Range to match. If the stick reaches 87%, set it to 87%.
4. Full stick push now produces 100% output.

---

## Per-Direction Max Range

Each axis supports **independent max range values for each direction**. This addresses asymmetric sticks — for example, pushing right reaches 95% but pushing left only reaches 82%.

| Control | Direction |
|---------|-----------|
| **Min Range X** | Leftward deflection |
| **Max Range X** | Rightward deflection |
| **Min Range Y** | Downward deflection |
| **Max Range Y** | Upward deflection |

All values range from 1–100%, defaulting to 100%.

### When to Use

- **Worn controllers** — one side has less spring-back than the other
- **Asymmetric hardware** — manufacturing variations in third-party controllers
- **Physical obstructions** — shell or grip limiting travel in one direction

### Setup

1. Push the stick fully in each direction, one at a time.
2. Note the raw percentage for each direction.
3. Set each direction's max range to match.
4. Verify the preview dot reaches the edge in all four directions.

---

## Live Preview

A circular preview panel next to the sliders shows processed stick output in real time.

- **Dead zone region** — shaded shape in the center matching the selected shape (circle, cross, or wedges)
- **Output dot** — shows the fully processed position after all stages are applied

### Using the Preview

| Task | What to Watch |
|------|---------------|
| Testing drift | Release the stick. If the dot is not centered, increase the dead zone or calibrate center offset. |
| Testing shape | Push slowly outward in various directions. Where the dot starts moving is the dead zone edge. |
| Testing sensitivity | Push smoothly from center to edge. Watch how quickly the dot accelerates. |
| Testing max range | Push to the physical limit. If the dot does not reach the preview edge, reduce max range. |

---

## Reset Buttons

Every setting row has a **reset button** (circular arrow icon) that restores the default value. A **Reset All** button at the top of each stick section resets all settings for that stick at once.

---

## Setting Values

Each slider supports **0.1% precision**. You can:

- **Drag the slider** for quick adjustment
- **Type a percentage** into the number field
- **Type a raw digit value** (0–32768) for hardware-level precision

Changes take effect immediately — no apply button.

---

## Recommended Settings by Genre

Starting points only. Every controller, game, and player differs — use the preview and in-game testing to fine-tune.

### First-Person / Third-Person Shooters

| Setting | Left Stick (Movement) | Right Stick (Aiming) |
|---------|-----------------------|----------------------|
| Dead Zone | 5–8% | 3–6% (as low as possible) |
| Anti-Dead Zone | 0–5% | 10–20% |
| Linear | 50–75% | 25–50% |
| Shape | Scaled Radial | Hybrid or Scaled Radial |
| Sensitivity | Linear or Smooth | S-Curve or Smooth |
| Max Range | Calibrate to stick | Calibrate to stick |

Movement sticks are forgiving. Aim sticks need the tightest dead zone for micro-adjustments. Anti-dead zone on the aim stick ensures the game responds to the smallest input. S-Curve provides a precision zone near center and fast turns at the edge. Hybrid shape helps hold pure horizontal tracking.

### Racing Games

| Setting | Left Stick (Steering) | Right Stick (Camera) |
|---------|-----------------------|----------------------|
| Dead Zone | 3–8% | 5–10% |
| Anti-Dead Zone | 0% | 0% |
| Linear | 0–25% | 50% |
| Shape | Sloped Scaled Axial or Scaled Radial | Scaled Radial |
| Sensitivity | Smooth or Delay | Linear |
| Max Range | Calibrate to stick | 100% |

Zero anti-dead zone avoids sudden jumps. Smooth or Delay curves add precision near center for gentle steering corrections. Sloped Scaled Axial locks onto pure left/right without vertical wobble.

### Flight Simulators

| Setting | Left Stick (Pitch/Roll) | Right Stick (Yaw/Throttle) |
|---------|-------------------------|----------------------------|
| Dead Zone | 2–5% (as low as possible) | 3–8% |
| Anti-Dead Zone | 0% | 0% |
| Linear | 0–25% | 25–50% |
| Shape | Scaled Radial | Scaled Radial or Axial |
| Sensitivity | Smooth or Delay | Smooth |
| Max Range | Calibrate to stick | Calibrate to stick |

Flight controls are highly sensitive — most time is spent making small corrections. Very low dead zones preserve the full analog range. Smooth or Delay curves provide a large precision zone near center.

### Platformers and Action Games

| Setting | Left Stick (Movement) | Right Stick (Camera) |
|---------|-----------------------|----------------------|
| Dead Zone | 8–15% | 8–15% |
| Anti-Dead Zone | 5–15% | 0–10% |
| Linear | 50–75% | 50% |
| Shape | Scaled Radial or Axial | Scaled Radial |
| Sensitivity | Linear or Aggressive | Linear |
| Max Range | 100% | 100% |

Platformers need instant response. Higher anti-dead zone and Aggressive sensitivity make the stick feel snappy. Axial shape works well for 2D platformers needing strict horizontal/vertical control without diagonal bleed.

### Strategy and Menu Navigation

| Setting | Left Stick (Cursor/Selection) |
|---------|-------------------------------|
| Dead Zone | 15–25% |
| Anti-Dead Zone | 10–20% |
| Linear | 75–100% |
| Shape | Axial |
| Sensitivity | Linear |
| Max Range | 100% |

Axial shape isolates each axis for clean up/down/left/right without diagonals. Higher dead zone prevents accidental inputs. Fully linear response makes cursor speed predictable.

---

## Custom DirectInput Sticks

When a slot uses DirectInput with the **Custom** preset, the Sticks tab dynamically adjusts based on **ThumbstickCount**:

| Thumbstick Count | Behavior |
|------------------|----------|
| 0 | Sticks tab is empty |
| 1 | Controls for Stick 1 only |
| 2 | Controls for Stick 1 and Stick 2 (same as Xbox 360 / DS4) |
| 3–4 | Additional sticks shown (each uses 2 of the 8 available axes shared with triggers) |

Each stick gets its own independent dead zone, anti-dead zone, linear settings, and circular preview.

---

## Related Pages

- [[Button and Axis Mappings]] — Map physical stick axes to virtual outputs
- [[Trigger Dead Zones]] — Similar settings for triggers
- [[3D and 2D Visualization]] — See stick movement on the controller model
- [[Web Controller]] — Use any touchscreen device as a virtual controller via the browser
