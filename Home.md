<div align="center">

<img src="images/icon.png" alt="PadForge" width="128">

# PadForge

**Make any input look like any controller.**

Plug in a steering wheel. The game sees a PlayStation pad. Use a DualSense. The game sees an Xbox 360. Map your keyboard. The game sees a flight stick. Open a tab on your phone. That tab becomes a gamepad your PC games can use.

![Dashboard](images/dashboard.png)

<a href="https://github.com/hifihedgehog/HIDMaestro"><img src="images/hidmaestro-logo-dark.png" alt="HIDMaestro" width="96"></a>

*Powered by HIDMaestro — one driver, 225+ device profiles.*

</div>

---

## New in PadForge 3.2

- **Bulk virtual-controller enable/disable shortcut.** A new profile-shortcut mode toggles every created controller on or off with one combo press. A bottom-of-screen flyout confirms the new state.
- **Xbox Impulse Triggers passthrough.** Forza, Gears, Halo, and any game that drives Xbox impulse trigger motors now reaches the real trigger motors on your assigned physical Xbox One, Elite, or Series pad. The same trigger data also routes to assigned DualSense pads as Adaptive Trigger Vibration — automatic, no setup.
- **Independent trigger-side Audio Bass Rumble.** Trigger motors can run their own audio-driven rumble with separate sensitivity, bass cutoff, and per-trigger scale, alongside the existing main-motor audio rumble.
- **Constant Trigger Force.** A per-device toggle plus two sliders apply a continuous force to each trigger motor until you turn it off. Game-driven trigger force overrides while active and resumes when the game stops.
- **Gyro Aim Engage button picker subtitle.** The device-name subtitle now sits under the dropdown, matching the mapping-row pattern across the rest of the app.
- **Stable selection across language switches.** The Profile Shortcuts dropdowns no longer clear their selection when you change the app language.

See the [Release Notes](https://github.com/hifihedgehog/PadForge/releases) for the full per-version change list.

---

## Get started

Three pages cover everything you need to install PadForge and create your first virtual controller.

| | Page | What it covers |
|:---:|---|---|
| ⬇️ | [Installation](Installation) | Download the portable EXE. System requirements (Windows 10/11, x64). First-run setup. Optional drivers. |
| 🎮 | [Dashboard](Dashboard) | The main screen. Engine status, controller slots, motion server, web controller, and driver health on one screen. |
| ➕ | [Controller Slots](Controller-Slots) | How to add, configure, reorder, enable, disable, and delete virtual controllers. Up to 16, across five types. |

---

## Pick a virtual controller type

Each type maps your physical inputs to a different shape of virtual device. Pick the one matching the game you're playing.

| Type | Use when |
|---|---|
| **Xbox** (360 / One / Series / Elite / Adaptive) | The game wants an Xbox-style controller. The most common choice for Steam, Epic, and Microsoft Store games. |
| **PlayStation** (DualShock 4 / DualSense / DualSense Edge) | The game has special DualShock or DualSense features (PlayStation prompts, touchpad, gyro, adaptive triggers, lightbar). |
| **Extended** | Flight sticks, racing wheels, HOTAS throttles, third-party gamepads. 225+ HIDMaestro profiles cover specific hardware. A Custom mode lets you build a HID descriptor from scratch (up to 8 axes, 128 buttons, 4 POV hats). |
| **MIDI** | You're using the controller for music. Sticks become Control Change. Buttons become Note On / Off. |
| **Keyboard + Mouse** | The game has no controller support at all. Map physical inputs to virtual key presses and mouse moves. |

---

## Map a button or axis

Three ways to bind a mapping. Pick whichever feels faster for what you're doing.

1. **Press the button** on your physical controller while the **Mappings** tab is open. PadForge records it.
2. **Pick from a dropdown.** Every input the controller exposes is in the list (including raw HID buttons past the standard 11).
3. **Click Map All.** PadForge walks you through every output button and axis one at a time. PlayStation slots end the sequence with TouchpadClick.

See [Button and Axis Mappings](Button-and-Axis-Mappings) for the full mapping reference.

---

## Tune the feel

PadForge has six deadzone shapes (Scaled Radial, Radial, Axial, Hybrid, Sloped Scaled Axial, Sloped Axial), per-axis anti-deadzone, draggable sensitivity curves, and per-direction max range. The defaults are set so most controllers feel right with zero changes.

| | Page | What it covers |
|:---:|---|---|
| ○ | [Stick Deadzones](Stick-Deadzones) | Per-axis deadzone shapes, anti-deadzone, center calibration, sensitivity curves with draggable points, per-direction max range. |
| ▮ | [Trigger Deadzones](Trigger-Deadzones) | Trigger floor and ceiling. Anti-deadzone. Sensitivity curves. Up to 8 triggers shared with sticks for Extended profiles. |
| 〰 | [Force Feedback](Force-Feedback) | Rumble passthrough. HID PID 1.0 force feedback for wheels and joysticks. Audio bass rumble synthesized from system audio. |
| ∧ | [Adaptive Triggers](Adaptive-Triggers) | Seven DualSense trigger effect modes. Live preview that draws the resistance and amplitude curve. One-click GameCube preset. |
| ☀ | [Lighting](Lighting) | Thirteen DualSense / DualShock 4 lightbar modes including audio-pulse, audio-band, and input-reactive. |

---

## Power features

| | Page | What it covers |
|:---:|---|---|
| ⚡ | [Macros](Macros) | Combo triggers (up to 8 buttons, axes, POV directions). Action sequences with key presses, mouse moves, scroll, volume, lightbar overrides, rumble overrides. Four fire modes. |
| 🔄 | [Profiles](Profiles) | Per-app profiles that switch when a matching game gains focus. Controller-shortcut combos to cycle profiles or toggle the PadForge window. |
| 🧷 | [Devices](Devices) | Every detected gamepad, joystick, keyboard, and mouse as a card. Per-device hiding. Live raw input. Force Raw Joystick mode for SDL3 misidentification. |
| ➡️ | [DSU Motion Server](DSU-Motion-Server) | Broadcast gyro and accelerometer to Cemu, Dolphin, Yuzu, and Ryujinx over UDP port 26760. |
| 🌐 | [Web Controller](Web-Controller) | Built-in server. Open a browser tab on any phone over Wi-Fi. Touch buttons, sticks, triggers, rumble feedback. |

---

## Behind the scenes

| | Page | What it covers |
|:---:|---|---|
| ⚙️ | [Settings](Settings) | Language (10 locales). Theme. Polling interval. Auto-start. Window behavior. Driver install controls. |
| ⚒ | [Driver Management](Driver-Management) | HIDMaestro (required, auto-installed on first run). HidHide (optional, for hiding physical controllers). Windows MIDI Services (optional, for the MIDI controller type). |
| ⏱ | [Input Precision](Input-Precision) | 1000 Hz polling with sub-millisecond jitter. Bit-perfect axis pipeline. The math behind deadzones and sensitivity curves. |
| ❓ | [Troubleshooting](Troubleshooting) | Common problems and fixes. No devices detected. Virtual controller not appearing in games. Double input. Driver install failures. Rumble issues. |

---

## Developer reference

PadForge is open source. These pages document every layer of the codebase for contributors and forks.

| | Page | What it covers |
|:---:|---|---|
| 🏗 | [Architecture Overview](Architecture-Overview) | The 2-project .NET 10 solution. Project layout. SDL3-only input philosophy. MVVM model. Multi-thread layout. |
| 🔁 | [Input Pipeline](Input-Pipeline) | The 6-step polling loop from SDL device enumeration through mapping, merge, macros, virtual controller output. |
| 📡 | [SDL3 Integration](SDL3-Integration) | The P/Invoke layer. Hint configuration. Device enumeration with HIDMaestro filter. Gamepad vs joystick API dispatch. Custom SDL3 fork. |
| 🕹 | [Virtual Controllers](Virtual-Controllers) | The IVirtualController interface across five backends. HM lifecycle. Bubble-up cascade. |
| 📝 | [HIDMaestro Deep Dive](HIDMaestro-Deep-Dive) | The contract between PadForge and HIDMaestro. SDK surface. OpenXInput shim. Three-surface architecture. |
| 💾 | [Settings and Serialization](Settings-and-Serialization) | PadForge.xml file format. UserDevice / UserSetting / PadSetting. AppSettingsData. Cross-layout mapping translation. Backward compatibility. |
| 🔗 | [Services Layer](Services-Layer) | InputService, SettingsService, DeviceService, RecorderService, DsuMotionServer, ForegroundMonitorService, WebControllerServer. |
| 📊 | [ViewModels](ViewModels) | ViewModelBase. MainViewModel. DashboardViewModel. PadViewModel. DevicesViewModel. SettingsViewModel. Weak-event CultureChanged for live language switching. |
| 🖼 | [XAML Views](XAML-Views) | MainWindow shell, page hierarchy, custom controls, value converters, theme switching. |
| 🎮 | [3D Model System](3D-Model-System) | HelixToolkit rendering. ControllerModelBase. Per-controller meshes. Click-to-record via ray-cast hit testing. |
| 🗺 | [2D Overlay System](2D-Overlay-System) | Resolution-independent PNG overlays. ControllerOverlayLayout generation. Schematic view for Extended profiles. |
| 📨 | [DSU Protocol Implementation](DSU-Protocol-Implementation) | MotionSnapshot. DsuMotionServer UDP socket. Packet format. CRC32. Subscription management. |
| 🔧 | [Driver Installation Internals](Driver-Installation-Internals) | DriverInstaller class. HIDMaestro INF install. HidHide WiX bootstrapper. Windows MIDI Services release query. |
| 📦 | [Engine Library](Engine-Library) | PadForge.Engine assembly. Gamepad struct. ExtendedRawState. KbmRawState. ForceFeedbackState. IInputDevice surface. |
| 🛠 | [Build and Publish](Build-and-Publish) | Building from source. Single-file publish. Native DLL packaging. Release workflow. |

---

<div align="center">

Built on SDL3, HIDMaestro, OpenXInput, HelixToolkit, .NET 10 WPF, and Fluent Design.

</div>
