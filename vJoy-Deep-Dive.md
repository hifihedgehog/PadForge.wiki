# vJoy Deep Dive

Low-level technical reference for PadForge's vJoy virtual controller integration. Covers driver internals, HID descriptor format, registry structure, FFB architecture, and device lifecycle management.

**Primary source file:** `PadForge.App/Common/Input/VJoyVirtualController.cs`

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

## HID Report Descriptor Format

Built by `BuildHidDescriptor(byte reportId, int nAxes, int nButtons, int nPovs)`.

### Fixed Report Layout

The report always has a **fixed 97-byte** layout regardless of how many axes/buttons/POVs are active:

```
[1 byte]  Report ID
[64 bytes] 16 axes x 4 bytes each (32-bit)
[16 bytes] 4 POV hats x 4 bytes each (32-bit continuous)
[16 bytes] 128 button bits
= 97 bytes total
```

Disabled axes/POVs/buttons are emitted as constant padding so byte offsets always match. This is critical for vJoyInterface.dll compatibility — it expects fields at fixed offsets.

### Axis Usages

16 HID axis usages from the Generic Desktop page (0x01):

| Index | Usage ID | Name |
|---|---|---|
| 0 | 0x30 | X |
| 1 | 0x31 | Y |
| 2 | 0x32 | Z |
| 3 | 0x33 | RX (Rotation X) |
| 4 | 0x34 | RY (Rotation Y) |
| 5 | 0x35 | RZ (Rotation Z) |
| 6 | 0x36 | Slider |
| 7 | 0x37 | Dial |
| 8 | 0x38 | Wheel |
| 9 | 0xC4 | Accelerator |
| 10 | 0xC5 | Brake |
| 11 | 0xC6 | Clutch |
| 12 | 0xC8 | Steering |
| 13 | 0xB0 | Aileron |
| 14 | 0xBA | Rudder |
| 15 | 0xBB | Throttle |

Each axis is 32-bit:
- **Active axis:** `USAGE(id) + INPUT(Data, Var, Abs)` — 0x81, 0x02
- **Inactive axis:** `INPUT(Cnst, Ary, Abs)` — 0x81, 0x01 (constant padding)

Logical range: 0 to 32767 (0x7FFF).

The input parameter `nAxes` is clamped to 0-8 (the first 8 usages from the table above; indices 8-15 are always constant padding in current builds).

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

  [FFB/PID descriptor - see below]

C0                 END_COLLECTION (Application)
```

### Continuous POV Hats

PadForge uses **continuous POV** (not discrete) to support 8-way D-Pad diagonals:

| Direction | Centidegrees Value |
|---|---|
| North (Up) | 0 |
| Northeast | 4500 |
| East (Right) | 9000 |
| Southeast | 13500 |
| South (Down) | 18000 |
| Southwest | 22500 |
| West (Left) | 27000 |
| Northwest | 31500 |
| Centered | 0xFFFFFFFF |

Range: 0-35900 (hundredths of degrees). Discrete POV only supports 4 directions (up/down/left/right nibble values), which makes diagonals impossible.

---

## Registry Structure

### Device Descriptors

**Path:** `HKLM\SYSTEM\CurrentControlSet\services\vjoy\Parameters\DeviceNN` (NN = 01, 02, ..., 16)

Each DeviceNN subkey contains:
- `HidReportDescriptor` (REG_BINARY) — the complete HID report descriptor byte array
- `HidReportDescriptorSize` (REG_DWORD) — length of the descriptor in bytes

**Spelling note:** The registry value names are `HidReportDescriptor` and `HidReportDescriptorSize`. The compiled vjoy.sys uses these exact names (the vJoy source code header has misspellings, but the binary reads the correct names).

### OEMForceFeedback Keys

**Path:** `HKCU\System\CurrentControlSet\Control\MediaProperties\PrivateProperties\Joystick\OEM\VID_1234&PID_BEAD\OEMForceFeedback`

Required for DirectInput to enumerate the device as FFB-capable. Written by `EnsureFfbRegistryKeys()` (runs under HKCU, no elevation needed).

| Value | Type | Description |
|---|---|---|
| `CLSID` | REG_SZ | `{EEC6993A-B3FD-11D2-A916-00C04FB98638}` (HID PID FFB class driver) |
| `CreatedBy` | REG_BINARY | `00 08 00 00` |
| `Attributes` | REG_BINARY | 12 bytes: flags=0, maxForce=1000000, minForce=1000000 |

Under `OEMForceFeedback\Effects\`, 11 effect GUIDs with name and attributes:

| GUID | Name |
|---|---|
| `{13541C20-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_ConstantForce |
| `{13541C21-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_RampForce |
| `{13541C22-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Square |
| `{13541C23-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Sine |
| `{13541C24-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Triangle |
| `{13541C25-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_SawtoothUp |
| `{13541C26-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_SawtoothDown |
| `{13541C27-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Spring |
| `{13541C28-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Damper |
| `{13541C29-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Inertia |
| `{13541C2A-8E33-11D0-9AD0-00A0C9A06E35}` | GUID_Friction |

---

## FFB HID PID Descriptor

Appended by `AppendFfbDescriptor(List<byte> d, byte reportId)` inside the Application collection. Transcribed from vJoy-Brunner's `hidReportDescFfb.h`.

### Report ID Offset (CRITICAL)

FFB report IDs use the formula: `baseId + 0x10 * reportId` (where `reportId` is 1-based).

- Device 1 -> FFB IDs start at 0x11 (0x01 + 0x10 * 1)
- Device 2 -> FFB IDs start at 0x21 (0x01 + 0x10 * 2)

**CRITICAL:** Must use `baseId + 0x10 * reportId`, NOT `0x10 * (reportId - 1)`. Using offset 0 causes collision with the joystick input report ID (0x01 for device 1), breaking vjoy.sys device creation entirely.

### Output Reports

| Base ID | FFB Report Type | Description |
|---|---|---|
| 0x01 | Set Effect Report | Effect type, gain, direction, duration, trigger, axes enable |
| 0x02 | Set Envelope Report | Attack/fade level and time |
| 0x03 | Set Condition Report | Spring/damper/friction/inertia parameters |
| 0x04 | Set Periodic Report | Magnitude, offset, phase, period |
| 0x05 | Set Constant Force Report | Signed magnitude (-10000..+10000) |
| 0x06 | Set Ramp Force Report | Ramp start/end values |
| 0x07 | Custom Force Data Report | Buffered custom samples |
| 0x08 | Download Force Sample | X/Y force samples |
| 0x0A | Effect Operation Report | Start/StartSolo/Stop + loop count |
| 0x0B | PID Block Free Report | Delete effect |
| 0x0C | PID Device Control | Enable/Disable/StopAll/Reset/Pause/Continue |
| 0x0D | Device Gain Report | 0-255 global gain |
| 0x0E | Set Custom Force Report | Custom force configuration |

### Feature Reports

| Base ID | FFB Feature Report | Description |
|---|---|---|
| 0x01 | Create New Effect Report | Effect type selection + 10-bit byte count |
| 0x02 | Block Load Report | Effect block index, load status, RAM available |
| 0x03 | PID Pool Report | RAM pool size, simultaneous effects max, flags |
| 0x04 | PID State Report | Effect playing/idle/paused bits |

**Note:** Feature reports reuse base IDs 0x01-0x04 from output reports. This is valid because HID distinguishes report types (Input/Output/Feature) separately — the same report ID can exist in different report type namespaces.

### Effect Types Supported

```csharp
internal enum FFBEType : uint
{
    ET_NONE  = 0,
    ET_CONST = 1,   // Constant Force
    ET_RAMP  = 2,   // Ramp
    ET_SQR   = 3,   // Square
    ET_SINE  = 4,   // Sine
    ET_TRNGL = 5,   // Triangle
    ET_STUP  = 6,   // Sawtooth Up
    ET_STDN  = 7,   // Sawtooth Down
    ET_SPRNG = 8,   // Spring
    ET_DMPR  = 9,   // Damper
    ET_INRT  = 10,  // Inertia
    ET_FRCTN = 11,  // Friction
    ET_CSTM  = 12,  // Custom Force Data
}
```

### Condition Effects (Spring, Damper, Friction, Inertia)

Effect types `ET_SPRNG` (8), `ET_DMPR` (9), `ET_INRT` (10), and `ET_FRCTN` (11) are **condition effects** — position- or velocity-dependent forces. Unlike constant/periodic effects that apply a fixed waveform, condition effects compute force dynamically based on the current axis position (spring) or velocity (damper/friction/inertia).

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

The HID PID descriptor includes condition effect type definitions (Usage IDs: 0x40=Spring, 0x41=Damper, 0x42=Inertia, 0x43=Friction) in the Effect Type collection, and the Set Condition Report descriptor defines the parameter fields matching the struct above.

### Actuator Axes

The Set Effect Report declares X and Y axes as actuators, enabling bidirectional FFB. However, PadForge's `ApplyMotorOutput` sends equal magnitude to both left and right motors (Xbox/DualShock controllers lack directional actuators).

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
- **FFB communication is one-way** — there are no status reports sent back to games. The PID State Report feature report exists in the descriptor but vjoy.sys does not actively populate it.
- The callback runs on a **thread pool thread** and must return quickly.

---

## Device Creation via SetupAPI

`CreateVJoyDevices(int count)` generates an elevated PowerShell script that:

### Step 1: Ensure Service Registry Key

Creates `HKLM\SYSTEM\CurrentControlSet\Services\vjoy` if missing:
- Type = 1 (DWORD)
- Start = 3 (DWORD, demand-start)
- ErrorControl = 0 (DWORD)
- ImagePath = `System32\DRIVERS\vjoy.sys` (ExpandString)

Copies `vjoy.sys` from `C:\Program Files\vJoy\` to `%SystemRoot%\System32\drivers\` if not present.

### Step 2: SetupAPI Device Node Creation

```
SetupDiCreateDeviceInfoList(HIDClass GUID, NULL)
SetupDiCreateDeviceInfoW(deviceInfoSet, "HIDClass", HIDClass GUID, "vJoy Device", NULL, DICD_GENERATE_ID, &devInfoData)
SetupDiSetDeviceRegistryPropertyW(deviceInfoSet, &devInfoData, SPDRP_HARDWAREID, hwidBytes, hwidBytesLen)
SetupDiCallClassInstaller(DIF_REGISTERDEVICE, deviceInfoSet, &devInfoData)
```

**CRITICAL:** The `DeviceName` parameter to `SetupDiCreateDeviceInfoW` must be `"HIDClass"` (the class name). Using the hardware ID string causes `ERROR_INVALID_DEVINST_NAME` (0xE0000205). Backslashes in DeviceName are forbidden.

The hardware ID is `root\VID_1234&PID_BEAD&REV_0222` (double-null-terminated Unicode).

### Step 3: Driver Binding

```
UpdateDriverForPlugAndPlayDevicesW(NULL, hwid, infPath, 0, &rebootRequired)
```

Flag 0 means no `INSTALLFLAG_FORCE`. Already-bound devices are left alone; only unmatched nodes get the driver installed. Using `INSTALLFLAG_FORCE` (1) would re-bind ALL matching devices, creating duplicate HID children and invalidating existing controller handles.

### Result

Creates `ROOT\HIDCLASS\NNNN` device node. PnP matches the INF from the driver store and loads vjoy.sys.

---

## Device Removal

### RemoveDeviceNode

```
pnputil /remove-device "ROOT\HIDCLASS\NNNN" /subtree
```

### RemoveAllDeviceNodes

Calls `EnumerateVJoyInstanceIds()` then `RemoveDeviceNode()` for each.

### CRITICAL: Removal Order

**ALWAYS remove device nodes BEFORE stopping/deleting the service.** Reversing this order causes the service to get stuck in `STOP_PENDING` (irrecoverable without reboot, and Windows Fast Startup preserves the broken kernel state across shutdowns).

---

## CountExistingDevices

```csharp
public static int CountExistingDevices()
```

Uses `pnputil /enum-devices /class HIDClass` and parses the output for `ROOT\HIDCLASS\*` devices whose description contains "vJoy".

**NOT GetVJDStatus:** The vJoyInterface.dll function `GetVJDStatus` returns stale data after device node changes. `pnputil` queries the live PnP state.

---

## EnumerateVJoyInstanceIds

```csharp
internal static List<string> EnumerateVJoyInstanceIds()
```

Parses `pnputil /enum-devices /class HIDClass` output. Each block contains "Instance ID:" and "Device Description:" lines. Collects instance IDs where the description contains "vJoy" and the instance ID starts with `ROOT\HIDCLASS\`.

---

## RestartDeviceNode / DisableDeviceNode

### RestartDeviceNode

```csharp
private static void RestartDeviceNode(bool countChanged = true)
```

Uses one of two strategies depending on whether the HID descriptor count changed:

**Content-only change (`countChanged=false`):** Uses `DICS_PROPCHANGE` via SetupAPI to restart the driver stack in-place. This re-reads HID descriptor contents from the registry without recreating child PDOs. Fast path — avoids full node removal/recreation.

**Count change (`countChanged=true`):** Must fully remove the device node via `SetupDiRemoveDevice` and then recreate it with `CreateVJoyDevices(1)`. This is necessary because HID descriptors (which define button/axis/POV counts) are only parsed by the HID class driver during `EvtDeviceAdd` (device node creation). `DICS_PROPCHANGE` restarts the driver stack in-place but does NOT re-parse HID descriptors, so changes to the number of devices or their button/axis/POV counts would have no effect without a full remove+recreate.

Both paths increment `_generation` so all connected controllers re-acquire their device handles.

### DisableDeviceNode

```csharp
internal static void DisableDeviceNode()
```

Fully removes the device node when all vJoy slots become inactive (`requiredCount == 0`). Despite its legacy name, this method performs a complete removal via `SetupDiRemoveDevice` (not just disabling). The node and all its HID children (VJOYRAWPDO) are completely removed from the PnP tree, disappearing from both joy.cpl and WMI/CIM queries. A `pnputil /scan-devices` call follows to clean up ghost child PDOs. Increments `_generation`.

---

## Generation-Based Re-Acquire

When a device node is restarted, all `AcquireVJD` handles become stale. The generation mechanism ensures transparent recovery:

1. `_generation` (static int) is incremented on every restart/disable.
2. Each `VJoyVirtualController` instance captures `_connectedGeneration` at `Connect()` time.
3. `ReAcquireIfNeeded()` is called by Step 5 after `EnsureDevicesAvailable`:
   - If `_connectedGeneration != _generation`, relinquishes and re-acquires the device.
   - Must run BEFORE `FindFreeDeviceId()` so existing controllers re-claim their IDs first.
4. `SubmitGamepadState()` also checks generation as a fallback — if stale, re-acquires transparently before submitting.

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

---

## Diagnostic Tools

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

## VID/PID Filtering

vJoy devices use VID=0x1234, PID=0xBEAD. These are filtered in SDL Step 1 (`_filteredVigemInstanceIds` / vJoy VID/PID check) to prevent SDL from opening PadForge's own output devices as input devices, which would create a feedback loop.

---

## Runtime Fixes (v2.0.0-RC2)

### Stale Config Leak

When a vJoy slot's type was swapped from vJoy to Xbox during `EnsureTypeGroupOrder` bubble sort (UI thread), the polling thread could catch a transient state where the slot type appeared non-vJoy. This caused `totalVJoyNeeded` undercount, leading to registry descriptor deletion for still-active devices. **Fix:** Count uses `SlotControllerTypes[i] == VJoy && SlotCreated[i]` (intended count), not lifecycle state.

### DLL Namespace Cache

vJoyInterface.dll maintains an internal device handle cache (`StatNS_global`). When a device node is removed and recreated, this cache becomes stale. **Fix:** Modified vJoyInterface.dll to clear the namespace cache on PnP QUERYREMOVE notifications, ensuring fresh handle acquisition after device node recreation.

### Config Swap During Reorder

When `EnsureTypeGroupOrder` reorders vJoy slots via bubble sort, vJoy configs (axis/button/POV counts) must be swapped alongside the slot types. Previously, the config could be mismatched after a reorder. **Fix:** Config is swapped atomically with the type change in `VJoyConfigs[]`.

### Generation-Based Re-Acquire

A `_generation` counter increments on every device node restart. `ReAcquireIfNeeded()` is called by Step 5 after `EnsureDevicesAvailable` to force existing controllers to re-claim their device IDs before `FindFreeDeviceId` runs for new controllers. `SubmitGamepadState` also detects stale handles as a fallback.

### "No Free Devices" Error

When all 16 device IDs (1-16) are in use by existing `VJoyVirtualController` instances, `FindFreeDeviceId()` returns -1 and new controllers cannot be created. This occurs when the maximum vJoy slot count is reached. The error is logged but does not crash the application — the slot remains in a "not connected" state until another vJoy slot is deleted.
