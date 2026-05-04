# Controller Slots

## What Is a Slot?

A **slot** is a virtual controller that PadForge creates on your system. Games see each slot as a real, separate controller. You choose the type, assign physical devices, and configure each slot independently.

PadForge supports up to **16 slots**.

Each slot has its own:

- Controller type (Xbox, PlayStation, Extended, Keyboard+Mouse, or MIDI)
- [[Button and Axis Mappings]]
- [[Stick Deadzones]] and [[Trigger Deadzones]]
- [[Force Feedback]] / rumble settings
- [[Macros]]

---

## Adding a Virtual Controller

Add a slot from either location:

- **[[Dashboard]]**. Click the **Add Controller** card at the bottom of the controller list.
- **Sidebar**. Click the **+** button in the controller section.

Both open the **Add Controller popup**. Pick the type you want.

![The Add Controller popup](images/add-controller-popup.png)

### Popup Buttons

| Button | Creates |
|--------|---------|
| **Xbox controller icon** | Xbox virtual gamepad (requires HIDMaestro) |
| **PlayStation controller icon** | PlayStation virtual gamepad (requires HIDMaestro) |
| **Joystick icon** | Extended DirectInput virtual joystick (requires HIDMaestro) |
| **Keyboard icon** | Keyboard+Mouse output (no driver needed) |
| **Musical note icon** | MIDI output device (requires Windows MIDI Services) |

### Dimmed Buttons

Each type button uses the **TypeSwitchButton** style with a dark gray hover effect. A button appears faded (opacity 0.35) when:

- **Driver not installed**. The cursor changes to a "no" icon (Cursor.No) and the tooltip names the missing driver. See [[Driver Management]].
- **Type at capacity**. The cursor changes to a "no" icon and the tooltip shows the limit.

The **Add Controller** card disappears when all 16 slots are in use or every type is at capacity.

---

## Choosing a Controller Type

You pick the type when creating a slot. You can also switch an existing slot's type by clicking the type icons on its [[Dashboard]] card.

### Xbox

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | 2 sticks, 2 triggers, 1 D-Pad, 11 buttons |
| **Best for** | Most modern PC games |

The default choice. Nearly every modern PC game supports Xbox controllers natively.

### PlayStation

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | 2 sticks, 2 triggers, 1 D-Pad, 14 buttons |
| **Best for** | PlayStation ports, PS button prompts, touchpad/gyro apps |

The slot ships as a DualShock 4 by default; switch to DualShock 3, DualSense, or DualSense Edge from the slot's HIDMaestro profile picker. Use this for PlayStation PC ports with Circle/Cross/Triangle/Square prompts, emulators needing touchpad or light bar, or streaming motion data via the [[DSU Motion Server]].

### Extended (HIDMaestro)

| | |
|---|---|
| **Driver** | HIDMaestro |
| **Inputs** | Up to 8 axes, 128 buttons, 4 POV hats (fully customizable) |
| **Best for** | Flight sims, racing wheels, HOTAS setups, custom panels |

A customizable virtual joystick produced by a HIDMaestro Extended profile. A configuration bar on the slot's page sets exactly how many axes, buttons, and POV hats the device exposes, or selects one of HIDMaestro's 225+ device profiles (HOTAS, wheels, third-party gamepads). A schematic view shows the current layout, and the DirectInput device name shown in Windows comes from the active HIDMaestro profile.

Many simulation titles (DCS World, MSFS, X-Plane, iRacing) work best with DirectInput devices. Extended slots support HID PID 1.0 [[Force Feedback|force feedback]] (constant, ramp, periodic, and condition effects) through the HIDMaestro PID descriptor.

![Extended (HIDMaestro) Controller view: profile / customize bar at top, procedural schematic of the live HID layout below](images/pad-extended-configbar.png)

### Keyboard+Mouse

| | |
|---|---|
| **Driver** | None (always available) |
| **Outputs** | Key presses, mouse movement, mouse clicks, scroll wheel |
| **Best for** | Accessibility, games without controller support, desktop navigation |

Sends keyboard and mouse input to Windows instead of emulating a gamepad. Map buttons to keys, sticks to mouse movement, and triggers to scroll. Useful for:

- Older PC games without controller support
- Accessibility setups where a gamepad is easier than a keyboard
- Desktop or non-game navigation
- Mixed controller + keyboard schemes

An interactive keyboard and mouse preview lights up in real time as you press buttons.

![Keyboard and mouse controller preview](images/pad-kbm-preview.png)

### MIDI

| | |
|---|---|
| **Driver** | Windows MIDI Services |
| **Outputs** | MIDI CC messages, MIDI Note On/Off messages |
| **Best for** | Music production, live performance, VJing, lighting control |

Creates a system-wide virtual MIDI device with no third-party loopback software needed. Axes send CC messages; buttons send Note On/Off. A configuration bar sets channel, CC count, note count, starting CC/note numbers, and velocity.

Turn any gamepad into a MIDI controller for DAWs (Ableton Live, FL Studio, Reaper), VJ software, or lighting apps.

![MIDI controller configuration](images/pad-midi-configbar.png)

> **Note:** MIDI slots cannot switch to other types, and vice versa. MIDI output is fundamentally different from gamepad output, so it stays isolated.

---

## Quick Type Reference

| Situation | Recommended Type |
|-----------|-----------------|
| Modern PC game (Elden Ring, Forza, Halo, etc.) | **Xbox** |
| PlayStation PC port with PS button prompts | **PlayStation** |
| Streaming gyro/motion to Cemu, Yuzu, or another emulator | **PlayStation** + DSU |
| Flight sim, racing sim, or space sim | **Extended** |
| HOTAS, racing wheel, or custom button box | **Extended** |
| Game with keyboard+mouse only | **Keyboard+Mouse** |
| Accessibility or desktop navigation | **Keyboard+Mouse** |
| DAW, VJ software, or stage lighting | **MIDI** |
| Not sure | **Xbox** |

When in doubt, start with Xbox. It has the widest compatibility and you can switch later.

---

## Slot Limits

Up to **16 slots total** across all types. Any mix is allowed within each type's individual cap.

### Per-Type Limits

| Type | Max Slots | Reason |
|------|:---------:|--------|
| **Xbox** | 16 | HIDMaestro creates all 16. XInput games see only the first 4; SDL/DirectInput games see all 16. |
| **PlayStation** | 16 | HIDMaestro creates all 16. SDL/DirectInput games see all of them. |
| **Extended** | 16 | HIDMaestro per-type slot cap, uniform with the other gamepad types. |
| **Keyboard+Mouse** | 16 | Capped at overall slot count |
| **MIDI** | 16 | Capped at overall slot count |

Most users need 1-4 slots. The 16-slot cap covers advanced setups like arcade cabinets, sim rigs, or multi-output MIDI stations.

### XInput 4-Slot Visibility Limit

The Windows **XInput API** only exposes **4 Xbox-type controllers**. This is a Windows limitation.

- **4 or fewer Xbox slots**. Every game sees all of them.
- **More than 4 Xbox slots**. All 16 exist and work. **XInput** games detect only the first 4; **SDL/DirectInput/raw HID** games see all 16.
- PlayStation slots are unaffected by XInput limits.
- DirectInput, Keyboard+Mouse, and MIDI slots are unaffected.

**Tip:** For more than 4 local-multiplayer gamepads, mix Xbox and PlayStation slots, or use Extended (no 4-controller limit).

### DSU/Cemuhook 4-Slot Limit

The [[DSU Motion Server|DSU/Cemuhook motion protocol]] supports a maximum of **4 slots**. Only the first 4 broadcast motion data. Slots 5-16 work normally for gamepad output but skip DSU. This is a protocol limitation.

---

## Enabling and Disabling Slots

Each slot has a **power button** (circle icon on the left of its [[Dashboard]] card). Click to toggle on or off.

| Color | Meaning |
|:-----:|---------|
| **Green** | Active and visible to games. Stays green during the HM-inactivity grace period (no inputs for `HmInactivityDestroyTimeoutSeconds`, default 60s; settable via [[Settings]]; 0 disables the timeout). |
| **Red** | Off. Games cannot see it. Settings are preserved. |
| **Yellow** | Enabled but blocked. No devices assigned, driver missing, engine stopped, or the inactivity timeout fired and the underlying virtual controller has been torn down (the slot configuration itself is preserved; reconnecting a device rebuilds the VC). |

Disabling a slot hides it from games without losing configuration.

---

## Deleting Slots

Click the **X** on a slot's [[Dashboard]] card or next to its name in the sidebar.

- The virtual controller is removed from the system.
- All settings (mappings, deadzones, macros) are permanently deleted.
- Physical devices are unassigned from this slot only.
- Remaining slots shift down (e.g., deleting slot 2 of four renumbers 3 and 4 to 2 and 3).

> **Tip:** To temporarily hide a controller without losing settings, disable the slot instead.

---

## Reordering Slots

Drag and drop controller cards on the [[Dashboard]] or sidebar entries to change slot order.

### How to Reorder

1. Click and hold a controller card or sidebar entry.
2. Drag to the desired position.
3. Release.

### Why Order Matters

Slot order determines controller numbering. **Controller 1** is whichever slot is first. Games assign player numbers based on this order, and emulators bind slots to player ports.

### What rebuilds on reorder

Within a group (Xbox / PlayStation / Extended), each visual position keeps a stable kernel-side controller. Reordering repoints the data identity (mappings, profile, devices) at that position; it does not move the kernel slot.

- **Same HIDMaestro profile on both moved slots.** Pure pointer swap. No destroy, no `Initializing…` flicker, no game disconnection. Three slots all using `xbox-360-wired`: swap any two of them and the kernel doesn't notice.
- **Different HIDMaestro profiles.** Only the specific positions whose profile actually changed are rebuilt at their new visual location. Other slots in the same reorder, including same-profile slots that moved alongside, stay zero-flicker. Two slots, one `xbox-360-wired` and one `xbox-series-xs-bt`: swap them and each gets rebuilt with the right profile at its new position.
- **Disabled or awaiting-devices slots.** Invisible to the kernel. Moving them around touches no live VC.

Visual position is the kernel-slot anchor. Pad index is the data identity. Reorders move the data identity; the kernel slot stays put unless the profile at that position has to change.

### Automatic Type Grouping

New slots group by type: Xbox first, then PlayStation, Extended, Keyboard+Mouse, and MIDI. This keeps XInput numbering predictable.

You can override grouping by dragging slots manually.

---

## Navigating to a Slot

Click a controller card on the [[Dashboard]] or its sidebar entry to open the slot's configuration page:

- [[3D and 2D Visualization]]: Interactive controller model
- [[Button and Axis Mappings]]: Map physical inputs to virtual outputs
- [[Stick Deadzones]]: Thumbstick deadzone and response curves
- [[Trigger Deadzones]]: Trigger range and deadzone
- [[Force Feedback]]: Rumble passthrough and strength
- [[Macros]]: Button combo triggers and action sequences

---

## Multi-Slot Device Assignment

A single physical controller can feed input into **multiple slots at once**.

### Use Cases

- **Split output**. One controller drives an Xbox slot (for the game) and a MIDI slot (for music) simultaneously.
- **Mirrored output**. Same controller into two Xbox slots so two in-game characters move identically.
- **Sim rigs**. Route one HOTAS to multiple Extended slots with different axis configurations.

### How to Assign

1. **[[Devices]] page**. Each device card shows numbered slot toggles. Click a number to assign or unassign.
2. **Sidebar**. Drag a device onto a sidebar controller entry.

Each slot-device pairing has independent mappings, deadzones, and settings. The same controller in slot 1 and slot 3 can have completely different configurations.

---

## Related Pages

- [[Dashboard]]: Virtual controller cards and engine status
- [[Devices]]: Assign physical controllers to slots
- [[Installation]]: First-time setup and driver installation
- [[Profiles]]: Save and switch slot configurations per game
- [[3D and 2D Visualization]]: Interactive controller model
- [[Button and Axis Mappings]]: Map physical inputs to virtual outputs
- [[Stick Deadzones]]: Thumbstick deadzone and response curves
- [[Trigger Deadzones]]: Trigger range and deadzone
- [[Force Feedback]]: Rumble passthrough and strength
- [[Macros]]: Button combo triggers and action sequences
- [[Settings]]: Engine, appearance, and driver configuration
- [[Driver Management]]: Driver requirements per controller type
