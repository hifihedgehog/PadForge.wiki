# Stick Dead Zones

The Sticks tab lets you fine-tune how your thumbstick input is processed before it reaches games. You can adjust dead zones, anti-dead zones, response curves, sensitivity curves, max ranges, and center offsets for each stick independently.

![Stick Dead Zones](images/pad-sticks.jpg)

---

## Overview

Every physical thumbstick has some amount of natural drift — small movements that register even when you are not touching the stick. Dead zones filter out this unwanted noise. PadForge provides full per-axis control over the entire stick processing pipeline:

| Parameter | Range | What It Does |
|-----------|-------|--------------|
| **Dead Zone X / Y** | 0-100% | Input below this threshold is ignored (treated as centered). Removes stick drift. Set independently for horizontal (X) and vertical (Y) axes. |
| **Anti-Dead Zone X / Y** | 0-100% | Guarantees a minimum output level the instant you push the stick past the dead zone, defeating a game's own internal dead zone. Set independently per axis. |
| **Linear** | 0-100% | Blends between the anti-dead zone curve (0%) and a pure linear response (100%). Controls how evenly output is distributed across the stick's range. |
| **Dead Zone Shape** | Dropdown | Selects the geometric shape of the dead zone region — circle, cross, wedges, or a hybrid (see below). |
| **Sensitivity X / Y** | Preset or Custom | Per-axis sensitivity curve applied after dead zone processing. Reshapes how much output you get at each point of stick deflection. |
| **Center Offset X / Y** | -100 to 100% | Shifts the dead zone center to match your stick's actual resting position. Applied before everything else. |
| **Max Range X / Y** | 1-100% | Sets how far you need to push the stick to reach full output. Per-direction (left/right, up/down) for asymmetric sticks. |

### Processing Order

PadForge processes stick input in this exact order:

1. **Center Offset** — Shifts the raw input to correct for hardware drift
2. **Dead Zone** — Zeroes out input within the dead zone region (shape-dependent)
3. **Max Range** — Caps the input ceiling so full output is reachable
4. **Sensitivity Curve** — Reshapes the response via the curve editor
5. **Anti-Dead Zone** — Adds a minimum output floor
6. **Linear** — Blends between the anti-dead zone curve and pure linear

---

## Per-Axis Control

Each thumbstick has independent Dead Zone, Anti-Dead Zone, Sensitivity Curve, and Max Range settings for the X axis (horizontal) and Y axis (vertical). This means you can, for example, set a larger dead zone on the Y axis if your stick drifts vertically but not horizontally, or apply a more aggressive sensitivity curve on one axis than the other. The **Linear** parameter is shared across both axes of each stick.

---

## Dead Zone Shape

The **Dead Zone Shape** dropdown selects the geometric algorithm that determines how stick input within the dead zone region is handled. The shape you choose changes both the region where input is ignored and how the remaining output is distributed. The default is Scaled Radial.

### Scaled Radial (default)

Creates a circular (or elliptical, when X and Y dead zones differ) dead zone region. All input within the circle is zeroed, and the output is **rescaled** so that movement starts smoothly from zero at the edge of the dead zone and ramps up to full output at the max range boundary. There is no sudden jump when you cross the dead zone boundary.

**Best for:** Most games and most players. This is the standard dead zone shape used by consoles and most controller software. It treats all directions equally, preserves diagonal movement, and feels natural. If you are not sure which shape to pick, leave it on Scaled Radial.

**Practical example:** In a third-person game, you want to walk in any direction — forward, sideways, or at an angle — and have the speed feel consistent. Scaled Radial ensures that pushing the stick at 45 degrees does not feel faster or slower than pushing it straight up.

### Radial

Same circular dead zone region as Scaled Radial, but **without rescaling**. When your input crosses the dead zone boundary, the output jumps immediately to whatever the raw magnitude was at that point instead of starting from zero.

**Best for:** Situations where you want the raw feel of the stick with just drift filtering. Some players prefer the instant "snap" to movement speed. Can be useful when a game already applies its own dead zone and rescaling, so you do not want PadForge to double-rescale the output.

**Practical example:** A game that already has its own dead zone and response curve built in. You only want PadForge to kill drift, not reshape the response. Radial removes the noise without changing the feel of the remaining range.

### Axial

Applies dead zones **independently on each axis**. The dead zone region looks like a cross (vertical and horizontal strips), not a circle. Movement along the X axis is completely unaffected by the Y axis and vice versa.

**Best for:** Games where you need precise movement along exactly one axis at a time — pure horizontal panning or pure vertical aiming — without any bleed from the other axis. Top-down strategy games, 2D platformers, or menu navigation where you want strict axis isolation.

**Practical example:** In a 2D side-scroller, you want left/right movement to ignore any vertical wobble in your thumbstick. With Axial, tilting the stick slightly upward while pushing right does not accidentally add vertical input. Each axis is filtered on its own.

### Hybrid

A two-stage algorithm. First, a Scaled Radial dead zone eliminates center noise (the circular region). Then, a Sloped Scaled Axial pass is applied on top of the radial output, adding wedge-shaped filtering along each axis. The result is a shape that combines the smooth center filtering of a circle with the axis-snapping precision of wedges.

**Best for:** Competitive shooters and any game where you want both clean center behavior and the ability to make precise cardinal-direction movements. The radial stage removes drift, and the sloped stage helps you hold exactly horizontal or exactly vertical when you need to.

**Practical example:** In a first-person shooter, you want smooth crosshair movement in all directions but also the ability to track a target moving purely horizontally without your aim drifting up or down. Hybrid suppresses the minor axis when you are moving mostly along one axis, while still feeling natural for diagonal movement.

### Sloped Scaled Axial

Uses wedge-shaped dead zone regions along each axis. The unique characteristic is that the effective dead zone on each axis **grows based on how far the other axis is deflected**. When the stick is near center in both axes, the dead zone is small. When one axis has a large value, the dead zone on the other axis widens, making it easier to lock onto that cardinal direction. Output is rescaled for a smooth ramp.

**Best for:** Racing games, flight simulators, and other scenarios where you want strong axis-locking behavior — the more you push one direction, the harder it is to accidentally introduce input on the other axis. Helps maintain clean straight-line steering.

**Practical example:** In a racing game, you are steering hard right but your thumb is slightly above center on the Y axis. With Sloped Scaled Axial, that Y-axis wobble is filtered out because the X axis is at a high value, widening the Y dead zone. The result is cleaner steering inputs.

### Sloped Axial

Same wedge-shaped dead zone regions as Sloped Scaled Axial, but **without rescaling**. The output can jump when crossing the dead zone boundary, similar to the difference between Radial and Scaled Radial.

**Best for:** Same scenarios as Sloped Scaled Axial, but when you prefer the raw stick magnitude without PadForge smoothing the transition. Useful when a game already handles its own rescaling.

### Visual Comparison

The live preview updates in real time to show the shape of the dead zone region as you change the selection:
- **Radial / Scaled Radial** shapes display as a circle (or ellipse when X and Y dead zones differ)
- **Axial** displays as a cross (horizontal and vertical strips)
- **Sloped / Sloped Scaled / Hybrid** shapes display as wedge regions

A reset button next to the dropdown restores the default (Scaled Radial).

![Stick settings showing dead zone shape dropdown and sensitivity curves](images/pad-sticks.jpg)

---

## Anti-Dead Zone

Many games have their own built-in dead zones that you cannot disable. This means that even after PadForge removes your stick's drift and rescales the output, the game might still ignore small inputs because they fall within the game's internal dead zone.

**Anti-Dead Zone solves this.** It adds a guaranteed minimum output level the instant your stick crosses PadForge's dead zone boundary. Instead of the output starting at 0% and ramping up, it starts at the anti-dead zone percentage and ramps from there to 100%.

### How It Works

With Anti-Dead Zone set to 20%:
- Stick inside dead zone: output = 0% (unchanged)
- Stick just barely past the dead zone: output immediately jumps to 20%
- Stick at full deflection: output = 100%
- Everything in between is spread across the 20%-100% range

The output formula is: **output = antiDeadZone + (stickInput x (1 - antiDeadZone))**

### Practical Values

| Anti-Dead Zone | Effect | When to Use |
|----------------|--------|-------------|
| **0%** | No offset — output starts at zero past the dead zone | Game has no internal dead zone, or you do not notice any "dead feeling" at the start of stick travel |
| **5-10%** | Small boost — helps break through minor game dead zones | Most games with small built-in dead zones. A safe starting point if you feel a slight sluggishness when first moving the stick |
| **15-25%** | Moderate boost — guarantees immediate response | Shooters or action games where a noticeable game dead zone eats your small aiming adjustments. Makes the stick feel more responsive |
| **30-50%** | Large boost — significant initial jump | Games with very aggressive built-in dead zones (older titles, some console ports). Only use this high if lower values do not solve the problem, as it compresses the rest of your range |

### Finding the Right Value

1. Set your dead zone just high enough to eliminate drift.
2. Slowly push the stick and watch the live preview dot. If the dot moves but nothing happens in-game, the game's internal dead zone is eating your input.
3. Increase anti-dead zone in small increments (5% at a time) until you see an immediate in-game response when the stick crosses PadForge's dead zone.
4. Stop increasing once the game responds — going higher than necessary compresses your usable range and makes fine control harder.

---

## Linear Response

The **Linear** slider controls how the output is distributed across the stick's range. It blends between two response modes:

### At 0% (Default — Curved Response)

The output follows the anti-dead zone curve. If anti-dead zone is set to a non-zero value, the output starts at that offset and ramps up with a characteristic curved shape. Small stick movements produce proportionally smaller output changes near the beginning of travel. This provides more precision near center at the cost of a slightly compressed range near full deflection.

### At 100% (Fully Linear Response)

The output is spread perfectly evenly across the entire stick range. Moving the stick 50% of the way always produces exactly 50% output (after dead zone). There is no curved acceleration — every millimeter of stick travel produces the same amount of output change. If anti-dead zone is also set, Linear at 100% effectively bypasses the curve that anti-dead zone introduces and makes the response a straight line.

### Values In Between

The slider smoothly blends between these two behaviors. At 50%, the output is halfway between the curved and linear responses. Higher values make the response feel more even and predictable. Lower values preserve more of the anti-dead zone curve.

### Practical Guidance

| Linear | Feel | When to Use |
|--------|------|-------------|
| **0%** | Default curved response with anti-dead zone shaping | When you want anti-dead zone to do its job with the intended curve shape |
| **25-50%** | Moderate blend — some curve remains | General gaming — good middle ground for precision and speed |
| **75-100%** | Nearly or fully linear — even response | When you want perfectly predictable, uniform stick behavior with no acceleration curve. Preferred by some competitive players who want muscle memory to translate directly to output |

**Note:** If anti-dead zone is at 0%, the Linear slider has no visible effect because there is no curve to blend away from — the response is already linear.

---

## Sensitivity Curves

Each stick has independent **Sensitivity X** and **Sensitivity Y** curve editors that let you reshape how stick deflection translates to output after dead zone processing. This gives you fine-grained control over precision and responsiveness on each axis independently.

### Preset Dropdown

Select a preset from the dropdown to instantly apply a predefined curve shape:

| Preset | Curve Data | In-Game Feel |
|--------|------------|--------------|
| **Linear** | Straight diagonal line | No modification — output matches input 1:1. Every millimeter of stick travel produces the same amount of change. Predictable and consistent, but no extra precision in any region. Good default if you want raw control. |
| **Smooth** | Gentle dip below the diagonal at 50% input | Adds extra precision for small stick movements (near center) while still reaching full output at the edge. Small adjustments feel more controlled, and large movements still reach max speed. You will notice that the first half of stick travel produces less output than the second half. Great all-rounder for most games. |
| **Aggressive** | Sharp rise above the diagonal at 50% input | Amplifies small inputs — even a slight push produces a large output. The stick feels very "twitchy" and responsive. Large movements reach full output quickly. Good for fast reactions where speed matters more than precision, such as quickly snapping to a target. Can be hard to control for fine movements. |
| **Instant** | Near-vertical jump at 10% input, then almost flat | Near-digital response — a small flick produces almost full output. Feels like an on/off switch with a tiny analog ramp. Good for fast 180-degree turns, quick-scoping, or any scenario where you want maximum speed with minimal stick travel. Very little fine control. |
| **S-Curve** | S-shape: below diagonal at 30%, above at 70% | Extra precision at low deflection (fine aiming) combined with a steep ramp near full deflection (fast turns). The middle range transitions smoothly between the two. Feels like having two gears — a slow precision mode near center and a fast mode near the edge. Popular for competitive shooters. |
| **Delay** | Stays low until 80% input, then ramps steeply | Output stays very low for most of the stick travel, then surges up near the end. Creates a large "precision zone" where you have extremely fine control, but you need to push the stick almost all the way to get fast movement. Good for sniping or any scenario requiring very fine aim, but makes quick movements harder. |
| **Custom** | User-defined | Appears automatically when you manually add or move control points on the curve editor. |

### Interactive Curve Editor

Below the preset dropdowns, two small curve charts appear side by side — one for the X axis and one for the Y axis. Each chart shows a line representing how input (horizontal axis of the chart) maps to output (vertical axis):

- **Double-click** anywhere on the chart to add a new control point.
- **Drag** an existing control point to reshape the curve.
- **Right-click** a control point to remove it.

When you manually edit control points, the preset dropdown automatically switches to "Custom."

A **reset button** next to each preset dropdown restores the curve to Linear (no modification).

The chart also shows a **live indicator dot** that tracks your stick's current position on the curve in real time. As you move the stick, you can see exactly where your input falls on the response curve and what output value it produces. This makes it easy to test and tweak your curve while playing.

---

## Center Offset Calibration

Some controllers have natural center drift — the stick's resting position is not exactly at the electrical center. You can see this when the raw position display shows non-zero values even with your hands off the controller.

The typical fix is to increase the dead zone until it covers the drift, but that wastes usable range. **Center offset calibration is a better solution.** It shifts the dead zone to be centered on your stick's actual resting position, so you can use a smaller dead zone while still eliminating drift completely.

Center offset is applied **before** all other processing (dead zone, max range, sensitivity, etc.).

### When to Use Center Offset

- Your stick shows a non-zero raw value at rest (check the "X: / Y:" readout on the Sticks tab)
- You see the live preview dot sitting slightly off-center when the stick is untouched
- You need a dead zone larger than expected to stop drift, and you want to reclaim that range
- You have a worn or older controller where the potentiometers have drifted with age

### Automatic Calibration

1. Place the controller on a flat surface and do not touch the thumbstick.
2. Click the **Calibrate Center** button for that stick.
3. PadForge samples the raw hardware values for approximately 0.5 seconds (15 readings) and calculates the average offset.
4. The center offset values for X and Y are set automatically to negate the measured drift.

After calibration, the dead zone region in the live preview re-centers on the actual rest position, and the dot should sit at true center when the stick is untouched.

### Manual Adjustment

Each stick shows separate Center Offset X and Center Offset Y values. These can be adjusted manually via slider or text input. The range is -100% to +100%, where:
- A **positive offset** shifts the center to the right (X) or up (Y)
- A **negative offset** shifts the center to the left (X) or down (Y)
- **0%** means no correction (default)

Manual adjustment is useful if the automatic calibration does not quite nail the center, or if you want to intentionally bias the stick's center point for a specific use case.

---

## Max Range

Each stick has a **Max Range** setting per axis that controls how far you need to push the stick to reach full (100%) output.

### Why Max Range Matters

Many controllers cannot physically reach 100% deflection on every axis, especially in the corners. Some sticks have a circular gate that limits diagonal travel, while others lose range with age and wear. If your stick tops out at 85% hardware deflection, you can never reach full output with the default 100% max range setting.

Reducing max range tells PadForge: "treat this physical deflection as full output." The output is remapped from the dead zone to the max range boundary, so 100% output is always achievable within your stick's actual travel.

### How It Works

| Max Range | Effect |
|-----------|--------|
| **100%** | Default — full physical range required for full output |
| **85%** | Full output reached at 85% physical deflection — good for sticks that cannot quite reach the corners |
| **70%** | Full output at 70% deflection — useful for sticks with limited travel or players who prefer a shorter throw |
| **50%** | Full output at half deflection — makes the stick very sensitive, as the entire output range is compressed into half the physical travel |

### Finding the Right Value

1. Push the stick to its physical limit in each direction.
2. Watch the raw percentage display on the Sticks tab.
3. Note the highest value you can reach. If it is 87%, set Max Range to 87%.
4. Now full stick push will produce 100% output.

---

## Per-Direction Max Range

Each stick axis supports **independent max range values for each direction of travel**. This addresses the common situation where one side of a stick reaches further than the other — for example, pushing right reaches 95% but pushing left only reaches 82%.

Each axis has two controls:

- **Min Range X (Left)** — Max range for leftward deflection
- **Max Range X (Right)** — Max range for rightward deflection
- **Min Range Y (Down)** — Max range for downward deflection
- **Max Range Y (Up)** — Max range for upward deflection

All values range from 1% to 100%, defaulting to 100%.

### When to Use Per-Direction Range

- **Worn controllers**: A stick that has been pushed right thousands of times may have less spring-back on that side. If the left side reaches 92% but the right only reaches 78%, set Min Range X to 92% and Max Range X to 78%.
- **Asymmetric hardware**: Some third-party controllers have manufacturing variations where one direction has slightly less travel.
- **Physical limitations**: If a controller shell or thumb grip physically prevents full deflection in one direction.

### How to Set Up

1. Push the stick fully in each direction (left, right, up, down) one at a time.
2. Note the raw percentage for each direction.
3. Set each direction's max range to match what your stick can actually reach.
4. Verify in the live preview that the dot reaches the edge of the display in all four directions.

---

## Live Preview

Next to the sliders, a circular preview panel shows the processed stick output in real time:

- **The dead zone region** is displayed as a shaded shape in the center. Its appearance matches the currently selected dead zone shape:
  - Scaled Radial / Radial: a filled circle (or ellipse when X and Y dead zones differ)
  - Axial: a cross pattern (horizontal and vertical strips)
  - Sloped / Hybrid: wedge-shaped regions
- **The output dot** moves within the preview, showing the fully processed output position after all stages (center offset, dead zone, max range, sensitivity curve, anti-dead zone, and linear) are applied.

### How to Use the Preview

- **Testing drift**: Let go of the stick and watch the dot. If it is not sitting at center, increase the dead zone or calibrate the center offset.
- **Testing dead zone shape**: Push the stick slowly outward in various directions. Watch where the dot starts moving — that is the edge of the dead zone region. Try different shapes and see how they affect movement at different angles.
- **Testing sensitivity**: Push the stick smoothly from center to edge. Watch how quickly or slowly the dot accelerates. Compare different sensitivity presets to see the difference.
- **Testing max range**: Push the stick to its physical limit. If the dot does not reach the edge of the preview circle, reduce the max range until it does.

---

## Reset Buttons

Every setting row has a small **reset button** (circular arrow icon) on the right side. Click it to restore that individual setting to its default value. There is also a **Reset All** button at the top of each stick section that resets all settings for that stick at once (dead zone shape, center offsets, dead zones, anti-dead zones, linear, sensitivity curves, and max range).

---

## Setting Values

Each slider can be adjusted from 0% to 100% with **0.1% precision** (one decimal place). You can:

- **Drag the slider** for quick adjustment
- **Type a percentage** directly into the number field next to the slider
- **Type a digit value** into the second number field for hardware-level precision — values in raw axis units (0-32768) for exact dead zone boundaries

Changes take effect immediately — there is no apply button.

---

## Recommended Settings by Game Genre

These are starting points. Every controller, game, and player is different — use the live preview and in-game testing to fine-tune from here.

### First-Person Shooters (FPS / TPS)

The goal is fast target acquisition combined with precise fine aiming.

| Setting | Left Stick (Movement) | Right Stick (Aiming) |
|---------|-----------------------|----------------------|
| Dead Zone | 5-8% | 3-6% (as low as possible without drift) |
| Anti-Dead Zone | 0-5% | 10-20% (bypass game's aim dead zone) |
| Linear | 50-75% | 25-50% |
| Shape | Scaled Radial | Hybrid or Scaled Radial |
| Sensitivity | Linear or Smooth | S-Curve or Smooth |
| Max Range | Calibrate to your stick | Calibrate to your stick |

**Why:** Movement sticks are forgiving — a little drift is not noticeable. Aiming sticks need the tightest dead zone possible for micro-adjustments. Anti-dead zone on the aim stick ensures the game responds to your smallest input. S-Curve on the aim stick gives you a precision zone near center for fine aim and fast turns at the edge. Hybrid shape on the aim stick helps hold pure horizontal tracking.

### Racing Games

The goal is smooth, precise steering with no jitter.

| Setting | Left Stick (Steering) | Right Stick (Camera, if used) |
|---------|-----------------------|-------------------------------|
| Dead Zone | 3-8% | 5-10% |
| Anti-Dead Zone | 0% | 0% |
| Linear | 0-25% | 50% |
| Shape | Sloped Scaled Axial or Scaled Radial | Scaled Radial |
| Sensitivity | Smooth or Delay | Linear |
| Max Range | Calibrate to your stick | 100% |

**Why:** Steering needs to be smooth and gradual. Zero anti-dead zone avoids sudden jumps at the start of input. Smooth or Delay curves add extra precision near center for gentle steering corrections. Sloped Scaled Axial on the steering axis helps lock onto pure left/right without vertical wobble. Low linear keeps the curved feel for more precision at small angles.

### Flight Simulators

The goal is maximum precision for gentle inputs with full range available for aggressive maneuvers.

| Setting | Left Stick (Pitch/Roll) | Right Stick (Yaw/Throttle, if used) |
|---------|-------------------------|--------------------------------------|
| Dead Zone | 2-5% (as low as possible) | 3-8% |
| Anti-Dead Zone | 0% | 0% |
| Linear | 0-25% | 25-50% |
| Shape | Scaled Radial | Scaled Radial or Axial |
| Sensitivity | Smooth or Delay | Smooth |
| Max Range | Calibrate to your stick | Calibrate to your stick |

**Why:** Flight controls are highly sensitive — you spend most of your time making small corrections, and sudden movements can stall or spin the aircraft. Very low dead zones preserve the full analog range. Smooth or Delay curves give you a large precision zone near center for gentle pitch and roll adjustments. Zero anti-dead zone and low linear keep the response gradual and predictable.

### Platformers and Action Games

The goal is responsive movement with clean directional control.

| Setting | Left Stick (Movement) | Right Stick (Camera) |
|---------|-----------------------|----------------------|
| Dead Zone | 8-15% | 8-15% |
| Anti-Dead Zone | 5-15% | 0-10% |
| Linear | 50-75% | 50% |
| Shape | Scaled Radial or Axial | Scaled Radial |
| Sensitivity | Linear or Aggressive | Linear |
| Max Range | 100% | 100% |

**Why:** Platformers need instant response — you press a direction and expect immediate movement. Higher anti-dead zone and Aggressive sensitivity help the stick feel snappy. Axial shape can be useful for 2D platformers where you want strict horizontal/vertical control without diagonal bleed. Higher linear values keep the response predictable for timed jumps and precision movement.

### Strategy and Menu Navigation

The goal is clean directional input without accidental diagonals.

| Setting | Left Stick (Cursor/Selection) |
|---------|-------------------------------|
| Dead Zone | 15-25% |
| Anti-Dead Zone | 10-20% |
| Linear | 75-100% |
| Shape | Axial |
| Sensitivity | Linear |
| Max Range | 100% |

**Why:** Menu navigation typically wants pure up/down/left/right without diagonals. Axial shape isolates each axis completely. Higher dead zone prevents accidental inputs. Higher anti-dead zone ensures immediate response when you do push the stick. Fully linear response makes cursor speed predictable.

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
