# Trigger Dead Zones

The Triggers tab lets you control how your trigger input is processed. You can set a dead zone floor, a maximum range ceiling, and an anti-dead zone for each trigger independently.

![Trigger Dead Zones](https://raw.githubusercontent.com/hifihedgehog/PadForge/main/screenshots/triggers.jpg)

---

## Overview

Triggers are single-axis inputs that typically range from fully released (0%) to fully pressed (100%). Dead zone settings let you control what portion of that physical range maps to the virtual output.

---

## Range Slider

Each trigger has a **range slider** with two handles:

- **Floor (left handle)** -- Sets the dead zone floor. Any physical trigger value below this is treated as 0%. This eliminates accidental light touches or trigger drift.
- **Ceiling (right handle)** -- Sets the maximum range. The physical trigger only needs to reach this point to register as 100% output. Useful if your trigger has difficulty reaching full press, or if you want a hair trigger that maxes out sooner.

The output is linearly rescaled between the floor and ceiling, so you always get the full 0-100% output range within your chosen physical range.

---

## Anti-Dead Zone

The **Anti-Dead Zone** slider (0-100%) adds an initial offset to the output when the trigger moves past the dead zone floor. Without anti-dead zone, the output starts at 0% right at the edge of the dead zone and gradually increases. With anti-dead zone, the output immediately jumps to a non-zero value, ensuring you feel responsive feedback the moment you start pressing the trigger.

---

## Live Value Bar

A real-time value bar shows:

- **Raw input** -- The unprocessed physical trigger value.
- **Processed output** -- The final value after dead zone, range, and anti-dead zone processing.

Watch the bars as you press and release the trigger to see exactly how your settings affect the output.

---

## vJoy Custom Triggers

When a slot is set to vJoy with the **Custom** preset, the Triggers tab dynamically shows controls for each trigger based on the **TriggerCount** setting:

- **0 triggers** -- The Triggers tab is empty.
- **1 trigger** -- Shows dead zone controls for Trigger 1 only.
- **2 triggers** -- Shows controls for Trigger 1 and Trigger 2 (same as Xbox 360 / DS4 presets).
- **3-4 triggers** -- Shows controls for each additional trigger.

Each trigger gets its own independent range slider, anti-dead zone, and live value bar.

---

## Recommended Settings

| Use Case | Floor | Ceiling | Anti-Dead Zone |
|----------|-------|---------|----------------|
| Default (no drift) | 0% | 100% | 0% |
| Minor trigger drift | 5-10% | 100% | 0% |
| Hair trigger (shooters) | 0% | 50-70% | 10-20% |
| Stiff trigger (racing analog brake) | 0% | 100% | 15-25% |

---

## Related Pages

- [[Button and Axis Mappings]] -- Map physical triggers to virtual outputs
- [[Stick Dead Zones]] -- Similar settings for thumbsticks
- [[Force Feedback]] -- Adjust rumble response alongside triggers
