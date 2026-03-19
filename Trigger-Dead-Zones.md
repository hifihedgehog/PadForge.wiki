# Trigger Dead Zones

The Triggers tab lets you control how your trigger input is processed. You can set a dead zone floor, a maximum range ceiling, an anti-dead zone, and a sensitivity curve for each trigger independently.

![Trigger Dead Zones](images/pad-triggers.jpg)

---

## Overview

Triggers are single-axis inputs that typically range from fully released (0%) to fully pressed (100%). Unlike thumbsticks, which are bidirectional (negative to positive), triggers only travel in one direction. Dead zone settings let you control what portion of that physical range maps to the virtual output, and sensitivity curves let you reshape the response feel.

---

## Floor and Ceiling (The Range Slider)

Each trigger has a **range slider** with two handles that define the active physical range:

### Floor (left handle) -- Dead Zone

The floor sets the dead zone. Any physical trigger value below this point is treated as 0% output.

**What it solves:** Trigger drift. Many controllers, especially older or well-used ones, report a small non-zero value even when the trigger is fully released. Setting a floor of 5-10% ignores that false input.

**Example:** You set the floor to 8%. Your trigger reports 3% when resting because of wear. PadForge treats anything below 8% as zero, so the game sees no input until you actually start pressing.

### Ceiling (right handle) -- Max Range

The ceiling sets the maximum range. Your physical trigger only needs to reach this point to register as 100% output.

**What it solves:** Triggers that do not reach full physical travel, or a desire for a "hair trigger" effect where the trigger maxes out early.

**Example:** You set the ceiling to 60%. Now the moment your physical trigger reaches 60% of its travel, the game sees 100% output. The remaining 40% of physical travel is ignored. This is a hair trigger setup.

### How rescaling works

The output is always linearly rescaled between the floor and ceiling, so you always get the full 0-100% virtual output range within your chosen physical range. In the example above (floor 8%, ceiling 60%):

- Physical 8% = Virtual 0%
- Physical 34% = Virtual 50%
- Physical 60% = Virtual 100%
- Physical below 8% = Virtual 0% (dead zone)
- Physical above 60% = Virtual 100% (clamped)

---

## Anti-Dead Zone

The **Anti-Dead Zone** slider (0-100%) solves a specific problem: the "dead feeling" that occurs right at the edge of a dead zone.

### The problem

Many games have their own internal dead zones. When PadForge applies a dead zone floor and then rescales to 0-100%, the output starts at exactly 0% right at the floor edge. But if the game also has a 10% dead zone, your trigger needs to travel past PadForge's floor AND the game's dead zone before anything happens. This creates a combined dead zone that feels unresponsive.

### What anti-dead zone does

Anti-dead zone adds an immediate jump to the output the moment the trigger moves past the floor. Instead of the output starting at 0% and gradually climbing, it jumps directly to the anti-dead zone percentage.

**Example:** You set anti-dead zone to 15%. The moment your physical trigger crosses the floor, the virtual output jumps to 15% instead of starting at 0%. From there it climbs normally to 100%. This compensates for the game's internal dead zone, making the trigger feel more responsive at the start of its travel.

### How much to set

- **0%** (default) -- No jump. Output starts at 0% and climbs linearly. Fine when the game has no internal dead zone.
- **5-15%** -- Compensates for typical in-game dead zones. Good starting point.
- **20-30%** -- Aggressive compensation. Use this for triggers that feel sluggish.
- **50%+** -- Very aggressive. The trigger feels almost digital (on/off) at light press.

---

## Sensitivity Curve

Each trigger has its own **Sensitivity Curve** editor that reshapes how trigger deflection translates to output. The sensitivity curve is applied after the floor, ceiling, and anti-dead zone processing.

Think of it as a transfer function: the horizontal axis is your physical trigger position (after dead zone and range processing), and the vertical axis is the final output sent to the game.

### Preset Dropdown

Select a preset to apply a predefined curve shape:

| Preset | What it does | Best for |
|--------|-------------|----------|
| **Linear** | No modification -- output matches input 1:1. A straight diagonal line. | General use. What you get by default. |
| **Smooth** | Gentle curve that adds precision at light press without sacrificing max output. The curve is slightly flattened at the bottom. | Games where you want fine control at low trigger values but still need full output at full press. |
| **Aggressive** | Amplifies small inputs -- reaches high output with less trigger travel. The curve rises steeply at the start. | When you want a trigger that responds quickly to light presses. Shooters where you want to reach firing threshold faster. |
| **Instant** | Near-digital response -- even a very light press produces high output. Almost a step function. | Triggers used as binary buttons (fire/don't fire). Not ideal for analog control. |
| **S-Curve** | Precision at light press (flat at bottom) with a steep ramp near full press (steep at top). | Driving games where you want fine throttle control at low speed but quick ramp to full power. |
| **Delay** | Output stays low until the trigger is pressed further, then ramps up steeply. The curve is flat at the bottom and steep later. | When you want a larger dead area before the trigger "kicks in." Racing games where early trigger travel should barely register. |
| **Custom** | Appears automatically when you manually edit control points. | When none of the presets match your preference. |

### Interactive Curve Editor

A curve chart appears to the right of the trigger settings. The chart shows how input (horizontal) maps to output (vertical):

- **Double-click** on the chart to add a new control point.
- **Drag** a control point to reshape the curve.
- **Right-click** a control point to remove it.
- A **live indicator** (dot) tracks your trigger's current position on the curve in real time, so you can see exactly where you are on the curve as you press the trigger.

When you manually edit control points, the preset dropdown switches to "Custom."

A **reset button** next to the preset dropdown restores the curve to Linear (straight diagonal).

![Trigger settings with sensitivity curve and range controls](images/pad-triggers.jpg)

---

## Recommended Settings by Game Genre

### Racing games (gradual throttle and brake)

You want fine analog control over the accelerator and brake. Small trigger movements should produce small speed changes.

| Setting | Left Trigger (Brake) | Right Trigger (Throttle) |
|---------|---------------------|--------------------------|
| Floor | 0-5% | 0-5% |
| Ceiling | 100% | 100% |
| Anti-Dead Zone | 0-5% | 0-5% |
| Sensitivity Curve | **S-Curve** or **Smooth** -- keeps low-speed control precise, ramps up to full at the end | **S-Curve** or **Smooth** |

The key for racing is keeping the full physical range available and using a curve that gives you precision at partial press.

### Shooters (hair trigger for firing)

You want the fire trigger to reach full output as fast as possible. Every millisecond of trigger travel before the gun fires is wasted time.

| Setting | Left Trigger (Aim) | Right Trigger (Fire) |
|---------|--------------------|--------------------|
| Floor | 0-5% | 0% |
| Ceiling | 80-100% | 40-60% |
| Anti-Dead Zone | 10-15% | 15-25% |
| Sensitivity Curve | **Linear** or **Smooth** | **Aggressive** or **Instant** |

Set the right trigger ceiling low (50-60%) so you only need to press halfway to fire. Pair with Aggressive sensitivity so even a light press sends a high value. For the aim trigger (if aiming is analog), keep the range wider for more control.

### Platformers and action games

Triggers are often used as binary buttons (jump, dash, ability). You want them to feel snappy.

| Setting | Both Triggers |
|---------|---------------|
| Floor | 5-10% |
| Ceiling | 70-80% |
| Anti-Dead Zone | 10-20% |
| Sensitivity Curve | **Aggressive** |

### Flight sims (smooth analog throttle)

You want maximum precision across the entire trigger range.

| Setting | Throttle Trigger |
|---------|-----------------|
| Floor | 0% |
| Ceiling | 100% |
| Anti-Dead Zone | 0% |
| Sensitivity Curve | **Linear** |

Keep everything at default and let the full physical range map 1:1 to the virtual range.

---

## Reset Buttons

Every setting row has a small **reset button** on the right side to restore that setting to its default value. A **Reset All** button at the top of each trigger section resets everything for that trigger at once (range, anti-dead zone, and sensitivity curve).

---

## Setting Values

All sliders support **0.1% precision** (one decimal place). Each setting row has two input fields:

- **Percentage field** -- Type a value like 12.5 for 12.5%. This is the human-friendly way to set values.
- **Digit field** -- Type a raw axis unit value (0-65535) for hardware-level precision. This maps directly to the 16-bit unsigned range triggers use internally. For reference: 0 = 0%, 32768 = 50%, 65535 = 100%.

Changes take effect immediately -- you can watch the Live Value Bar change as you adjust settings.

---

## Live Value Bar

A real-time value bar and numeric readout sit below the settings for each trigger. The bar shows the current trigger output after all processing (floor, ceiling, anti-dead zone, and sensitivity curve).

Press and release the trigger while watching the bar to see exactly how your settings affect the final output. The numeric display shows both the raw value and the percentage (for example, "32768 (50.0%)").

---

## Custom DirectInput Triggers

When a slot is set to DirectInput with the **Custom** preset, the Triggers tab dynamically shows controls for each trigger based on the **TriggerCount** setting:

- **0 triggers** -- The Triggers tab is empty.
- **1 trigger** -- Shows dead zone controls for Trigger 1 only.
- **2 triggers** -- Shows controls for Trigger 1 and Trigger 2 (same as Xbox 360 / DS4 presets).
- **3-4 triggers** -- Shows controls for each additional trigger (each trigger uses 1 of the 8 available axes shared with sticks).

Each trigger gets its own independent range slider, anti-dead zone, sensitivity curve, and live value bar.

---

## Related Pages

- [[Button and Axis Mappings]] -- Map physical triggers to virtual outputs
- [[Stick Dead Zones]] -- Similar settings for thumbsticks
- [[Force Feedback]] -- Adjust rumble response alongside triggers
