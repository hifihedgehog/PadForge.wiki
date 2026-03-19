# Macros

Macros let you trigger sequences of actions with controller inputs. Press a button combo, deflect a stick, or use a D-pad direction, and PadForge can output button presses, key presses, mouse actions, delays, and axis values automatically. Macros are configured per virtual controller slot on the **Macros** tab.

![Macros](images/pad-macros.jpg)

---

## Creating a Macro

1. Navigate to a virtual controller slot and switch to the **Macros** tab.
2. Click **Add** to create a new macro.
3. Give it a descriptive name (e.g., "Quick Chat", "Turbo Fire", "Mouse Aim").
4. Set up the trigger (the input combination that activates the macro).
5. Add actions (what happens when the macro fires).
6. Configure repeat and trigger options as needed.

---

## Trigger Setup

The trigger is the combination of controller inputs you use to activate the macro. All trigger inputs must be active simultaneously.

### Trigger Sources

| Source | Description |
|--------|-------------|
| **Input Device** | Records raw inputs from your physical controller. Useful for triggering on device-specific buttons like the DualSense touchpad or microphone button that do not have standard gamepad mappings. |
| **Output Controller** | Records from the virtual controller's mapped output. Useful when you want the trigger to work with the same button names regardless of which physical device is connected. |

### Recording a Trigger

1. Click **Record Trigger**.
2. Press and hold the button(s) on your controller that you want as part of the trigger combo.
3. You can also deflect a stick or pull a trigger past the threshold to add an **axis trigger** — the axis name will appear in the trigger display.
4. Press a **D-pad / POV hat direction** to add it as a POV trigger.
5. Click **Stop** when all desired inputs are shown in the live display.
6. The trigger combination is saved.

You can combine buttons, axes, and POV directions in a single trigger. For example, "LB + Right Stick X > 50%" would require holding LB while pushing the right stick to the right.

### Axis Trigger Threshold

When a trigger includes an axis (stick or trigger), the axis must be deflected past a configurable threshold before the macro considers it active. The default threshold is **50%**, and you can adjust it from **1% to 100%** using the threshold slider that appears when your trigger includes an axis.

### Trigger Modes

| Mode | When the Macro Fires |
|------|---------------------|
| **On Press** | The moment the trigger combo is fully active |
| **On Release** | When you let go of the trigger combo after activating it |
| **While Held** | Continuously, for as long as the trigger combo is held |
| **Always** | Continuously, whenever the virtual controller is active — no trigger required |

**Always** mode hides the trigger recording controls since no trigger is needed. This is useful for macros that should run at all times, such as mapping a stick to mouse movement or keeping a volume control always active.

---

## Actions

Actions are the steps the macro performs when it fires. Actions execute in order from top to bottom.

### Action Types

| Action | What It Does |
|--------|-------------|
| **Button Press** | Presses a virtual controller button |
| **Button Release** | Releases a virtual controller button |
| **Key Press** | Presses a keyboard key |
| **Key Release** | Releases a keyboard key |
| **Delay** | Waits a specified number of milliseconds before the next action |
| **Axis Set** | Sets a virtual controller axis to a specific value |
| **System Volume** | Maps a controller axis to the Windows system volume (0-100%). Supports **Invert axis** (reverse direction) and **Show volume OSD** (toggle Windows volume flyout). |
| **App Volume** | Controls a specific application's volume in the Windows audio mixer. Enter the process name — an auto-suggest dropdown helps you find running applications — and map it to a controller axis. |
| **Mouse Move** | Maps a controller axis to continuous mouse cursor movement. Configure sensitivity (pixels per frame) to control how fast the cursor moves at full stick deflection. |
| **Mouse Button Press** | Presses a mouse button (Left, Right, Middle, X1 Back, or X2 Forward) |
| **Mouse Button Release** | Releases a mouse button (Left, Right, Middle, X1 Back, or X2 Forward) |
| **Mouse Scroll** | Maps a controller axis to continuous mouse scroll wheel movement. Configure sensitivity to control scroll speed. |

### Volume Limit

Both **System Volume** and **App Volume** actions support an optional **Volume Limit** slider (1--100%). This caps the maximum volume the macro can set, regardless of how far the source axis is pushed.

**Example:** With a Volume Limit of 25% and the trigger fully pressed, volume reaches 25% — not 100%. This prevents accidentally blasting audio when using a trigger axis as a volume knob.

The limit is shown in the macro action list as "(max N%)".

### Axis Source

Continuous actions that read from a controller axis (**System Volume**, **App Volume**, **Mouse Move**, **Mouse Scroll**) let you choose where the axis value comes from:

| Source | Description |
|--------|-------------|
| **Output Controller** | Reads the axis from the virtual controller's combined output (default). |
| **Input Device** | Reads the axis directly from a specific physical controller. When selected, you pick the device and axis index from dropdowns. |

Use **Input Device** when you want to read a raw stick or trigger value that may not be mapped to the virtual controller's output, or when you want to dedicate a specific physical device's axis to the action.

### Axis Options

Two optional controls appear on volume and mouse actions:

- **Invert axis** — Reverses the axis direction (e.g., release trigger to increase volume)
- **Show volume OSD** — Toggles the Windows volume flyout popup (enabled by default)

Both settings persist across restarts.

### Building an Action Sequence

1. Click **Add Action** to add a step.
2. Choose the action type from the dropdown.
3. Configure the action (select which button, which key, how long to delay, etc.).
4. Add more actions as needed. The sequence executes top to bottom.
5. Click the delete button to remove an action.

> **Example — Quick melee combo:**
> 1. Button Press: Y
> 2. Delay: 50ms
> 3. Button Release: Y
> 4. Delay: 100ms
> 5. Button Press: B
> 6. Delay: 50ms
> 7. Button Release: B

> **Example — Stick-to-mouse aiming (Always mode):**
> 1. Mouse Move: Right Stick X, sensitivity 15
> 2. Mouse Move: Right Stick Y, sensitivity 15

---

## Repeat Modes

| Mode | Behavior |
|------|----------|
| **Once** | The action sequence runs one time |
| **Fixed Count** | The sequence repeats a set number of times (e.g., 3 presses) |
| **Until Release** | The sequence repeats continuously until you release the trigger (requires "While Held" trigger mode) |

---

## Consume Trigger Buttons

When **Consume trigger buttons** is enabled (the default), the trigger inputs are removed from the virtual controller output so the game does not see them. This prevents the game from receiving both the trigger presses and the macro output.

Disable this option if you want the trigger inputs to pass through to the game alongside the macro actions.

### How Input Consumption Works

When "Consume trigger buttons" is enabled, the trigger button combination is removed from the virtual controller output so games do not see it. For keyboard and mouse triggers, the mapped keys or buttons are intercepted before they reach other applications, so PadForge can still read the trigger while games see nothing.

If "Consume trigger buttons" is unchecked, the trigger inputs pass through to the game alongside the macro actions.

---

## Continuous Actions

Some action types run continuously rather than as one-shot steps: **System Volume**, **App Volume**, **Mouse Move**, and **Mouse Scroll**. These actions update every frame based on the current value of their source axis.

Continuous actions run in parallel — you can have multiple active simultaneously without blocking each other. For example, you could map the left stick to mouse movement and the right trigger to an application's volume at the same time.

---

## Custom DirectInput Button Support

When a slot is set to DirectInput with the **Custom** preset, macros support up to **128 buttons**. The trigger recording and button action lists dynamically expand to show all available buttons based on the ButtonCount setting.

For Xbox 360 and DualShock 4 output types (or DirectInput with gamepad presets), macros use the standard gamepad button names (A, B, X, Y, LB, RB, etc.).

---

## Tips

- **Keep delays realistic.** Very short delays (under 10ms) may not register in some games.
- **Test macros in-game.** What works on paper may need timing adjustments for specific games.
- **Use "Consume trigger buttons"** to avoid unintended game input from the trigger combo.
- **Disable macros** you are not using by unchecking the enable checkbox on each macro. Disabled macros are preserved but do not fire.
- **Use "Always" mode** for macros that should run continuously without any button press, such as stick-to-mouse mapping.
- **Combine trigger types** for precise activation — for example, require both a button press and a stick deflection before the macro fires.

---

## Related Pages

- [[Button and Axis Mappings]] — Set up the base mappings before adding macros
- [[Controller Slots]] — Each slot has its own independent macros
- [[Profiles]] — Macros are saved per-profile, so different games can have different macros
