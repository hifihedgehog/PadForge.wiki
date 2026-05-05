# Adaptive Triggers

The Adaptive Triggers tab is visible only when the active slot has a DualSense or DualSense Edge assigned as a physical device. It configures the trigger feedback the firmware will produce when no game is driving the trigger directly. Game-driven trigger effects (Returnal, Astro, etc.) are forwarded automatically through a separate path and are not affected by these settings.

![Adaptive Triggers tab with effect-profile preview](images/pad-adaptive-triggers.png)

---

## Overview

Each trigger has an independent block: a mode dropdown, a live effect-profile preview, a Range slider (start position ↔ end position), a Strength slider, a Frequency slider, and a Reset button per parameter. The PadPage hides the tab entirely on slots that don't have a DualSense assigned, so most users won't see it.

The seven modes correspond to Sony's `ScePadTriggerEffectParam` types. Three of them (Feedback, Weapon, Vibration) use the firmware's "simple" parameter form; three more (Multi-Position Feedback, Slope Feedback, Multi-Position Vibration) use the official 10-zone bitmap encoding.

---

## Effect-profile preview

Below the mode dropdown is a live graph of the resistance or vibration profile across the trigger pull. Left edge = released, right edge = fully pressed. Ten faint vertical ticks mark the firmware's 10 zone boundaries.

The shape updates as you drag the Range, Strength, and Frequency sliders, so you can see exactly what the firmware will receive before you pull the trigger. Each mode draws a distinct shape:

| Mode | Shape |
|------|-------|
| Off | Empty track |
| Feedback | Solid bar from start position to the right edge |
| Weapon | Solid bar inside [start, end] with a click marker at the end |
| Vibration | Continuous sine wave from start position onward |
| Multi-Position Feedback | Alternating bumps inside [start, end] |
| Slope Feedback | Triangular ramp from start to end, held at peak past end |
| Multi-Position Vibration | Stuttering sine bursts inside [start, end] |

The graph is theme-aware (light/dark) and uses the same Accent and Control brushes as the rest of the app.

---

## Modes

### Off

No resistance. Trigger feels normal.

### Feedback

Constant resistance from the start position to fully pressed. **Strength** sets how hard the trigger pushes back.

### Weapon

Gun-trigger feel. Pull through a soft zone to the end position, then a firm click. Use **start/end** to set the click point and **strength** for the click force.

A **Load GameCube preset** button appears under the Mode dropdown when Weapon is selected. Clicking it fills Range and Strength with the firmware bytes Mxater's [DualSenseSupport](https://github.com/Mxater/DualSenseSupport) and [DualSenseY-v2](https://github.com/WujekFoliarz/DualSenseY-v2) ship for their GameCube preset (start ≈ 56 %, end ≈ 63 %, max force) — gives the physical click-feel of a real GameCube trigger. The sliders stay editable afterwards; it's a one-click loader, not a lock. Pair with the trigger ceiling on the Triggers tab and an axis-to-button mapping for a full hybrid analog-then-digital trigger setup.

### Vibration

Continuous buzz once you cross the start position. **Frequency** sets the pulse rate; **strength** sets the intensity.

### Multi-Position Feedback

Ratcheting resistance — discrete force bumps across the start-to-end range. Pulling the trigger feels like clicking through detents instead of pushing through one continuous wall. The synth alternates active and inactive zones across [start, end] using the firmware's 10-zone bitmap.

### Slope Feedback

Resistance ramps from light at the start position to full at the end position. Past the end position the trigger holds at peak strength. Useful for a bow-draw feel without an explicit snap.

### Multi-Position Vibration

Stuttering vibration — short buzz bursts spaced across the start-to-end range. Pulling the trigger feels like crossing distinct vibration zones, not one continuous buzz.

---

## Parameters

### Range (start ↔ end)

A dual-thumb slider over the byte range 0–255. Maps linearly to the firmware's 10 zone indices: byte 0 = zone 0, byte 255 = zone 9.

For modes that ignore one end (Feedback uses only start; Vibration uses only start), the unused thumb has no effect on the firmware output. The graph shows this — Feedback's bar always extends to the right edge regardless of the end thumb.

### Strength

0–255 force level. Encoded into the firmware's 3-bit zone strength via round-half-up:
- byte 0 → strength 0 (zone inactive)
- bytes 1–31 → strength 1 (lightest)
- bytes 32–63 → strength 2
- ... bytes 224–255 → strength 8 (firmest)

Default is 200 (firm but not maxed). Setting strength to 0 encodes the trigger as Off regardless of mode.

### Frequency

0–255 byte. Used by Vibration and Multi-Position Vibration to set the firmware's autoTrigger pulse rate. The firmware effectively uses the low end of this range — values above ~30 don't produce noticeably different feel. Default is 10.

Setting frequency to 0 with a vibration mode encodes the trigger as Off (matching the firmware's silence semantics) and the preview graph hides the wave.

### Reset buttons

Every slider has its own reset button (matching the convention from Sticks/Triggers): start/end → 0/255, strength → 200, frequency → 10. The Reset button at the top of the trigger card resets every parameter on that trigger including the mode.

---

## Wire format

Each trigger's effect block is 11 bytes inside the DualSense USB Report 0x02 / BT Report 0x31 payload (mode byte + 10 parameter bytes). The synth lives in `Ds5EffectSynthesizer.cs` and follows the byte layouts in Nielk1's TriggerEffectGenerator (the canonical open reference).

| Mode | Opcode | Layout |
|------|--------|--------|
| Off | `0x00` | All zeros |
| Feedback | `0x01` | `[start_pos, force]` |
| Weapon | `0x02` | `[start_pos, end_pos, force]` |
| Vibration | `0x06` | `[freq, force, start_pos]` |
| Multi-Position Feedback | `0x21` | active-zone bitmap (2 bytes) + packed 3-bit strengths (4 bytes) |
| Slope Feedback | `0x21` | same encoding as Multi-Position Feedback, with strengths interpolated linearly from 1 at the start zone to peak at the end zone |
| Multi-Position Vibration | `0x26` | active-zone bitmap + packed strengths + frequency at byte 9 |

PadForge's effect path runs only when no game is writing to the trigger. Game-driven effects (Sony API `scePadSetTriggerEffect`) are passed through the dispatcher unchanged.

---

## Tips

- For Multi-Position Feedback, narrow the Range to a partial span (e.g., 50–150) to feel discrete bumps. With the default 0–255 range, the bumps spread across the whole pull and can feel like a single rough surface.
- For Weapon, set the end position close to where you want the click — strength governs the click force, not the soft zone before it.
- For Slope, the gradient is most pronounced when the strength is high (200+) — at low strengths the ramp from 1 to 3 is too subtle to feel.
- The Frequency slider is shown for every mode but only used by Vibration and Multi-Position Vibration. Sliding it on other modes has no effect; the value persists for when you switch to a vibration mode.
