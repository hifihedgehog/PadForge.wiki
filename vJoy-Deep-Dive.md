# vJoy Deep Dive

Low-level technical reference for PadForge's vJoy virtual controller integration. Covers driver internals, HID descriptor construction, registry structure, FFB architecture, device lifecycle management, P/Invoke layer, and runtime fixes.

**Primary source file:** `PadForge.App/Common/Input/VJoyVirtualController.cs` (~2950 lines)

---

## Table of Contents

- [vjoy.sys Driver Behavior](#vjoy-sys-driver-behavior)
- [P/Invoke Layer](#p-invoke-layer)
- [HID Report Descriptor Format](#hid-report-descriptor-format)
- [Batch Output via UpdateVJD](#batch-output-via-updatevjd)
- [Y-Axis Inversion](#y-axis-inversion)
- [Continuous POV Hats](#continuous-pov-hats)
- [Registry Structure](#registry-structure)
- [WriteDeviceDescriptors](#writedevicedescriptors)
- [FFB HID PID Descriptor](#ffb-hid-pid-descriptor)
- [FFB Communication Paths](#ffb-communication-paths)
- [FFB Callback Routing](#ffb-callback-routing)
- [Device Node Lifecycle](#device-node-lifecycle)
- [Generation-Based Re-Acquire](#generation-based-re-acquire)
- [CountExistingDevices](#countexistingdevices)
- [RestartDeviceNode](#restartdevicenode)
- [DisableDeviceNode](#disabledevicenode)
- [Driver Installation](#driver-installation-driverinstaller)
- [VID/PID Filtering](#vid-pid-filtering)
- [Diagnostic Tools](#diagnostic-tools)
- [Runtime Fixes](#runtime-fixes-v200-rc2)

---

## vjoy.sys Driver Behavior

### The Phantom Controller Bug

The vJoy driver (`vjoy.sys`) reads ALL `DeviceNN` registry keys from `HKLM\SYSTEM\CurrentControlSet\services\vjoy\Parameters\` on every device node it binds to. Each device node creates one HID top-level collection per registry key.

With N device nodes and N registry keys:
- Each node creates N HID collections
- Total controllers visible in joy.cpl: **N x N = N-squared**
- Only N of these are real (one per key); the rest are phantoms

**Example:** 2 device nodes + 2 registry keys (Device01, Device02):
- Node 1 reads Device01, Device02 -> creates 2 collections
- Node 2 reads Device01, Device02 -> creates 2 collections
- Result: 4 controllers in joy.cpl, but only 2 are functional

### The Fix: Single-Node Model

PadForge always maintains exactly 1 `ROOT\HIDCLASS` device node. The number of virtual joysticks is controlled solely by the number of `DeviceNN` registry keys:

- **Scale up:** Add DeviceNN keys, restart the node.
- **Scale down:** Remove excess DeviceNN keys, restart the node.
- **All inactive:** Fully remove the node via `SetupDiRemoveDevice`. All HID children (including VJOYRAWPDO) are completely removed from the PnP tree, so they disappear from both joy.cpl and WMI/CIM queries. On next `EnsureDevicesAvailable(N>0)`, the `existingNodes==0` path creates a fresh node.

The stale-DLL-handle concern (vJoyInterface.dll caching device handles internally) is resolved by the modified vJoyInterface.dll, which clears `StatNS_global` on PnP QUERYREMOVE notifications. This allows transparent handle re-acquisition after device node recreation.

### Former Red Herrings

- **DisableFfbChildren:** Was thought to cause phantom doubling via COL02 (the FFB collection). Actually, PID_0FFB hardware ID means "no FFB", so COL02 was never created. The doubling was always from multiple device nodes. Removed.
- **TrimDeviceNodes:** Tried to trim excess nodes at runtime. Replaced by the single-node model.

---

## P/Invoke Layer

### vJoyInterface.dll Loading

PadForge uses direct `[DllImport("vJoyInterface.dll")]` for all vJoy API calls -- no NuGet package dependency. This is consistent with the `xinput1_4.dll` P/Invoke pattern used elsewhere.

**`EnsureDllLoaded()`** preloads the DLL into the process via `NativeLibrary.TryLoad`:

```
1. If already loaded (_dllLoaded == true), return immediately.
2. Try NativeLibrary.TryLoad("vJoyInterface.dll") -- default search paths.
3. If not found, try C:\Program Files\vJoy\vJoyInterface.dll (root directory).
4. If not found, try C:\Program Files\vJoy\x64\vJoyInterface.dll (legacy arch subdirectory).
5. On success, set _dllLoaded = true. On failure, leave false -- will retry next call.
```

**Key design decisions:**
- **Only caches success.** If the DLL was not found (e.g., user installed vJoy after app startup), the next call retries the load. This avoids permanent failure on first launch before driver install.
- **Do NOT use `NativeLibrary.SetDllImportResolver`.** It hijacks the _entire_ assembly's DLL resolution for all `[DllImport]` calls, breaking xinput1_4.dll and other native imports. `NativeLibrary.TryLoad` is the targeted, per-library approach.
- **Graceful degradation.** All public entry points (`CheckVJoyInstalled`, `FindFreeDeviceId`, etc.) catch `DllNotFoundException` and return safe defaults. The app works fully without vJoy installed.

### VJoyNative Static Class

All P/Invoke declarations are grouped in `VJoyNative`:

```csharp
internal static class VJoyNative
{
    private const string DLL = "vJoyInterface.dll";

    // All functions use CallingConvention.Cdecl (C DLL convention).

    // Core device lifecycle
    bool vJoyEnabled();
    VjdStat GetVJDStatus(uint rID);
    bool AcquireVJD(uint rID);
    void RelinquishVJD(uint rID);
    bool ResetVJD(uint rID);
    bool UpdateVJD(uint rID, ref JoystickPositionV2 pData);

    // FFB callback registration
    void FfbRegisterGenCB(FfbGenCB cb, IntPtr data);

    // FFB packet parsers (Ffb_h_* family)
    uint Ffb_h_DeviceID(IntPtr packet, ref uint deviceId);
    uint Ffb_h_Type(IntPtr packet, ref FFBPType type);
    uint Ffb_h_EffectBlockIndex(IntPtr packet, ref uint index);
    uint Ffb_h_Eff_Report(IntPtr packet, ref FFB_EFF_REPORT effect);
    uint Ffb_h_Eff_Constant(IntPtr packet, ref FFB_EFF_CONSTANT effect);
    uint Ffb_h_Eff_Ramp(IntPtr packet, ref FFB_EFF_RAMP effect);
    uint Ffb_h_Eff_Period(IntPtr packet, ref FFB_EFF_PERIOD effect);
    uint Ffb_h_Eff_Cond(IntPtr packet, ref FFB_EFF_COND effect);
    uint Ffb_h_EffOp(IntPtr packet, ref FFB_EFF_OP operation);
    uint Ffb_h_DevCtrl(IntPtr packet, ref FFB_CTRL control);
    uint Ffb_h_DevGain(IntPtr packet, ref byte gain);
}
```

The `Ffb_h_*` family are non-zero-return-on-error functions: they return 0 on success, non-zero on parse failure. PadForge checks `!= 0` and bails early.

### SetupAPI / CfgMgr32 P/Invoke

Two additional P/Invoke static classes are defined at the top of the file for device node management:

- **`CfgMgr32`** -- `cfgmgr32.dll` imports: `CM_Locate_DevNodeW`, `CM_Disable_DevNode`. Used as fallback when SetupAPI disable fails.
- **`SetupApiRestart`** -- `setupapi.dll` imports: `SetupDiGetClassDevsW`, `SetupDiEnumDeviceInfo`, `SetupDiGetDeviceInstanceIdW`, `SetupDiSetClassInstallParamsW`, `SetupDiCallClassInstaller`, `SetupDiRemoveDevice`, `SetupDiDestroyDeviceInfoList`. Used for DICS_PROPCHANGE restart, DICS_DISABLE, DICS_ENABLE, and SetupDiRemoveDevice operations.

These are used directly from C# (no PowerShell needed) for runtime device node management. The PowerShell script path is only used for initial device node _creation_ (which requires the `newdev.dll` `UpdateDriverForPlugAndPlayDevicesW` call for driver binding).

### RefreshVJoyDllHandles

The Brunner fork of vJoyInterface.dll creates a hidden desktop window with class name `"win32app_vJoyInterface_DLL"` during `InitDll()`. PadForge sends `WM_DEVICECHANGE / DBT_DEVICEQUERYREMOVE` to this window via `FindWindowW` + `SendMessageW` to force the DLL to close its internal `h0` control device handle and clear the namespace cache. Without this, device node disable/restart operations block for ~5 seconds waiting for the handle timeout.

### JoystickPositionV2 Struct

The `JoystickPositionV2` struct matches `_JOYSTICK_POSITION_V2` from vJoy's `public.h` (108 bytes, explicit layout):

```csharp
[StructLayout(LayoutKind.Explicit, Size = 108)]
internal struct JoystickPositionV2
{
    [FieldOffset(0)]   byte bDevice;       // 1-based device index
    [FieldOffset(4)]   int  wThrottle;     // axis index 15
    [FieldOffset(8)]   int  wRudder;       // axis index 14
    [FieldOffset(12)]  int  wAileron;      // axis index 13
    [FieldOffset(16)]  int  wAxisX;        // axis index 0
    [FieldOffset(20)]  int  wAxisY;        // axis index 1
    [FieldOffset(24)]  int  wAxisZ;        // axis index 2
    [FieldOffset(28)]  int  wAxisXRot;     // axis index 3
    [FieldOffset(32)]  int  wAxisYRot;     // axis index 4
    [FieldOffset(36)]  int  wAxisZRot;     // axis index 5
    [FieldOffset(40)]  int  wSlider;       // axis index 6
    [FieldOffset(44)]  int  wDial;         // axis index 7
    [FieldOffset(48)]  int  wWheel;        // axis index 8
    [FieldOffset(52)]  int  wAxisVX;       // axis index 9
    [FieldOffset(56)]  int  wAxisVY;       // axis index 10
    [FieldOffset(60)]  int  wAxisVZ;       // axis index 11
    [FieldOffset(64)]  int  wAxisVBRX;     // axis index 12
    [FieldOffset(68)]  int  wAxisVBRY;     // (unused in current builds)
    [FieldOffset(72)]  int  wAxisVBRZ;     // (unused in current builds)
    [FieldOffset(76)]  int  lButtons;      // Buttons 1-32 bitmask
    [FieldOffset(80)]  uint bHats;         // POV 1 (continuous: 0-35900, centered: 0xFFFFFFFF)
    [FieldOffset(84)]  uint bHatsEx1;      // POV 2
    [FieldOffset(88)]  uint bHatsEx2;      // POV 3
    [FieldOffset(92)]  uint bHatsEx3;      // POV 4
    [FieldOffset(96)]  int  lButtonsEx1;   // Buttons 33-64
    [FieldOffset(100)] int  lButtonsEx2;   // Buttons 65-96
    [FieldOffset(104)] int  lButtonsEx3;   // Buttons 97-128
}
```

The field ordering in the struct does NOT match the HID descriptor axis ordering. The HID descriptor emits axes in usage order (X, Y, Z, RX, RY, RZ, Slider, Dial, ...) but the struct has wThrottle/wRudder/wAileron before wAxisX. vJoyInterface.dll internally translates between struct offsets and HID report byte offsets.

---

## HID Report Descriptor Format

Built by `BuildHidDescriptor(byte reportId, int nAxes, int nButtons, int nPovs)`.

### Parameter Clamping

Input parameters are clamped before descriptor construction:

```csharp
nAxes = Math.Clamp(nAxes, 0, 8);      // Only first 8 usages supported
nButtons = Math.Clamp(nButtons, 0, 128);
nPovs = Math.Clamp(nPovs, 0, 4);
```

The `nAxes` parameter only activates the first 8 axis usages (X through Dial). Indices 8-15 (Wheel through Throttle) are always emitted as constant padding in current builds, reserving the byte positions for future use.

### Fixed Report Layout

The report always has a **fixed 97-byte** layout regardless of how many axes/buttons/POVs are active:

```
[1 byte]   Report ID
[64 bytes]  16 axes x 4 bytes each (32-bit)
[16 bytes]  4 POV hats x 4 bytes each (32-bit continuous)
[16 bytes]  128 button bits
= 97 bytes total
```

Disabled axes/POVs/buttons are emitted as constant padding so byte offsets always match. This is critical for vJoyInterface.dll compatibility -- it expects fields at fixed offsets within the JOYSTICK_POSITION_V2 struct.

### Report Size Calculation

The report size is deterministic because every section uses fixed-width padding:

| Section | Active bits | Padding bits | Total bits | Total bytes |
|---------|-------------|--------------|------------|-------------|
| Axes | nAxes x 32 | (16-nAxes) x 32 | 512 | 64 |
| POV hats | nPovs x 32 | (4-nPovs) x 32 | 128 | 16 |
| Buttons | nButtons x 1 | (128-nButtons) x 1 | 128 | 16 |
| **Total data** | | | **768** | **96** |
| Report ID | | | 8 | 1 |
| **Grand total** | | | **776** | **97** |

The FFB/PID descriptor is appended _after_ the input report sections but _inside_ the Application collection. It adds Output and Feature reports (separate HID report types) and does not affect the input report size.

### Axis Usages

16 HID axis usages from the Generic Desktop page (0x01):

| Index | Usage ID | Name | JoystickPositionV2 field |
|---|---|---|---|
| 0 | 0x30 | X | wAxisX |
| 1 | 0x31 | Y | wAxisY |
| 2 | 0x32 | Z | wAxisZ |
| 3 | 0x33 | RX (Rotation X) | wAxisXRot |
| 4 | 0x34 | RY (Rotation Y) | wAxisYRot |
| 5 | 0x35 | RZ (Rotation Z) | wAxisZRot |
| 6 | 0x36 | Slider | wSlider |
| 7 | 0x37 | Dial | wDial |
| 8 | 0x38 | Wheel | wWheel |
| 9 | 0xC4 | Accelerator | wAxisVX |
| 10 | 0xC5 | Brake | wAxisVY |
| 11 | 0xC6 | Clutch | wAxisVZ |
| 12 | 0xC8 | Steering | wAxisVBRX |
| 13 | 0xB0 | Aileron | wAileron |
| 14 | 0xBA | Rudder | wRudder |
| 15 | 0xBB | Throttle | wThrottle |

Each axis is 32-bit:
- **Active axis:** `USAGE(id) + INPUT(Data, Var, Abs)` -- `09 <usage> 81 02`
- **Inactive axis:** `INPUT(Cnst, Ary, Abs)` -- `81 01` (constant padding, no usage declaration)

Logical range: 0 to 32767 (0x7FFF). All axes share REPORT_SIZE(32) and REPORT_COUNT(1) set once before the Physical collection.

### Xbox 360 Default Layout

When no per-device config is provided, `WriteDeviceDescriptors` uses the Xbox 360 default: 6 axes (X, Y, Z, RX, RY, RZ), 11 buttons (A/B/X/Y/LB/RB/Back/Start/LS/RS/Guide), 1 POV hat. The axis mapping is:

| Gamepad Input | vJoy Axis | Usage |
|---|---|---|
| Left Stick X | X (0x30) | wAxisX |
| Left Stick Y | Y (0x31) | wAxisY (inverted) |
| Left Trigger | Z (0x32) | wAxisZ |
| Right Stick X | RX (0x33) | wAxisXRot |
| Right Stick Y | RY (0x34) | wAxisYRot (inverted) |
| Right Trigger | RZ (0x35) | wAxisZRot |

### Descriptor Structure (Byte-Level)

```
05 01              USAGE_PAGE (Generic Desktop)
15 00              LOGICAL_MINIMUM (0)
09 04              USAGE (Joystick)
A1 01              COLLECTION (Application)
  05 01              USAGE_PAGE (Generic Desktop)
  85 <reportId>      REPORT_ID
  09 01              USAGE (Pointer)
  15 00              LOGICAL_MINIMUM (0)
  26 FF 7F           LOGICAL_MAXIMUM (32767)
  75 20              REPORT_SIZE (32)
  95 01              REPORT_COUNT (1)
  A1 00              COLLECTION (Physical)
    [for each of 16 axes:]
      if active:  09 <usage>  81 02   (Data, Var, Abs)
      if padding:             81 01   (Cnst, Ary, Abs)
  C0                 END_COLLECTION (Physical)

  [POV section - 128 bits total (4 x 32-bit DWORDs)]
  if nPovs > 0:
    15 00                    LOGICAL_MINIMUM (0)
    27 3C 8C 00 00           LOGICAL_MAXIMUM (35900)
    35 00                    PHYSICAL_MINIMUM (0)
    47 3C 8C 00 00           PHYSICAL_MAXIMUM (35900)
    65 14                    UNIT (Eng Rot: Angular Pos)
    75 20                    REPORT_SIZE (32)
    95 01                    REPORT_COUNT (1)
    [for each active POV (up to nPovs):]
      09 39                  USAGE (Hat Switch)
      81 02                  INPUT (Data, Var, Abs)
    [if nPovs < 4:]
      95 <4-nPovs>           REPORT_COUNT (remaining)
      81 01                  INPUT (Cnst, Ary, Abs)
  else:
    75 20                    REPORT_SIZE (32)
    95 04                    REPORT_COUNT (4)
    81 01                    INPUT (Cnst, Ary, Abs)

  [Buttons section - 128 bits total]
  05 09              USAGE_PAGE (Button)
  15 00              LOGICAL_MINIMUM (0)
  25 01              LOGICAL_MAXIMUM (1)
  55 00              UNIT_EXPONENT (0)
  65 00              UNIT (None)
  19 <min>           USAGE_MINIMUM (1 if nButtons>0, else 0)
  29 <nButtons>      USAGE_MAXIMUM
  75 01              REPORT_SIZE (1)
  95 <nButtons>      REPORT_COUNT
  81 02              INPUT (Data, Var, Abs)
  [if nButtons < 128:]
    75 <128-nButtons>  REPORT_SIZE (padding bits)
    95 01              REPORT_COUNT (1)
    81 01              INPUT (Cnst, Ary, Abs)

  [FFB/PID descriptor - appended here, inside Application collection]

C0                 END_COLLECTION (Application)
```

---

## Batch Output via UpdateVJD

PadForge uses a **single `UpdateVJD` call per frame per controller** to submit all axis, button, and POV state in one kernel IOCTL. This is critical for performance.

### Why NOT Individual Set Calls

The vJoy SDK provides per-field functions: `SetAxis(value, rID, usage)`, `SetBtn(value, rID, btnN)`, `SetDiscPov(value, rID, nPov)`. Each of these is a separate `DeviceIoControl` call into the kernel driver. For a typical Xbox 360 layout:

```
6 axes + 11 buttons + 1 POV = 18 individual IOCTLs per frame
```

Each IOCTL incurs ~1-2ms of kernel round-trip time. At 1000Hz polling with 2 controllers:

```
2 controllers x 18 IOCTLs x ~1ms = ~36ms per frame
Available frame budget at 1000Hz: 1ms
Result: effective rate drops to ~11Hz
```

`UpdateVJD` packs the entire `JoystickPositionV2` struct (108 bytes) into a single IOCTL, regardless of how many axes/buttons/POVs are active. At 1000Hz with 16 controllers, the overhead is 16 IOCTLs per frame -- well within budget.

### SubmitGamepadState Flow

```
SubmitGamepadState(Gamepad gp)
  |-- Check generation (re-acquire if stale)
  |-- Convert signed axes to unsigned (0..32767)
  |-- Apply Y-axis inversion for LY and RY
  |-- Map triggers: 0..65535 -> 0..32767
  |-- Build button bitmask (11 bits: A/B/X/Y/LB/RB/Back/Start/LS/RS/Guide)
  |-- Convert D-Pad to continuous POV (8-way)
  |-- Pack into JoystickPositionV2 struct
  |-- Call UpdateVJD(deviceId, ref pos)
```

### SubmitRawState Flow

For custom vJoy configurations with arbitrary axis/button/POV counts, `SubmitRawState(VJoyRawState raw)` bypasses the Gamepad struct entirely:

- Axes: `raw.Axes[]` signed short array, each converted to `(value + 32768) / 2`
- Buttons: `raw.Buttons[]` uint array mapped to `lButtons` / `lButtonsEx1` / `Ex2` / `Ex3`
- POVs: `raw.Povs[]` int array, `-1` maps to `0xFFFFFFFF` (centered)

---

## Y-Axis Inversion

### The Problem

HID convention is Y-down = maximum value (like screen coordinates). Gamepad convention is Y-up = positive (push stick up = positive ThumbLY). Without inversion, pushing the stick up would register as down in games reading the vJoy device.

### The Formula

```
vJoyY = 32767 - (ThumbLY + 32768) / 2
```

**Derivation:**

1. **Input range:** `ThumbLY` is `short` (-32768 to +32767)
2. **Shift to unsigned:** `ThumbLY + 32768` gives 0 to 65535
3. **Scale to vJoy range:** `/ 2` gives 0 to 32767
4. **Invert:** `32767 - value` flips the direction

| Stick Position | ThumbLY | +32768 | /2 | 32767- | Result |
|---|---|---|---|---|---|
| Full up | +32767 | 65535 | 32767 | 0 | 0 (HID minimum = up) |
| Center | 0 | 32768 | 16384 | 16383 | ~center |
| Full down | -32768 | 0 | 0 | 32767 | 32767 (HID maximum = down) |

Only LY (wAxisY) and RY (wAxisYRot) are inverted. LX, RX, and trigger axes use the non-inverted formula: `(value + 32768) / 2`.

### Trigger Scaling

Triggers use a different input range (0-65535 unsigned) and a different conversion:

```
vJoyTrigger = gp.LeftTrigger * 32767 / 65535
```

No inversion needed -- triggers are unidirectional (0 = released, max = fully pressed).

---

## Continuous POV Hats

PadForge uses **continuous POV** (not discrete) to support 8-way D-Pad diagonals.

### Why Not Discrete

Discrete POV uses 4-bit nibble values (0=Up, 1=Right, 2=Down, 3=Left, 0xF=centered). This only supports 4 cardinal directions -- no diagonals. Some HID implementations extend discrete to 8 values, but this is non-standard and many drivers ignore the extra values.

Continuous POV uses a 32-bit integer representing direction in hundredths of degrees (0 to 35900), giving arbitrary angular precision. The HID descriptor declares `LOGICAL_MAXIMUM(35900)` and `UNIT(Eng Rot: Angular Pos)`.

### POV Value Table

| Direction | Centidegrees Value | D-Pad Buttons |
|---|---|---|
| North (Up) | 0 | Up |
| Northeast | 4500 | Up + Right |
| East (Right) | 9000 | Right |
| Southeast | 13500 | Down + Right |
| South (Down) | 18000 | Down |
| Southwest | 22500 | Down + Left |
| West (Left) | 27000 | Left |
| Northwest | 31500 | Up + Left |
| Centered | 0xFFFFFFFF (-1 signed) | None |

### POV Conversion Code

The D-Pad to continuous POV conversion checks all 8 diagonal combinations:

```csharp
if      (up && right)   pov = 4500;
else if (up && left)    pov = 31500;
else if (down && right) pov = 13500;
else if (down && left)  pov = 22500;
else if (up)            pov = 0;
else if (right)         pov = 9000;
else if (down)          pov = 18000;
else if (left)          pov = 27000;
else                    pov = -1;  // centered -> 0xFFFFFFFF
```

The 4 POV slots in `JoystickPositionV2` (bHats, bHatsEx1, bHatsEx2, bHatsEx3) map to the 4 continuous POV DWORDs in the HID report. Unused POVs are set to `0xFFFFFFFF` (centered).

---

## Registry Structure

### Device Descriptors

**Path:** `HKLM\SYSTEM\CurrentControlSet\services\vjoy\Parameters\DeviceNN` (NN = 01, 02, ..., 16)

Each DeviceNN subkey contains:
- `HidReportDescriptor` (REG_BINARY) -- the complete HID report descriptor byte array
- `HidReportDescriptorSize` (REG_DWORD) -- length of the descriptor in bytes

**Spelling note:** The registry value names are `HidReportDescriptor` and `HidReportDescriptorSize`. The compiled vjoy.sys uses these exact names (the vJoy source code header has misspellings, but the binary reads the correct names).

### OEMForceFeedback Keys

**Path:** `HKCU\System\CurrentControlSet\Control\MediaProperties\PrivateProperties\Joystick\OEM\VID_1234&PID_BEAD\OEMForceFeedback`

Required for DirectInput to enumerate the device as FFB-capable. Written by `EnsureFfbRegistryKeys()` on first call to `EnsureDevicesAvailable`. Runs under HKCU -- no elevation needed.

**Why these are necessary:** Even though vjoy.sys creates COL02 (the HID PID collection) with PID_BEAD, DirectInput has its own metadata lookup layer. Without the OEMForceFeedback keys, `IDirectInput8::EnumDevices` with the `DIEDFL_FORCEFEEDBACK` flag will not find the device, and `IDirectInputDevice8::GetCapabilities` will report no FFB support.

| Value | Type | Description |
|---|---|---|
| `CLSID` | REG_SZ | `{EEC6993A-B3FD-11D2-A916-00C04FB98638}` (HID PID FFB class driver) |
| `CreatedBy` | REG_BINARY | `00 08 00 00` |
| `Attributes` | REG_BINARY | 12 bytes: `00 00 00 00 40 42 0F 00 40 42 0F 00` (flags=0, maxForce=1000000, minForce=1000000) |

Under `OEMForceFeedback\Effects\`, 11 effect GUIDs with name and attributes:

| GUID | Name | Attribute byte 0 (HID Usage) |
|---|---|---|
| `{13541C20-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_ConstantForce | 0x26 |
| `{13541C21-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_RampForce | 0x27 |
| `{13541C22-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Square | 0x30 |
| `{13541C23-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Sine | 0x31 |
| `{13541C24-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Triangle | 0x32 |
| `{13541C25-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_SawtoothUp | 0x33 |
| `{13541C26-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_SawtoothDown | 0x34 |
| `{13541C27-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Spring | 0x40 |
| `{13541C28-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Damper | 0x41 |
| `{13541C29-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Inertia | 0x42 |
| `{13541C2A-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Friction | 0x43 |

Each effect subkey has a default string value (the name) and an `Attributes` REG_BINARY (20 bytes) containing the HID usage ID, effect category flags, and parameter capability bits.

---

## WriteDeviceDescriptors

```csharp
private static bool WriteDeviceDescriptors(int requiredCount, VJoyDeviceConfig[] perDeviceConfigs)
```

Writes HID report descriptors to the registry. Returns `true` only if actual registry changes occurred (written or deleted). This return value drives the decision of whether to restart the device node.

### When It Writes

Called from `EnsureDevicesAvailableCore` on every non-fast-path invocation. The fast path skips when `_currentDescriptorCount == requiredCount && !configsChanged`.

### Diff Detection

For each DeviceNN key, the method checks if the existing `HidReportDescriptor` binary value byte-for-byte matches the newly generated descriptor. Only if they differ (or the key doesn't exist) does it write:

```csharp
byte[] existing = devKey.GetValue("HidReportDescriptor") as byte[];
if (existing != null && existing.Length == descriptor.Length)
{
    needsWrite = false;
    for (int b = 0; b < descriptor.Length; b++)
        if (existing[b] != descriptor[b]) { needsWrite = true; break; }
}
```

This avoids disturbing live device nodes whose driver has already read the registry. If the content matches, no registry write occurs and `anyChanged` stays false -- preventing an unnecessary device node restart.

### Excess Key Removal

DeviceNN keys with `NN > requiredCount` are deleted via `baseKey.DeleteSubKeyTree(subKeyName, false)`. This scales down the number of virtual joysticks.

### Per-Device Configuration

The `VJoyDeviceConfig` struct allows each device to have a different axis/button/POV count:

```csharp
public struct VJoyDeviceConfig
{
    public int Axes;       // 0-8
    public int Buttons;    // 0-128
    public int Povs;       // 0-4
    public int Sticks;     // Thumbsticks (each uses 2 axes: X+Y)
    public int Triggers;   // Each uses 1 axis
}
```

When `perDeviceConfigs` is null, all devices get the Xbox 360 default (6 axes, 11 buttons, 1 POV).

---

## FFB HID PID Descriptor

Appended by `AppendFfbDescriptor(List<byte> d, byte reportId)` inside the Application collection, after the input report sections (axes, POVs, buttons). Transcribed from vJoy-Brunner's `hidReportDescFfb.h`.

### Report ID Offset Formula (CRITICAL)

FFB report IDs are computed by a local function:

```csharp
int tlid = reportId;  // 1-based device index
byte rid(int baseId) => (byte)(baseId + 0x10 * tlid);
```

This yields:

| Device | reportId (tlid) | Base 0x01 | Base 0x05 | Base 0x0A |
|--------|-----------------|-----------|-----------|-----------|
| 1 | 1 | 0x11 | 0x15 | 0x1A |
| 2 | 2 | 0x21 | 0x25 | 0x2A |
| 3 | 3 | 0x31 | 0x35 | 0x3A |
| 16 | 16 | 0x01+0x100=overflow | -- | -- |

**CRITICAL:** Must use `baseId + 0x10 * reportId`, NOT `0x10 * (reportId - 1)`. The wrong formula (off by 0x10) causes the first FFB report ID to collide with the joystick input report ID (0x01 for device 1), which breaks vjoy.sys device creation entirely -- the driver fails to initialize the device node because two different report types share the same ID.

The maximum effect block index is capped at `MAX_EBI = 0x64` (100 simultaneous effects per device).

### PID Descriptor Structure

The FFB descriptor is organized as a series of Output reports (game-to-device) and Feature reports (bidirectional metadata). All are inside the Application collection alongside the input reports.

### Output Reports (Complete List)

| Base ID | HID Usage | Report Name | Key Fields |
|---|---|---|---|
| 0x01 | 0x21 Set Effect Report | Effect definition | EffectBlockIndex (8-bit), EffectType (8-bit enum 1-12), Duration/TriggerRepeat/SamplePeriod/StartDelay (4x16-bit ms), Gain (8-bit 0-255), TriggerButton (8-bit), AxesEnable (2 bits: X,Y), DirectionEnable (1 bit), Direction (2x16-bit polar degrees), TypeSpecificBlockOffset (2x16-bit) |
| 0x02 | 0x5A Set Envelope | Attack/fade envelope | EffectBlockIndex, AttackLevel/FadeLevel (2x16-bit 0-10000), AttackTime/FadeTime (2x32-bit ms) |
| 0x03 | 0x5F Set Condition | Spring/damper/friction/inertia | EffectBlockIndex, ParameterBlockOffset (4-bit), TypeSpecificBlockOffset (2x2-bit ordinals), CenterPointOffset (signed 16-bit), PosCoeff/NegCoeff (signed 16-bit), PosSaturation/NegSaturation (unsigned 16-bit 0-10000), DeadBand (unsigned 16-bit 0-10000) |
| 0x04 | 0x6E Set Periodic | Waveform parameters | EffectBlockIndex, Magnitude (16-bit 0-10000), Offset (signed 16-bit), Phase (16-bit degrees x100), Period (32-bit ms) |
| 0x05 | 0x73 Set Constant Force | Constant force magnitude | EffectBlockIndex, Magnitude (signed 16-bit -10000 to +10000) |
| 0x06 | 0x74 Set Ramp Force | Ramp start/end | EffectBlockIndex, RampStart/RampEnd (2x signed 16-bit) |
| 0x07 | 0x68 Custom Force Data | Buffered samples | EffectBlockIndex, SampleCount (16-bit 0-10000), Samples (12x8-bit signed buffered output) |
| 0x08 | 0x66 Download Force Sample | X/Y force samples | X/Y (2x8-bit signed) |
| 0x0A | 0x77 Effect Operation | Start/stop effects | EffectBlockIndex, EffectOp (8-bit: 1=Start, 2=StartSolo, 3=Stop), LoopCount (8-bit) |
| 0x0B | 0x90 PID Block Free | Delete effect | EffectBlockIndex |
| 0x0C | 0x96 PID Device Control | Device-level control | 6 usages: EnableActuators/DisableActuators/StopAllEffects/DeviceReset/DevicePause/DeviceContinue (8-bit enum 1-6) |
| 0x0D | 0x7D Device Gain | Global gain | DeviceGain (8-bit 0-255) |
| 0x0E | 0x6B Set Custom Force | Custom force config | EffectBlockIndex, SampleCount (8-bit), SamplePeriod (16-bit ms) |

### Feature Reports

| Base ID | HID Usage | Report Name | Key Fields |
|---|---|---|---|
| 0x01 | 0xAB Create New Effect | Effect type + byte count | EffectType (8-bit enum 1-12, same subcollection as Set Effect), ByteCount (10-bit + 6-bit padding) |
| 0x02 | 0x89 Block Load | Load result | EffectBlockIndex, BlockLoadStatus (8-bit: 1=Success, 2=Full, 3=Error), RAMPoolAvailable (16-bit) |
| 0x03 | 0x7F PID Pool | Device capabilities | RAMPoolSize (16-bit), SimultaneousEffectsMax (8-bit), DeviceManagedPool (1-bit), SharedParameterBlocks (1-bit), 6-bit padding |
| 0x04 | 0x92 PID State | Effect state bits | EffectBlockIndex, 6 state bits (Playing/Idle/Paused/etc.), 2-bit padding |

**Note:** Feature reports reuse base IDs 0x01-0x04 from output reports. This is valid because HID distinguishes report types (Input/Output/Feature) separately -- the same report ID can exist in different report type namespaces.

### Effect Type Subcollection

Both the Set Effect Report (output) and Create New Effect Report (feature) contain an Effect Type subcollection listing all 12 supported effect types with their HID Usage IDs:

| Enum Value | HID Usage ID | Name |
|---|---|---|
| ET_CONST (1) | 0x26 | Constant Force |
| ET_RAMP (2) | 0x27 | Ramp |
| ET_SQR (3) | 0x30 | Square |
| ET_SINE (4) | 0x31 | Sine |
| ET_TRNGL (5) | 0x32 | Triangle |
| ET_STUP (6) | 0x33 | Sawtooth Up |
| ET_STDN (7) | 0x34 | Sawtooth Down |
| ET_SPRNG (8) | 0x40 | Spring |
| ET_DMPR (9) | 0x41 | Damper |
| ET_INRT (10) | 0x42 | Inertia |
| ET_FRCTN (11) | 0x43 | Friction |
| ET_CSTM (12) | 0x29 | Custom Force (Reserved) |

### Actuator Axes

The Set Effect Report declares X and Y axes as actuators (2 bits in AxesEnable), enabling bidirectional FFB. Direction uses polar coordinates: 2 ordinals x 16-bit each, with `UNIT(degrees x 10^-2)` and `PHYSICAL_MAXIMUM(36000)` / `LOGICAL_MAXIMUM(32767)`.

### Condition Effects (Spring, Damper, Friction, Inertia)

Effect types `ET_SPRNG` (8), `ET_DMPR` (9), `ET_INRT` (10), and `ET_FRCTN` (11) are **condition effects** -- position- or velocity-dependent forces. Unlike constant/periodic effects that apply a fixed waveform, condition effects compute force dynamically based on the current axis position (spring) or velocity (damper/friction/inertia).

Condition parameters arrive via **Set Condition Report** (`PT_CONDREP`, output report base ID 0x03). vJoy sends one condition report per axis, so a two-axis effect generates two `PT_CONDREP` packets (X then Y).

PadForge tracks these in the `FfbConditionAxis` struct:

| Field | Range | Description |
|-------|-------|-------------|
| `CenterPointOffset` | -10000 to +10000 | Neutral position where no force is applied |
| `PosCoeff` | -10000 to +10000 | Force coefficient for positive displacement from center |
| `NegCoeff` | -10000 to +10000 | Force coefficient for negative displacement from center |
| `PosSatur` | 0 to 10000 | Maximum positive force (saturation clamp) |
| `NegSatur` | 0 to 10000 | Maximum negative force (saturation clamp) |
| `DeadBand` | 0 to 10000 | Region around center where no force is applied |
| `IsY` | bool | Whether this is the Y-axis condition (vs X) |

The per-device `FfbEffectState` stores up to 2 condition axes (`ConditionAxes[0]` for X, `ConditionAxes[1]` for Y). During `ApplyMotorOutput`, condition data is forwarded to `VibrationStates[]` as `ConditionAxisData` structs so downstream haptic devices (e.g., SDL haptic with LeftRight or directional actuators) can apply position-dependent forces.

---

## FFB Communication Paths

### Path 1: HID (Games -> vjoy.sys)

```
Game -> DirectInput -> COL02 HID PID device -> vjoy.sys FfbWriteQ -> FfbReadQ
```

Requires COL02 to be enabled. This is the path games use when they send force feedback effects through DirectInput.

### Path 2: Raw PDO/IOCTL (vJoyInterface.dll -> vjoy.sys)

```
FfbRegisterGenCB -> opens GUID_DEVINTERFACE_VJOY -> GET_FFB_DATA IOCTL -> FfbReadQ
```

Works independently of COL02. This is the IOCTL path that vJoyInterface.dll uses internally.

### PadForge's Implementation

PadForge uses the **IOCTL path** via `VJoyNative.FfbRegisterGenCB()`. The global callback function `FfbCallback` receives all FFB packets for all vJoy devices and routes them by device ID via `_ffbDeviceMap` to the correct `VibrationStates[]` entry.

### COL02 Enabled

The hardware ID was changed from `PID_0FFB` ("no FFB") to `PID_BEAD` (enables COL02, the FFB PID collection). This is safe because the phantom controller doubling was caused by multiple device nodes (fixed by the single-node model), not by COL02.

With COL02 enabled, DirectInput games can discover the device as FFB-capable. The OEMForceFeedback registry keys provide the metadata DirectInput needs for FFB enumeration.

### vJoy FFB Quirks

Discovered from forum research and testing:

- **EffectBlockIndex** is often hardcoded to 1 by games. Track the most recent `PT_EFFREP` to know which effect `PT_EFOPREP` refers to.
- **FFB communication is one-way** -- there are no status reports sent back to games. The PID State Report feature report exists in the descriptor but vjoy.sys does not actively populate it.
- The callback runs on a **thread pool thread** and must return quickly.

---

## FFB Callback Routing

### Registration

`RegisterFeedbackCallback(int padIndex, Vibration[] vibrationStates)` is called when a vJoy controller is assigned to a virtual controller slot. It:

1. Stores the mapping `_ffbDeviceMap[deviceId] = (padIndex, vibrationStates)` under `_ffbLock`.
2. On the first call across all vJoy devices, registers the global callback via `VJoyNative.FfbRegisterGenCB(_ffbCallbackDelegate, IntPtr.Zero)`.
3. **The delegate reference `_ffbCallbackDelegate` is stored as a static field** to prevent garbage collection. If the delegate were a local/temporary, the GC could collect it while the native code still holds a pointer to the trampoline, causing an access violation crash.

### FfbCallback Dispatch

The static `FfbCallback(IntPtr data, IntPtr userData)` method is the single entry point for all FFB packets from all vJoy devices:

```
FfbCallback
  |-- Ffb_h_DeviceID(data) -> deviceId
  |-- Ffb_h_Type(data) -> packetType
  |-- Get/create FfbDeviceState for deviceId
  |-- Switch on packetType:
  |     PT_EFFREP   -> parse FFB_EFF_REPORT, store type/gain/direction/duration
  |     PT_CONSTREP -> parse FFB_EFF_CONSTANT, store signed magnitude
  |     PT_PRIDREP  -> parse FFB_EFF_PERIOD, store magnitude/period
  |     PT_RAMPREP  -> parse FFB_EFF_RAMP, store max(abs(start), abs(end))
  |     PT_CONDREP  -> parse FFB_EFF_COND, store per-axis condition data
  |     PT_EFOPREP  -> parse FFB_EFF_OP, set Running true/false
  |     PT_GAINREP  -> parse device gain (0-255)
  |     PT_CTRLREP  -> parse FFB_CTRL (StopAll/Reset/DisableActuators)
  |     PT_BLKFRREP -> delete effect from state
  |-- ApplyMotorOutput(deviceId, devState)
```

### FfbDeviceState / FfbEffectState

Per-device state is tracked in `_ffbDeviceStates` (dictionary keyed by device ID):

```csharp
class FfbDeviceState
{
    byte DeviceGain = 255;                              // 0-255 global
    Dictionary<byte, FfbEffectState> Effects;            // keyed by EffectBlockIndex
}

class FfbEffectState
{
    FFBEType Type;
    int Magnitude;              // signed for constant (-10000..+10000), abs for periodic (0..10000)
    byte Gain = 255;            // per-effect gain from Set Effect Report
    ushort Duration;            // ms, 0xFFFF = infinite
    bool Running;               // set by Effect Operation (Start/Stop)
    ushort Direction;           // polar direction 0-32767 (maps to 0-360 degrees)
    uint Period;                // ms, for periodic effects
    FfbConditionAxis[2] ConditionAxes;  // X and Y axis condition parameters
    int ConditionAxisCount;
}
```

### ApplyMotorOutput

Computes aggregate motor output from all running effects:

1. **Iterate all effects** in `devState.Effects`. Skip non-running and zero-magnitude.
2. **Per-effect magnitude** = `abs(Magnitude) * (Gain / 255.0)`.
3. **Polar direction to left/right motor split:**
   - Convert HID polar direction (0-32767) to degrees (0-360).
   - For constant force with negative magnitude, add 180 degrees (flip direction).
   - `sin(angle)` determines motor bias: sin(0)=0 (equal), sin(90)=1 (right), sin(270)=-1 (left).
   - `leftScale = clamp(0.5 - sin * 0.5, 0, 1)`, `rightScale = clamp(0.5 + sin * 0.5, 0, 1)`.
   - Accumulate: `leftSum += mag * leftScale`, `rightSum += mag * rightScale`.
4. **Apply device gain:** multiply by `DeviceGain / 255.0`.
5. **Scale to motor range:** `0..10000 -> 0..65535` (ushort).
6. **Write to `VibrationStates[padIndex]`:** both scalar (LeftMotorSpeed/RightMotorSpeed) and directional data (EffectType, SignedMagnitude, Direction, Period) for haptic devices.
7. **Condition data forwarded** as `ConditionAxisData` structs for spring/damper/friction/inertia on FFB-capable devices.

### UpdateFfbPadIndex

When slots are swapped by `EnsureTypeGroupOrder`, `UpdateFfbPadIndex(slotA, slotB)` atomically swaps all `_ffbDeviceMap` entries that reference those pad indices.

---

## Device Node Lifecycle

### EnsureDevicesAvailable

```csharp
public static bool EnsureDevicesAvailable(int requiredCount, VJoyDeviceConfig[] perDeviceConfigs)
```

The main entry point, called by Step 5 on every polling cycle. Orchestrates the entire device node lifecycle.

#### First-Call Initialization

On the first call per session (`!_driverStoreChecked`):
1. `EnsureDriverInStore()` -- checks `pnputil /enum-drivers` for vjoy; if missing, runs `pnputil /add-driver vjoy.inf /install`. Without the INF in the driver store, PnP won't apply `UpperFilters=mshidkmdf` when binding new nodes.
2. `EnsureFfbRegistryKeys()` -- writes OEMForceFeedback keys to HKCU.

#### Fast Path

If `_currentDescriptorCount == requiredCount && !configsChanged && (requiredCount == 0 || _dllLoaded)`, returns immediately. This avoids expensive `pnputil /enum-devices` and registry operations at 1000Hz.

#### Scale-Down to Zero (requiredCount == 0)

Calls `DisableDeviceNode()` -- fully removes the device node. Sets `_dllLoaded = false`.

#### Scale-Up from Zero (existingNodes == 0)

1. `CreateVJoyDevices(1)` -- creates exactly 1 device node via PowerShell/SetupAPI.
2. Polls every 250ms for up to 5 seconds: `EnsureDllLoaded()` + `AllDevicesReady(requiredCount)`.
3. `AllDevicesReady` checks `GetVJDStatus(id) == VJD_STAT_FREE` for all device IDs 1..count.

#### Excess Node Cleanup (existingNodes > 1)

Removes all but the first node via `RemoveDeviceNode()`. Forces descriptor change flag to ensure a restart.

#### Descriptor Change (existingNodes >= 1, descriptorsChanged)

Calls `RestartDeviceNode(countChanged: true)` -- full remove + recreate. Polls for readiness.

#### Config Change Detection

`_lastDeviceConfigs` caches the previous per-device config array. On each call, compares axes/buttons/povs per device. If any differ, `configsChanged = true` triggers the WriteDeviceDescriptors + restart path.

### Device Creation via SetupAPI

`CreateVJoyDevices(int count)` generates an elevated PowerShell script that:

#### Step 1: Ensure Service Registry Key

Creates `HKLM\SYSTEM\CurrentControlSet\Services\vjoy` if missing:
- Type = 1 (DWORD)
- Start = 3 (DWORD, demand-start)
- ErrorControl = 0 (DWORD)
- ImagePath = `System32\DRIVERS\vjoy.sys` (ExpandString)

Copies `vjoy.sys` from `C:\Program Files\vJoy\` to `%SystemRoot%\System32\drivers\` if not present.

#### Step 2: SetupAPI Device Node Creation

```
SetupDiCreateDeviceInfoList(HIDClass GUID, NULL)
SetupDiCreateDeviceInfoW(deviceInfoSet, "HIDClass", HIDClass GUID, "vJoy Device", NULL, DICD_GENERATE_ID, &devInfoData)
SetupDiSetDeviceRegistryPropertyW(deviceInfoSet, &devInfoData, SPDRP_HARDWAREID, hwidBytes, hwidBytesLen)
SetupDiCallClassInstaller(DIF_REGISTERDEVICE, deviceInfoSet, &devInfoData)
```

**CRITICAL:** The `DeviceName` parameter to `SetupDiCreateDeviceInfoW` must be `"HIDClass"` (the class name). Using the hardware ID string causes `ERROR_INVALID_DEVINST_NAME` (0xE0000205). Backslashes in DeviceName are forbidden.

The hardware ID is `root\VID_1234&PID_BEAD&REV_0222` (double-null-terminated Unicode).

#### Step 3: Driver Binding

```
UpdateDriverForPlugAndPlayDevicesW(NULL, hwid, infPath, 0, &rebootRequired)
```

Flag 0 means no `INSTALLFLAG_FORCE`. Already-bound devices are left alone; only unmatched nodes get the driver installed. Using `INSTALLFLAG_FORCE` (1) would re-bind ALL matching devices, creating duplicate HID children and invalidating existing controller handles.

#### Result

Creates `ROOT\HIDCLASS\NNNN` device node. PnP matches the INF from the driver store and loads vjoy.sys.

### Device Removal

#### RemoveDeviceNode

```
pnputil /remove-device "ROOT\HIDCLASS\NNNN" /subtree
```

Exit code 3010 (reboot required) is treated as success.

After successful removal, runs `pnputil /scan-devices` asynchronously (via `Task.Run`) to clean up ghost child PDOs that linger in joy.cpl on Win11 26200+.

#### RemoveAllDeviceNodes

Uses `_cachedInstanceIds` (from last successful enumeration) when available to skip the expensive `pnputil /enum-devices` call -- saves ~5 seconds during app shutdown. Tries `SetupApiRestart.RemoveDevice()` first (direct API, no process spawn), falls back to `pnputil /remove-device`.

**Always** calls `RelinquishAllDevices()` + `RefreshVJoyDllHandles()` before removal to release handles and prevent blocking.

#### CRITICAL: Removal Order

**ALWAYS remove device nodes BEFORE stopping/deleting the service.** Reversing this order causes the service to get stuck in `STOP_PENDING` (irrecoverable without reboot, and Windows Fast Startup preserves the broken kernel state across shutdowns).

---

## Generation-Based Re-Acquire

When a device node is restarted (removed + recreated), all `AcquireVJD` handles become stale. The generation mechanism ensures transparent, non-blocking recovery without requiring the polling loop to pause.

### Static State

```csharp
private static int _generation;            // Incremented on every restart/disable
private static int _currentDescriptorCount; // Number of DeviceNN keys currently written
```

### Per-Instance State

```csharp
private int _connectedGeneration;   // Captured at Connect() time
private int _reacquireFailCount;    // Retry counter (max 50 before disconnect)
```

### The Problem It Solves

When `RestartDeviceNode` removes and recreates the device node, all existing `AcquireVJD` handles held by `VJoyVirtualController` instances become invalid. Without generation tracking, `UpdateVJD` would silently fail, and there would be no mechanism to know that re-acquisition is needed.

### How It Works

1. **`_generation`** (static int) is incremented on every `RestartDeviceNode`, `DisableDeviceNode`, and `ResetState` call.
2. Each `VJoyVirtualController` instance captures `_connectedGeneration = _generation` at `Connect()` time.
3. **`ReAcquireIfNeeded()`** is called by Step 5 **after** `EnsureDevicesAvailable` returns but **before** `FindFreeDeviceId()` runs for new controllers:
   - If `_connectedGeneration == _generation`, returns immediately (no-op).
   - If `_deviceId > CurrentDescriptorCount`, the device no longer exists -- calls `Disconnect()` for ID reassignment.
   - Otherwise: `RelinquishVJD` -> `AcquireVJD` -> `ResetVJD`. On success, updates `_connectedGeneration` and resets the retry counter.
   - On failure: increments `_reacquireFailCount`. After `MaxReacquireRetries` (50) failures (~50ms at 1kHz), gives up and calls `Disconnect()` so Step 5 can recreate a fresh controller.
4. **`SubmitGamepadState()`** also checks `_connectedGeneration != _generation` as a **fallback** -- if stale, calls `ReAcquireIfNeeded()` before submitting. This catches cases where Step 5's explicit call was skipped.

### Why ReAcquire Before FindFreeDeviceId

Ordering matters. If `FindFreeDeviceId()` runs first, it scans device IDs 1-16 via `GetVJDStatus`. Stale controllers that haven't re-acquired yet would appear as `VJD_STAT_FREE` (since they're not actually holding the device), causing `FindFreeDeviceId` to return an ID that an existing controller intends to reclaim. The existing controller's subsequent `ReAcquireIfNeeded` would then fail because the new controller already acquired that ID.

By running `ReAcquireIfNeeded()` first for all existing controllers, they re-claim their IDs, and `FindFreeDeviceId` only returns IDs that are genuinely unoccupied.

---

## CountExistingDevices

```csharp
public static int CountExistingDevices()
```

Returns the count of vJoy device nodes by calling `EnumerateVJoyInstanceIds().Count`.

### Why pnputil, Not GetVJDStatus

`GetVJDStatus` queries vJoyInterface.dll's internal state, which caches device information and can return stale data after device node changes (creation, removal, restart). For example, after `SetupDiRemoveDevice`, `GetVJDStatus` may still report `VJD_STAT_FREE` for a device that no longer exists.

`pnputil /enum-devices /class HIDClass` queries the live PnP device tree directly from the kernel. It accurately reflects the current state of device nodes, including recently created or removed ones.

### EnumerateVJoyInstanceIds

Parses `pnputil` output line by line:
1. Looks for `"Instance ID:"` lines to capture the instance ID (e.g., `ROOT\HIDCLASS\0001`).
2. Looks for `"vJoy"` in subsequent description lines.
3. Only collects entries where the instance ID starts with `ROOT\HIDCLASS\`.
4. Caches successful results in `_cachedInstanceIds` for fast shutdown removal.

---

## RestartDeviceNode

```csharp
private static void RestartDeviceNode(bool countChanged = true)
```

Two strategies depending on whether the number of HID collections changed:

### Content-Only Change (`countChanged=false`)

**Fast path:** Uses `DICS_PROPCHANGE` via `SetupApiRestart.RestartDevice()`. This tells PnP that a device property changed and restarts the driver stack in-place (same as `devcon.exe restart`). The driver re-reads HID descriptor _contents_ from the registry.

This path does NOT recreate child PDOs, so it cannot change the _number_ of virtual joysticks. It can only update descriptor contents (e.g., changing an axis from active to padding) for existing devices.

### Count Change (`countChanged=true`)

**Full restart:** Must remove and recreate the device node because the HID class driver only parses HID descriptors and creates child PDOs during `EvtDeviceAdd` (device node creation). A `DICS_PROPCHANGE` restart will re-read the descriptor byte content but will NOT add or remove child PDOs.

The sequence with full fallback chain:

```
1. RelinquishAllDevices()          -- release all AcquireVJD handles
2. RefreshVJoyDllHandles()         -- close DLL's internal h0 handle
3. SetupApiRestart.DisableDevice() -- DICS_DISABLE via SetupAPI
   |-- Fallback: CM_Disable_DevNode via CfgMgr32
4. SetupApiRestart.RemoveDevice()  -- SetupDiRemoveDevice
   |-- Fallback: pnputil /remove-device /subtree
   |-- Fallback: SetupDiRemoveDevice without prior disable
5. If all remove attempts fail:
   |-- Try DICS_PROPCHANGE as last resort (won't change PDO count)
   |-- If that fails and we disabled, re-enable
6. pnputil /scan-devices           -- clean up ghost child PDOs
7. CreateVJoyDevices(1)            -- create fresh node
8. Poll 250ms x 20 for EnsureDllLoaded() success
9. _generation++
```

Both paths increment `_generation` and set `_dllLoaded = false`.

---

## DisableDeviceNode

```csharp
internal static void DisableDeviceNode()
```

Called when `requiredCount == 0` (all vJoy slots inactive). Despite its legacy name, this method performs a **complete removal** -- not just disabling.

### Why Full Removal, Not Just Disable

A mere `DICS_DISABLE` leaves child PDOs (VJOYRAWPDO) enumerable via WMI/CIM, meaning joy.cpl and other tools still see phantom joysticks. Full removal via `SetupDiRemoveDevice` tears down the entire device node subtree, removing all HID children from the PnP tree.

### Removal Sequence

```
1. EnumerateVJoyInstanceIds()      -- find the device node
2. RelinquishAllDevices()          -- release all device handles (1-16)
3. RefreshVJoyDllHandles()         -- close DLL's h0 to prevent 5s blocking
4. DICS_DISABLE via SetupAPI       -- unload the driver
   |-- Fallback: CM_Disable_DevNode via CfgMgr32
5. SetupDiRemoveDevice()           -- remove the node entirely
   |-- Fallback: pnputil /remove-device /subtree
   |-- Fallback: SetupDiRemoveDevice without prior disable
6. _generation++, _dllLoaded = false
7. pnputil /scan-devices           -- synchronous! (see note)
```

**Synchronous scan-devices:** The `pnputil /scan-devices` call after `DisableDeviceNode` is synchronous (not `Task.Run`). An async scan races with ViGEm virtual controller creation on the next polling cycle -- `IoInvalidateDeviceRelations` hits the ViGEm bus mid-creation and duplicates existing Xbox 360 devices.

---

## Driver Installation (DriverInstaller)

**Source:** `PadForge.App/Common/DriverInstaller.cs`

### InstallVJoy()

1. Extract embedded `vJoyDriver.zip` to `C:\Program Files\vJoy\` (5 files: vjoy.sys, hidkmdf.sys, vjoy.inf, vjoy.cat, vJoyInterface.dll).
2. Run `pnputil /add-driver vjoy.inf /install` to add the driver to the Windows driver store.
3. Device nodes are created on-demand by `VJoyVirtualController.CreateVJoyDevices()`.

No Inno Setup installer. Single elevated batch script, one UAC prompt.

### UninstallVJoy()

1. **Remove device nodes FIRST** via `pnputil /remove-device ROOT\HIDCLASS\NNNN`.
2. Stop and delete the vjoy service.
3. Delete stale `oem*.inf` entries.

### IsServiceStuck

`IsServiceStuck()` queries `sc.exe query vjoy` for `STOP_PENDING` state. This zombie state occurs when a previous uninstall removed the service before removing device nodes, and Windows Fast Startup preserved the broken kernel state across shutdowns. Only a full restart (not shutdown -- Fast Startup!) clears it.

---

## VID/PID Filtering

vJoy devices use VID=0x1234, PID=0xBEAD. These are filtered in SDL Step 1 (`_filteredVigemInstanceIds` / vJoy VID/PID check) to prevent SDL from opening PadForge's own output devices as input devices, which would create a feedback loop.

---

## Diagnostic Tools

### DiagLog

Built-in diagnostic logging to `vjoy_diag.log` in the app directory. Disabled by default; enable via `VJoyVirtualController.DiagLogEnabled = true`. Logs are timestamped to millisecond resolution. Logs cover:
- Device lifecycle (Connect/Disconnect, AcquireVJD/RelinquishVJD results)
- Descriptor writes (which DeviceNN keys changed)
- Node operations (restart strategy, disable/remove results)
- FFB callback events (effect type, magnitude, direction, motor output)
- SubmitGamepadState calls (first call + every 5000th call)

### tools/vJoy/Test/

Configurable standalone test tool. Command-line args:

```
axes=N buttons=N povs=N
```

Writes test patterns to vJoy devices and verifies output using WinMM readback (`joyGetPosEx`).

### tools/vJoy/FfbTest/

SharpDX.DirectInput-based FFB test tool. Creates ConstantForce and Sine effects with an interactive menu.

Uses a message-only window (`HWND_MESSAGE`) for DirectInput Exclusive cooperative level (DirectInput requires a window handle even for non-GUI applications).

---

## Runtime Fixes (v2.0.0-RC2)

### Stale Config Leak (totalVJoyNeeded Race)

When a vJoy slot's type was swapped from vJoy to Xbox during `EnsureTypeGroupOrder` bubble sort (UI thread), the polling thread could catch a transient state where the slot type appeared non-vJoy. This caused `totalVJoyNeeded` undercount, leading to registry descriptor deletion for still-active devices. **Fix:** Count uses `SlotControllerTypes[i] == VJoy && SlotCreated[i]` (intended count), not virtual controller lifecycle state.

### DLL Namespace Cache

vJoyInterface.dll maintains an internal device handle cache (`StatNS_global`). When a device node is removed and recreated, this cache becomes stale -- `GetVJDStatus` returns `VJD_STAT_MISS` and `AcquireVJD` fails silently. **Fix:** Modified vJoyInterface.dll (Brunner fork) to clear the namespace cache on PnP QUERYREMOVE notifications. PadForge triggers this via `RefreshVJoyDllHandles()` (FindWindowW + SendMessageW with WM_DEVICECHANGE/DBT_DEVICEQUERYREMOVE).

### Config Swap During Reorder

When `EnsureTypeGroupOrder` reorders vJoy slots via bubble sort, vJoy configs (axis/button/POV counts) must be swapped alongside the slot types. Previously, the config could be mismatched after a reorder (e.g., a 6-axis config assigned to what should be a 2-axis device). **Fix:** Config is swapped atomically with the type change in `VJoyConfigs[]`.

### "No Free Devices" Error

When all 16 device IDs (1-16) are in use by existing `VJoyVirtualController` instances, `FindFreeDeviceId()` returns 0 and new controllers cannot be created. This occurs when the maximum vJoy slot count is reached. The error is logged but does not crash the application -- the slot remains in a "not connected" state until another vJoy slot is deleted.
