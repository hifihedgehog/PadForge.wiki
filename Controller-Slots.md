# Controller Slots

*A slot is a virtual controller PadForge creates. The game sees it as a real, separate pad. Up to 16 slots in any mix of types.*

---

## What a slot owns

Each slot has its own:

- Controller type (Xbox, PlayStation, Extended, Keyboard+Mouse, MIDI)
- [[Button and Axis Mappings]]
- [[Stick Deadzones]] and [[Trigger Deadzones]]
- [[Force Feedback]] / rumble settings
- [[Macros]]

---

## Add a controller

Open the Add Controller popup from either spot:

- **[[Dashboard]].** Click the **Add Controller** card at the bottom of the controller list.
- **Sidebar.** Click the **+** button in the controller section.

Pick the type you want.

![The Add Controller popup](images/add-controller-popup.png)

### Type buttons

| Button | Creates |
|--------|---------|
| **Xbox icon** | Xbox virtual gamepad (needs HIDMaestro) |
| **PlayStation icon** | PlayStation virtual gamepad (needs HIDMaestro) |
| **Joystick icon** | Extended DirectInput joystick (needs HIDMaestro) |
| **Keyboard icon** | Keyboard+Mouse output (no driver) |
| **Musical note icon** | MIDI output device (needs Windows MIDI Services) |

### Dimmed buttons

A type button shows faded (opacity 0.35) when:

- **Driver missing.** The cursor turns into a "no" icon. The tooltip names the missing driver. See [[Driver Management]].
- **Type at capacity.** The cursor turns into a "no" icon. The tooltip shows the cap.

The Add Controller card disappears when all 16 slots are in use or every type is at capacity.

---

## Pick a type

Pick the type when you create the slot. You can also switch an existing slot's type by clicking the type icons on its [[Dashboard]] card.

### Xbox

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | 2 sticks, 2 triggers, 1 D-Pad, 11 buttons |
| **Best for** | Most Steam, Epic, and Microsoft Store games |

The default choice. Nearly every PC game with controller support reads Xbox-style input natively.

### PlayStation

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | 2 sticks, 2 triggers, 1 D-Pad, 14 buttons |
| **Best for** | PlayStation ports, PS button prompts, touchpad and gyro apps |

The slot ships as a DualShock 4 by default. Switch to DualShock 3, DualSense, or DualSense Edge from the slot's HIDMaestro profile picker. Use this type for PlayStation PC ports with Circle/Cross/Triangle/Square prompts, emulators that need touchpad or lightbar, or motion streaming via the [[DSU Motion Server]].

### Extended (HIDMaestro)

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | Up to 8 axes, 128 buttons, 4 POV hats |
| **Best for** | Flight sims, racing wheels, HOTAS, custom panels |

A customizable virtual joystick produced by a HIDMaestro Extended profile. A configuration bar on the slot's page sets how many axes, buttons, and POV hats the device exposes. The same bar picks one of HIDMaestro's 225+ device profiles (HOTAS, wheels, third-party gamepads). A schematic view shows the live HID layout. The DirectInput device name shown in Windows comes from the active HIDMaestro profile.

Sim titles (DCS World, MSFS, X-Plane, iRacing) read DirectInput devices best. Extended slots send HID PID 1.0 [[Force Feedback|force feedback]] (constant, ramp, periodic, condition effects) through the HIDMaestro PID descriptor.

![Extended (HIDMaestro) Controller view: profile / customize bar at top, procedural schematic of the live HID layout below](images/pad-extended-configbar.png)

### Keyboard+Mouse

| | |
|---|---|
| **Driver** | None (always available) |
| **Outputs** | Key presses, mouse movement, mouse clicks, scroll wheel |
| **Best for** | Accessibility, games without controller support, desktop use |

Sends keyboard and mouse input to Windows instead of emulating a gamepad. Map buttons to keys, sticks to mouse movement, triggers to scroll. Useful for:

- Older PC games without controller support
- Accessibility setups where a gamepad is easier than a keyboard
- Desktop or non-game use
- Mixed controller and keyboard schemes

An interactive keyboard-and-mouse preview lights up in real time as you press buttons.

![Keyboard and mouse controller preview](images/pad-kbm-preview.png)

### MIDI

| | |
|---|---|
| **Driver** | Windows MIDI Services |
| **Outputs** | MIDI CC messages, MIDI Note On/Off messages |
| **Best for** | Music production, live performance, VJing, lighting control |

Creates a system-wide virtual MIDI device. No third-party loopback software needed. Axes send CC messages. Buttons send Note On/Off. A configuration bar sets channel, CC count, note count, starting CC/note numbers, and velocity.

Turn any gamepad into a MIDI controller for DAWs (Ableton Live, FL Studio, Reaper), VJ software, or lighting apps.

![MIDI controller configuration](images/pad-midi-configbar.png)

> **Note:** MIDI slots cannot switch to other types, and vice versa. MIDI output is too different from gamepad output to share settings.

---

## Quick type reference

| Situation | Recommended type |
|-----------|------------------|
| Steam, Epic, or Microsoft Store game (Elden Ring, Forza, Halo, etc.) | **Xbox** |
| PlayStation PC port with PS button prompts | **PlayStation** |
| Streaming gyro/motion to Cemu, Yuzu, or another emulator | **PlayStation** + DSU |
| Flight sim, racing sim, or space sim | **Extended** |
| HOTAS, racing wheel, or custom button box | **Extended** |
| Game with keyboard+mouse only | **Keyboard+Mouse** |
| Accessibility or desktop use | **Keyboard+Mouse** |
| DAW, VJ software, or stage lighting | **MIDI** |
| Not sure | **Xbox** |

When in doubt, start with Xbox. It has the widest game support and you can switch later.

---

## Slot limits

Up to **16 slots total** across all types. Any mix is allowed within each type's own cap.

### Per-type limits

| Type | Max slots | Reason |
|------|:---------:|--------|
| **Xbox** | 16 | HIDMaestro creates all 16. XInput games see only the first 4. SDL/DirectInput games see all 16. |
| **PlayStation** | 16 | HIDMaestro creates all 16. SDL/DirectInput games see all of them. |
| **Extended** | 16 | HIDMaestro per-type cap, same as the other gamepad types. |
| **Keyboard+Mouse** | 16 | Capped at the overall slot count. |
| **MIDI** | 16 | Capped at the overall slot count. |

Most users need 1 to 4 slots. The 16-slot cap covers arcade cabinets, sim rigs, and multi-output MIDI stations.

### XInput 4-slot visibility limit

The Windows **XInput API** only exposes **4 Xbox-type controllers**. This is a Windows limit, not a PadForge one.

- **4 or fewer Xbox slots.** Every game sees all of them.
- **More than 4 Xbox slots.** All 16 exist and work. **XInput** games detect only the first 4. **SDL, DirectInput, and raw HID** games see all 16.
- PlayStation slots are unaffected by the XInput cap.
- Extended, Keyboard+Mouse, and MIDI slots are unaffected.

**Tip:** For more than 4 local-multiplayer gamepads, mix Xbox and PlayStation slots, or use Extended (no 4-controller cap).

### DSU/Cemuhook 4-slot limit

The [[DSU Motion Server|DSU/Cemuhook motion protocol]] supports a maximum of **4 slots**. Only the first 4 broadcast motion data. Slots 5 to 16 work normally for gamepad output but skip DSU. This is a protocol limit.

---

## Enable, disable, delete

### Enable and disable

Each slot has a **power button** (circle icon on the left of its [[Dashboard]] card). Click to toggle on or off.

| Color | Meaning |
|:-----:|---------|
| **Green** | Active and visible to games. Stays green during the HM-inactivity grace period (no inputs for `HmInactivityDestroyTimeoutSeconds`, default 60s, settable via [[Settings]], 0 disables the timeout). |
| **Red** | Off. Games cannot see it. Settings are kept. |
| **Yellow** | Enabled but blocked. No devices assigned, driver missing, engine stopped, or the inactivity timeout fired and the virtual controller has been torn down. The slot config itself is kept. Plugging a device back in rebuilds the VC. |

Disabling a slot hides it from games without losing config.

### Delete

Click the **X** on a slot's [[Dashboard]] card or next to its name in the sidebar.

- The virtual controller is removed from the system.
- All settings (mappings, deadzones, macros) are permanently deleted.
- Physical devices are unassigned from this slot only.
- Remaining slots shift down. Deleting slot 2 of four renumbers slots 3 and 4 to 2 and 3.

> **Tip:** To hide a controller temporarily without losing settings, disable the slot instead.

---

## Reorder slots

Drag and drop controller cards on the [[Dashboard]] or sidebar entries to change slot order.

### How to reorder

1. Click and hold a controller card or sidebar entry.
2. Drag it to the spot you want.
3. Release.

### Why order matters

Slot order sets the controller number. **Controller 1** is whichever slot is first. Games assign player numbers based on this order. Emulators bind slots to player ports.

### What rebuilds on reorder

Within a type group (Xbox / PlayStation / Extended), each visual position keeps a stable kernel-side controller. Reordering repoints the data identity (mappings, profile, devices) at that position. It does not move the kernel slot.

- **Same HIDMaestro profile on both moved slots.** Pure pointer swap. No destroy, no `Initializing…` flicker, no game disconnection. Three slots all using `xbox-360-wired`. Swap any two and the kernel doesn't notice.
- **Different HIDMaestro profiles.** Only the positions whose profile changed get rebuilt at their new visual location. Other slots in the same reorder, including same-profile slots that moved alongside, stay zero-flicker. Two slots, one `xbox-360-wired` and one `xbox-series-xs-bt`. Swap them and each rebuilds with the right profile at its new position.
- **Disabled or awaiting-devices slots.** Invisible to the kernel. Moving them around touches no live VC.

Visual position is the kernel-slot anchor. Pad index is the data identity. Reorders move the data identity. The kernel slot stays put unless the profile at that position has to change.

### Automatic type grouping

New slots group by type. Xbox first, then PlayStation, Extended, Keyboard+Mouse, MIDI. This keeps XInput numbering predictable.

You can override the grouping by dragging slots by hand.

---

## Open a slot

Click a controller card on the [[Dashboard]] or its sidebar entry. The slot's config page opens with these tabs:

- [[3D and 2D Visualization]]: Interactive controller model
- [[Button and Axis Mappings]]: Map physical inputs to virtual outputs
- [[Stick Deadzones]]: Thumbstick deadzone and response curves
- [[Trigger Deadzones]]: Trigger range and deadzone
- [[Force Feedback]]: Rumble passthrough and strength
- [[Macros]]: Button combo triggers and action sequences

---

## Multi-slot device assignment

One physical controller can feed multiple slots at once.

### Use cases

- **Split output.** One controller drives an Xbox slot (for the game) and a MIDI slot (for music) at the same time.
- **Mirrored output.** Same controller into two Xbox slots so two in-game characters move identically.
- **Sim rigs.** Route one HOTAS to multiple Extended slots with different axis configs.

### How to assign

1. **[[Devices]] page.** Each device card shows numbered slot toggles. Click a number to assign or unassign.
2. **Sidebar.** Drag a device onto a sidebar controller entry.

Each slot-device pairing has its own mappings, deadzones, and settings. The same controller in slot 1 and slot 3 can have completely different configs.

---

## Related pages

- [[Dashboard]]: Virtual controller cards and engine status
- [[Devices]]: Assign physical controllers to slots
- [[Installation]]: First-time setup and driver install
- [[Profiles]]: Save and switch slot configs per game
- [[3D and 2D Visualization]]: Interactive controller model
- [[Button and Axis Mappings]]: Map physical inputs to virtual outputs
- [[Stick Deadzones]]: Thumbstick deadzone and response curves
- [[Trigger Deadzones]]: Trigger range and deadzone
- [[Force Feedback]]: Rumble passthrough and strength
- [[Macros]]: Button combo triggers and action sequences
- [[Settings]]: Engine, appearance, and driver config
- [[Driver Management]]: Driver requirements per controller type

*Last updated for PadForge 3.2.0.*
