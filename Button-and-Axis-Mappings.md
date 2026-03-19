# Button and Axis Mappings

The Mappings tab defines which physical input controls which virtual output. Every button, axis, trigger, and D-pad direction can be mapped individually.

![Button and axis mapping grid with source, value, and record columns](images/pad-mappings.jpg)

---

## Mapping Grid

The grid is the core of this page — one row per virtual output, one column per action.

| Column | What it does |
|--------|-------------|
| **Output** | The virtual output this row controls (e.g., "A", "Left Stick X", "D-Pad Up") — this is what the game sees. |
| **Source** | Dropdown listing every physical input on the selected device. Pick manually, or use Record to auto-detect. |
| **Value** | Live readout of the mapped input, updated in real time so you can verify instantly. |
| **Record** | Press a button or move an axis on your controller and PadForge fills in Source automatically. |
| **Clear** | Removes the mapping for this row. |
| **Options** | **Inv** (Invert) and **Half** (Half-axis) checkboxes for axis rows. See [Modifiers](#modifiers). |

> **Tip:** The Value column reflects dead zone, center offset, and max range settings in real time — what you see is what the game gets.

Rows are grouped by category: **Buttons** (face, shoulder, stick clicks, system), **Left Stick / Right Stick** (X and Y axes), **Triggers** (left and right), and **D-Pad** (four directions).

---

## Source Dropdown

Each row's **Source** dropdown lists every physical input available on the selected device — the manual alternative to recording.

- **Recognized gamepads** (Xbox, DualSense, DualShock 4, Switch Pro, etc.) show friendly names: "A", "B", "Left Stick X", "Right Trigger", etc.
- **Raw / unrecognized devices** (generic joysticks, racing wheels, flight sticks, Force Raw Joystick Mode) show numbered names: "Button 0", "Axis 0", "POV 0 Up", etc.

Selecting an input assigns it immediately — same result as recording. The blank entry at the top clears the mapping.

### When to use the dropdown vs. recording

| Dropdown | Recording |
|----------|-----------|
| You know the exact input you want (e.g., "Axis 3") | You're setting up a new controller and want the fastest workflow |
| Recording detected the wrong input | You want to press each button in turn |
| The input is hard to isolate physically (e.g., a specific D-pad direction) | |

> **Tip:** If recording keeps picking up the wrong input (e.g., a stick when you meant a button), use the dropdown to select the exact source manually.

---

## Recording a Mapping

Recording is the fastest way to assign a physical input to a virtual output:

1. Click **Record** on the target row.
2. The button changes to "Recording..." and the row pulses blue.
3. Press the button or move the axis on your physical controller.
4. PadForge detects the input, fills in Source, and stops recording automatically.

PadForge detects buttons (first press), axes (movement past a threshold), D-pad / POV directions, and mouse axes.

> **Tip:** Move only the intended input. Wiggling a stick while pressing a button may capture the stick instead. Push sticks firmly and pull triggers far enough to cross the detection threshold.

---

## Map All Wizard

**Map All** walks through every row sequentially — the fastest way to set up a controller from scratch.

1. Click **Map All** (on the Controller tab or the Mappings tab toolbar).
2. PadForge highlights the first row and begins recording.
3. A blue prompt shows which output it expects (e.g., "Press A").
4. Press the corresponding button or move the corresponding axis.
5. PadForge captures the input and advances to the next row.
6. Repeat until done, or click **Stop** (or press Escape) to stop early.

Rows that already have a source are included in the sequence. Pressing an input overwrites the existing mapping; skipping preserves it.

> **Tip:** Start with Map All to assign everything in one pass, then fine-tune individual rows afterward.

---

## Auto-Mapping

When PadForge detects a recognized gamepad (Xbox, DualSense, DualShock 4, Switch Pro, etc.), it creates a default mapping matching the standard layout — all sticks, triggers, buttons, and D-pad directions pre-assigned. Auto-mapping applies when a device is first assigned to a slot. You can modify or override any row afterward.

Unrecognized devices (generic joysticks, flight sticks, raw-mode devices) do not receive auto-mapping. Use Map All, recording, or the Source dropdown to set them up.

---

## Modifiers

Two checkboxes appear in the Options column for axis mapping rows.

### Inv (Invert)

Flips the axis direction — pushing a stick up produces a "down" value, and vice versa. Use this when the controller reports an axis opposite to what the virtual output expects.

### Half (Half-axis)

Treats the input as half-range (0 to max) instead of full-range (-max to +max). Use this when:
- Mapping a trigger (0–100%) to a full stick axis (-100% to +100%).
- Mapping a stick axis to a trigger where only positive deflection should register.

### Descriptor prefixes

On raw / unrecognized devices, modifiers appear as prefixes in the Source column:

| Prefix | Meaning | Example |
|--------|---------|---------|
| **I** | Inverted | "IAxis 1" |
| **H** | Half-axis | "HAxis 0" |
| **IH** | Both | "IHAxis 2" |

Recognized gamepads show friendly names instead — you will only see these prefixes on numbered raw descriptors.

---

## Raw Descriptor Names

For unrecognized devices or Force Raw Joystick Mode, the Source column shows numbered descriptors instead of friendly names:

| Descriptor | Meaning |
|------------|---------|
| **Button 0**, **Button 1**, ... | Physical button by zero-based index |
| **Axis 0**, **Axis 1**, ... | Physical axis by zero-based index — typical order: LX(0), LY(1), LT(2), RX(3), RY(4), RT(5), but varies by device |
| **POV 0 Up**, **POV 0 Right**, ... | Direction on POV hat 0 (most controllers have only one) |
| **Slider 0**, **Slider 1** | Slider axes (flight sticks, throttles) |
| **Mouse X**, **Mouse Y** | Mouse movement axes |

The **I** and **H** [modifier prefixes](#descriptor-prefixes) can appear before any of these.

---

## Copy, Paste, and Copy From

The toolbar above the mapping grid provides bulk operations:

| Button | Action |
|--------|--------|
| **Clear All** | Removes all mappings for the current device on this slot |
| **Copy** | Copies the current mapping configuration to the clipboard |
| **Paste** | Applies a copied configuration — translates automatically if source and target controller types differ |
| **Copy From** | Copies mappings from another slot — translates automatically if types differ |
| **Map All** | Starts the [Map All wizard](#map-all-wizard) |

### Cross-type translation

Copy From and Paste translate mappings between controller types automatically:

| Translation | Example |
|-------------|---------|
| **Xbox to DualShock** | A → Cross, B → Circle, X → Square, Y → Triangle, LB → L1, RB → R1, etc. |
| **DualShock to Xbox** | Cross → A, Circle → B, Square → X, Triangle → Y, etc. |
| **To/from DirectInput** | Translated via the standardized gamepad mapping |

Both buttons and axes are translated. Pasting to the same controller type applies mappings with no changes.

> **Tip:** Copy From saves time with multiple controllers — set up the first, then Copy From on the rest.

---

## Custom DirectInput Mappings

When a slot uses DirectInput (vJoy) with the **Custom** preset, the mapping grid adjusts dynamically to match your configured layout:

| Category | Rows shown | Axis pool |
|----------|-----------|-----------|
| **Sticks** | X and Y per stick (0–4 sticks) | 2 axes per stick |
| **Triggers** | One per trigger (0–8 triggers) | 1 axis per trigger |
| **Buttons** | One per button (0–128 buttons) | — |
| **POVs** | Four directions per POV hat (0–4 hats) | — |

Sticks and triggers share a pool of 8 axes. Example: 2 sticks (4 axes) + 2 triggers (2 axes) = 6 of 8 used. Changing the DirectInput configuration rebuilds the mapping grid automatically.

---

## Troubleshooting

- **An axis moves the wrong direction** — Enable **Inv** on that row.
- **A trigger mapped to a stick only reaches 50%** — Enable **Half** to expand half-range input to full-range output.
- **Recording keeps capturing the wrong input** — Use the [Source dropdown](#source-dropdown) to select the exact input manually.
- **Buttons or axes are missing / numbered wrong** — Try Force Raw Joystick Mode on the [[Devices]] page to bypass gamepad remapping.

---

## Related Pages

- [[3D and 2D Visualization]] — Click-to-map from the controller model
- [[Controller Slots]] — Create and configure virtual controllers
- [[Stick Dead Zones]] — Adjust response after mapping stick axes
- [[Trigger Dead Zones]] — Adjust range after mapping triggers
- [[Force Feedback]] — Rumble and vibration settings
- [[Macros]] — Trigger action sequences from button combos
- [[Devices]] — Assign physical devices to slots before mapping
