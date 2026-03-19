# Trigger Dead Zones

The Triggers tab controls how trigger input is processed. Each trigger has independent settings for dead zone floor, max range ceiling, anti-dead zone, and sensitivity curve.

![Trigger Dead Zones](images/pad-triggers.jpg)

---

## Overview

Triggers are single-axis inputs ranging from fully released (0%) to fully pressed (100%). Unlike thumbsticks, which are bidirectional (-100% to +100%), triggers travel in one direction only. Dead zone settings control which portion of the physical range maps to virtual output. Sensitivity curves reshape the response feel.

---

## Floor and Ceiling (The Range Slider)

Each trigger has a **range slider** with two handles defining the active physical range.

### Floor (left handle) — Dead Zone

Any physical trigger value below the floor is treated as 0% output.

**Solves:** Trigger drift. Worn or older controllers often report a small non-zero value when fully released. A floor of 5–10% ignores that false input.

**Example:** Floor set to 8%. Trigger reports 3% at rest due to wear. PadForge treats anything below 8% as zero — the game sees no input until you actually press.

### Ceiling (right handle) — Max Range

The physical trigger only needs to reach the ceiling to register as 100% output.

**Solves:** Triggers that do not reach full travel, or a "hair trigger" effect where the trigger maxes out early.

**Example:** Ceiling set to 60%. The moment the trigger reaches 60% of its travel, the game sees 100%. The remaining 40% is ignored.

### Rescaling

Output is linearly rescaled between floor and ceiling, so you always get the full 0–100% virtual range within your chosen physical range.

Example (floor 8%, ceiling 60%):

| Physical | Virtual |
|----------|---------|
| Below 8% | 0% (dead zone) |
| 8% | 0% |
| 34% | 50% |
| 60% | 100% |
| Above 60% | 100% (clamped) |

---

## Anti-Dead Zone

The **Anti-Dead Zone** slider (0–100%) compensates for the "dead feeling" at the edge of a dead zone.

### The problem

Many games apply their own internal dead zones. When PadForge rescales output to start at 0% right at the floor edge, and the game also has a 10% dead zone, your trigger must travel past both before anything happens. This combined dead zone feels unresponsive.

### The solution

Anti-dead zone adds an immediate jump the moment the trigger crosses the floor. Instead of starting at 0%, output jumps directly to the anti-dead zone percentage, then climbs normally to 100%.

**Example:** Anti-dead zone set to 15%. The moment the trigger crosses the floor, output jumps to 15% instead of 0%. This compensates for the game's internal dead zone.

### Recommended values

| Value | Effect |
|-------|--------|
| **0%** (default) | No jump. Output climbs linearly from 0%. Fine when the game has no internal dead zone. |
| **5–15%** | Compensates for typical in-game dead zones. Good starting point. |
| **20–30%** | Aggressive compensation for sluggish triggers. |
| **50%+** | Very aggressive. Trigger feels nearly digital (on/off) at light press. |

---

## Sensitivity Curve

Each trigger has a **Sensitivity Curve** editor that reshapes how deflection translates to output. Applied after floor, ceiling, and anti-dead zone processing.

The horizontal axis represents physical trigger position (post-processing). The vertical axis represents final output sent to the game.

### Preset Dropdown

| Preset | Behavior | Best for |
|--------|----------|----------|
| **Linear** | 1:1 input-to-output. Straight diagonal line. | General use (default). |
| **Smooth** | Adds precision at light press; slightly flattened at bottom. | Fine control at low values with full output at full press. |
| **Aggressive** | Amplifies small inputs; steep rise at start. | Quick response to light presses. Faster firing threshold in shooters. |
| **Instant** | Near-digital response; almost a step function. | Triggers used as binary buttons. Not ideal for analog control. |
| **S-Curve** | Flat at bottom, steep at top. | Driving games — fine throttle control at low speed, quick ramp to full power. |
| **Delay** | Flat at bottom, steep later. | Larger dead area before the trigger "kicks in." Early travel barely registers. |
| **Custom** | Appears when you manually edit control points. | When no preset matches your preference. |

### Interactive Curve Editor

A curve chart appears to the right of the trigger settings.

| Action | Result |
|--------|--------|
| **Double-click** chart | Add a control point |
| **Drag** a point | Reshape the curve |
| **Right-click** a point | Remove it |

A **live indicator** (dot) tracks your trigger's current position on the curve in real time.

Manually editing control points switches the preset dropdown to "Custom." A **reset button** next to the dropdown restores the curve to Linear.

![Trigger settings with sensitivity curve and range controls](images/pad-triggers.jpg)

---

## Recommended Settings by Game Genre

### Racing — gradual throttle and brake

Fine analog control. Small trigger movements produce small speed changes.

| Setting | Left Trigger (Brake) | Right Trigger (Throttle) |
|---------|---------------------|--------------------------|
| Floor | 0–5% | 0–5% |
| Ceiling | 100% | 100% |
| Anti-Dead Zone | 0–5% | 0–5% |
| Sensitivity Curve | **S-Curve** or **Smooth** | **S-Curve** or **Smooth** |

Use the full physical range with a curve that gives precision at partial press.

### Shooters — hair trigger for firing

Fire trigger must reach full output as fast as possible.

| Setting | Left Trigger (Aim) | Right Trigger (Fire) |
|---------|--------------------|--------------------|
| Floor | 0–5% | 0% |
| Ceiling | 80–100% | 40–60% |
| Anti-Dead Zone | 10–15% | 15–25% |
| Sensitivity Curve | **Linear** or **Smooth** | **Aggressive** or **Instant** |

Set the fire trigger ceiling low so you only need to press halfway. Pair with Aggressive sensitivity so light presses send high values. Keep the aim trigger range wider for more control.

### Platformers and action games

Triggers used as binary buttons (jump, dash, ability). Snappy feel.

| Setting | Both Triggers |
|---------|---------------|
| Floor | 5–10% |
| Ceiling | 70–80% |
| Anti-Dead Zone | 10–20% |
| Sensitivity Curve | **Aggressive** |

### Flight sims — smooth analog throttle

Maximum precision across the entire range.

| Setting | Throttle Trigger |
|---------|-----------------|
| Floor | 0% |
| Ceiling | 100% |
| Anti-Dead Zone | 0% |
| Sensitivity Curve | **Linear** |

Keep defaults. Full physical range maps 1:1 to virtual range.

---

## Reset Buttons

Every setting row has a **reset button** on the right to restore its default value. A **Reset All** button at the top of each trigger section resets range, anti-dead zone, and sensitivity curve at once.

---

## Setting Values

All sliders support **0.1% precision** (one decimal place). Each row has two input fields:

| Field | Description |
|-------|-------------|
| **Percentage** | Human-friendly value (e.g., 12.5 for 12.5%) |
| **Digit** | Raw 16-bit axis unit (0–65535). Reference: 0 = 0%, 32768 = 50%, 65535 = 100%. |

Changes take effect immediately — watch the Live Value Bar update as you adjust.

---

## Live Value Bar

A real-time bar and numeric readout sit below each trigger's settings. The bar shows current output after all processing (floor, ceiling, anti-dead zone, and sensitivity curve).

Press and release the trigger while watching to see how your settings affect the final output. The display shows both the raw value and percentage (e.g., "32768 (50.0%)").

---

## Custom DirectInput Triggers

When a slot uses DirectInput with the **Custom** preset, the Triggers tab dynamically shows controls based on **TriggerCount**:

| TriggerCount | Display |
|--------------|---------|
| 0 | Triggers tab is empty |
| 1 | Controls for Trigger 1 only |
| 2 | Controls for Trigger 1 and 2 (same as Xbox 360 / DS4) |
| 3–8 | Controls for each additional trigger (each uses 1 of 8 axes shared with sticks) |

Each trigger gets independent range slider, anti-dead zone, sensitivity curve, and live value bar.

---

## Related Pages

- [[Button and Axis Mappings]] — Map physical triggers to virtual outputs
- [[Stick Dead Zones]] — Similar settings for thumbsticks
- [[Force Feedback]] — Adjust rumble response alongside triggers
