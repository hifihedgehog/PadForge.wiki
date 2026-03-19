# Build and Publish

Technical reference for building, publishing, and releasing PadForge.

---

## Solution Structure

```
PadForge.sln
├── PadForge.Engine/          Class library (net10.0-windows)
│   ├── Common/               SDL3 P/Invoke, input types, device wrappers
│   ├── Data/                 PadSetting, UserDevice, UserSetting
│   └── Properties/           AssemblyInfo.cs
│
├── PadForge.App/             WPF Application (net10.0-windows10.0.26100.0)
│   ├── Common/               SettingsManager, DriverInstaller, InputManager pipeline
│   ├── Views/                XAML pages and code-behind
│   ├── ViewModels/           MVVM ViewModels
│   ├── Services/             InputService, SettingsService, DeviceService, etc.
│   ├── WebAssets/             HTML/CSS/JS for browser virtual controller
│   ├── Models3D/             3D model classes + OBJ meshes (3DModels/)
│   ├── Models2D/             2D overlay layout classes
│   ├── 2DModels/             PNG overlay images (DS4/, XBOX360/)
│   ├── Converter/            WPF value converters
│   ├── Controls/             Custom controls (RangeSlider)
│   ├── Resources/            Icons, SDL3 DLL, embedded driver installers, localization
│   └── Properties/           AssemblyInfo.cs
│
├── nuget-local/              Local NuGet package source (MIDI Services SDK)
├── nuget.config               Registers nuget.org + nuget-local/ as package sources
│
└── tools/
    ├── DsuDiag/              DSU/Cemuhook diagnostic client
    ├── vJoy/Test/            vJoy device creation + input test
    ├── vJoy/FfbTest/         DirectInput FFB test tool
    ├── vJoy/SDK/             vJoy SDK headers and libraries
    ├── deploy.ps1            Build + deploy to C:\PadForge
    ├── deploy_and_restart.ps1  Deploy + restart running instance
    ├── capture_screenshots.ps1 Automated wiki screenshot capture
    └── (50+ diagnostic/test scripts for vJoy, UI automation, etc.)
```

## Prerequisites

| Requirement | Version | Notes |
|-------------|---------|-------|
| .NET SDK | 10.0+ | `net10.0-windows10.0.26100.0` target framework |
| Windows SDK | 10.0.26100.57 | Set via `WindowsSdkPackageVersion` in App csproj |
| Windows | 10/11 x64 | WPF + Windows-specific P/Invoke |
| Visual Studio (optional) | 2022+ | Not required; `dotnet` CLI suffices |

The minimum supported OS version is Windows 10 1809 (build 17763), set via `SupportedOSPlatformVersion` in the App csproj.

All native DLLs, driver installers, and model assets are included in the repository. No external downloads needed to build.

## Build Commands

### Debug Build

```bash
dotnet build -c Debug
```

Produces a multi-file debug output at:
```
PadForge.App/bin/Debug/net10.0-windows10.0.26100.0/win-x64/
```

Debug builds are suitable for development and debugging with Visual Studio or VS Code, but are **not suitable for deployment** -- the output contains many loose DLLs and requires the .NET runtime to be installed.

### Release Build

```bash
dotnet build -c Release
```

Produces a multi-file release output at:
```
PadForge.App/bin/Release/net10.0-windows10.0.26100.0/win-x64/
```

Like debug builds, this is not a deployable artifact. Use `dotnet publish` for deployment.

### Publish (Portable Deployment)

```bash
dotnet publish -c Release
```

Or, explicitly specifying the project:

```bash
dotnet publish PadForge.App/PadForge.App.csproj -c Release
```

**Output path:**
```
PadForge.App/bin/Release/net10.0-windows10.0.26100.0/win-x64/publish/
```

This directory contains:
```
PadForge.exe                     (~102 MB, single-file self-contained)
SDL3.dll                         (SDL3 native library, content item)
libusb-1.0.dll                   (WinUSB for Switch 2 Pro Controller, content item)
gamecontrollerdb_padforge.txt    (custom SDL gamepad mappings, content item)
LICENSE.txt                      (CC BY-NC-SA 4.0 license)
```

> **Critical:** Always use `dotnet publish` for deployment, never `dotnet build`. The project is configured for single-file self-contained publish. `dotnet build` produces a non-functional multi-file output that won't run correctly as a portable deployment.

## Single-File Publish Configuration

The App csproj defines these publish properties in a dedicated `PropertyGroup`:

```xml
<!-- Single-file portable publish: dotnet publish -c Release -->
<PropertyGroup>
  <RuntimeIdentifier>win-x64</RuntimeIdentifier>
  <PublishSingleFile>true</PublishSingleFile>
  <SelfContained>true</SelfContained>
  <IncludeNativeLibrariesForSelfExtract>true</IncludeNativeLibrariesForSelfExtract>
  <EnableCompressionInSingleFile>true</EnableCompressionInSingleFile>
  <DebugType>embedded</DebugType>
</PropertyGroup>
```

| Property | Value | Effect |
|----------|-------|--------|
| `RuntimeIdentifier` | `win-x64` | Targets 64-bit Windows only |
| `PublishSingleFile` | `true` | Bundles all managed assemblies into one exe |
| `SelfContained` | `true` | Embeds the .NET 10 runtime (no install required on target) |
| `IncludeNativeLibrariesForSelfExtract` | `true` | Packs native DLLs into the single file; extracted to a temp directory at runtime |
| `EnableCompressionInSingleFile` | `true` | Compresses the bundle (reduces exe size significantly) |
| `DebugType` | `embedded` | Debug symbols embedded directly in assemblies; no separate `.pdb` files. Preserves stack traces for crash diagnostics while keeping deployment to a single file |

**Note:** `RuntimeIdentifier` is set unconditionally in the csproj (not only during publish). This means `dotnet build` also targets `win-x64` and produces a RID-specific output folder.

## Project Configuration Details

### PadForge.App.csproj

```xml
<PropertyGroup>
  <OutputType>WinExe</OutputType>
  <TargetFramework>net10.0-windows10.0.26100.0</TargetFramework>
  <SupportedOSPlatformVersion>10.0.17763.0</SupportedOSPlatformVersion>
  <WindowsSdkPackageVersion>10.0.26100.57</WindowsSdkPackageVersion>
  <RootNamespace>PadForge</RootNamespace>
  <AssemblyName>PadForge</AssemblyName>
  <UseWPF>true</UseWPF>
  <UseWindowsForms>true</UseWindowsForms>  <!-- For NotifyIcon system tray -->
  <LangVersion>latest</LangVersion>
  <Nullable>disable</Nullable>
  <ImplicitUsings>enable</ImplicitUsings>
  <GenerateAssemblyInfo>false</GenerateAssemblyInfo>  <!-- Manual AssemblyInfo.cs -->
</PropertyGroup>
```

Key settings:

- **`TargetFramework`** -- `net10.0-windows10.0.26100.0` targets .NET 10 with Windows 10 SDK build 26100 (Windows 11 24H2). This enables WinRT APIs and Windows-specific features.
- **`SupportedOSPlatformVersion`** -- `10.0.17763.0` (Windows 10 1809) is the minimum OS the app can run on.
- **`WindowsSdkPackageVersion`** -- `10.0.26100.57` pins the exact Windows SDK NuGet package version.
- **`UseWindowsForms`** -- Enabled solely for `NotifyIcon` system tray support, not for WinForms UI.
- **`GenerateAssemblyInfo`** -- Disabled in favor of manual `Properties/AssemblyInfo.cs`.
- **`Nullable`** -- Disabled project-wide (nullable reference types are not used).

**WinForms implicit using removal** -- prevents `System.Drawing` / `System.Windows.Forms` ambiguity with WPF types:
```xml
<ItemGroup>
  <Using Remove="System.Drawing" />
  <Using Remove="System.Windows.Forms" />
</ItemGroup>
```

### PadForge.Engine.csproj

```xml
<PropertyGroup>
  <TargetFramework>net10.0-windows</TargetFramework>
  <RootNamespace>PadForge.Engine</RootNamespace>
  <AssemblyName>PadForge.Engine</AssemblyName>
  <LangVersion>latest</LangVersion>
  <Nullable>disable</Nullable>
  <ImplicitUsings>enable</ImplicitUsings>
  <GenerateAssemblyInfo>false</GenerateAssemblyInfo>
  <DebugType>embedded</DebugType>
</PropertyGroup>
```

The Engine targets `net10.0-windows` (no specific SDK version needed). It has **zero NuGet dependencies** -- all SDL3 and system interop is via raw `[DllImport]` P/Invoke.

### Assembly Versioning

Version is set manually in `Properties/AssemblyInfo.cs` in both projects. Both projects set `GenerateAssemblyInfo` to `false` so MSBuild does not auto-generate assembly attributes.

**PadForge.App** (`PadForge.App/Properties/AssemblyInfo.cs`):
```csharp
[assembly: AssemblyVersion("2.1.0.0")]
[assembly: AssemblyFileVersion("2.1.0.0")]
```

**PadForge.Engine** (`PadForge.Engine/Properties/AssemblyInfo.cs`):
```csharp
[assembly: AssemblyVersion("2.0.0.0")]
[assembly: AssemblyFileVersion("2.0.0.0")]
```

The App and Engine versions are **independent**. The App version tracks user-facing releases. The Engine version tracks breaking API changes in the engine library.

Both AssemblyInfo files also include metadata attributes (`AssemblyTitle`, `AssemblyCompany`, `AssemblyCopyright`, `Guid`, etc.) and the App has WPF-specific `ThemeInfo` and `ComVisible` attributes.

**Important:** Do not bump versions unless explicitly preparing a release. GitHub Releases use git tag names (e.g., `v2.0.0-beta3`) as the version identifier, not AssemblyVersion.

## NuGet Dependencies

### PadForge.App

| Package | Version | Source | Purpose |
|---------|---------|--------|---------|
| **ModernWpfUI** | 0.9.6 | nuget.org | Fluent Design theme for WPF (dark mode, NavigationView, controls) |
| **HelixToolkit.Core.Wpf** | 2.27.3 | nuget.org | 3D viewport rendering (OBJ model loading, camera, lighting) |
| **CommunityToolkit.Mvvm** | 8.2.2 | nuget.org | MVVM: `ObservableObject`, `RelayCommand`, `[ObservableProperty]` |
| **Nefarius.ViGEm.Client** | 1.21.256 | nuget.org | ViGEm virtual Xbox 360 and DualShock 4 controller client API |
| **NAudio.Wasapi** | 2.2.1 | nuget.org | WASAPI loopback audio capture for bass-driven rumble detection |
| **Microsoft.Windows.Devices.Midi2** | 1.0.16-rc.3.7 | **nuget-local/** | Windows MIDI Services SDK for virtual MIDI device creation |

### PadForge.Engine

No NuGet dependencies. All SDL3 and system interop is via raw P/Invoke.

### Local NuGet Source (`nuget-local/`)

The Windows MIDI Services SDK package is not available on nuget.org. The `.nupkg` file is stored locally:

```
nuget-local/Microsoft.Windows.Devices.Midi2.1.0.16-rc.3.7.nupkg
```

The solution's `nuget.config` registers this folder as an additional package source:

```xml
<configuration>
  <packageSources>
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" />
    <add key="local" value="nuget-local" />
  </packageSources>
</configuration>
```

This ensures `dotnet restore` resolves the MIDI package without manual configuration. The `nuget.config` file must be present alongside `PadForge.sln` for builds to succeed.

## Native DLLs (Content Items)

These files are copied alongside `PadForge.exe` in the output. They use `Content` with `CopyToOutputDirectory` and are **not** embedded inside the single-file exe.

### SDL3.dll and libusb-1.0.dll

```xml
<Content Include="Resources\SDL3\x64\SDL3.dll" Link="SDL3.dll"
         Condition="Exists('Resources\SDL3\x64\SDL3.dll')">
  <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
</Content>
<Content Include="Resources\SDL3\x64\libusb-1.0.dll" Link="libusb-1.0.dll"
         Condition="Exists('Resources\SDL3\x64\libusb-1.0.dll')">
  <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
</Content>
```

- **`Link="SDL3.dll"`** -- Flattens the file to the output root (next to `PadForge.exe`) instead of preserving the `Resources\SDL3\x64\` subdirectory path.
- **`Condition="Exists(...)"`** -- Makes the build succeed even if the DLL hasn't been placed yet (e.g., fresh clone before downloading SDL3).
- **SDL3.dll** is a **custom fork** built from `SDL3-build/SDL/` with WinUSB support for Switch 2 Pro Controller. See [[SDL3 Integration]] for build instructions.
- **libusb-1.0.dll** provides WinUSB access required by the SDL3 fork for Switch 2 Pro Controller communication.

Source location: `PadForge.App/Resources/SDL3/x64/`

### gamecontrollerdb_padforge.txt

```xml
<Content Include="gamecontrollerdb_padforge.txt">
  <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
</Content>
```

Custom SDL gamepad mapping database with PadForge-specific controller entries (e.g., DualShock 3 via DsHidMini SDF). SDL3 loads this at runtime for device recognition. Community mappings can be submitted via the GitHub issue template.

Source location: `PadForge.App/gamecontrollerdb_padforge.txt`

## Embedded Resources

These files are compiled into the assembly and are **not** visible as separate files in the output.

### Driver Installers (EmbeddedResource)

```xml
<EmbeddedResource Include="Resources\ViGEmBus_1.22.0_x64_x86_arm64.exe" />
<EmbeddedResource Include="Resources\HidHide_1.5.230_x64.exe" />
<EmbeddedResource Include="Resources\vJoyDriver.zip" />
```

| Resource | Size | Purpose |
|----------|------|---------|
| `ViGEmBus_1.22.0_x64_x86_arm64.exe` | ViGEmBus installer | Virtual Xbox 360 / DS4 controller driver |
| `HidHide_1.5.230_x64.exe` | HidHide installer | Hides physical controllers from other applications |
| `vJoyDriver.zip` | vJoy driver archive | Virtual joystick driver (extracted to `C:\Program Files\vJoy\`) |

These are extracted at runtime by `DriverInstaller.cs` when the user clicks Install in Settings. They are **not needed to run PadForge** -- only for optional driver installation.

### 3D Model Assets (EmbeddedResource)

```xml
<!-- 3D controller model assets (adapted from Handheld Companion, CC BY-NC-SA 4.0) -->
<EmbeddedResource Include="3DModels\**\*.obj" />
```

OBJ mesh files for 3D controller visualization:
- `3DModels/XBOX360/` -- 31 OBJ files (Xbox 360 controller parts)
- `3DModels/DS4/` -- 36 OBJ files (DualShock 4 controller parts)

Loaded by `ControllerModelBase.LoadModel()` at runtime via `Assembly.GetManifestResourceStream()`.

### Web Controller Assets (EmbeddedResource)

```xml
<!-- Web controller frontend assets (embedded, served by WebControllerServer) -->
<EmbeddedResource Include="WebAssets\**\*" />
```

HTML/CSS/JS files for the browser-based virtual controller (Phase 5):
- `WebAssets/index.html` -- Landing page
- `WebAssets/controller.html` -- Virtual gamepad UI
- `WebAssets/css/controller.css` -- Gamepad styling
- `WebAssets/js/controller_client.js` -- WebSocket client logic
- `WebAssets/js/nipplejs.min.js` -- Virtual joystick library

Served by the embedded Kestrel web server at runtime.

### Localization Strings (EmbeddedResource)

```xml
<EmbeddedResource Update="Resources\Strings\Strings.resx">
  <Generator>PublicResXFileCodeGenerator</Generator>
  <LastGenOutput>Strings.Designer.cs</LastGenOutput>
</EmbeddedResource>
```

Resource files for multilingual UI support:

| File | Language |
|------|----------|
| `Strings.resx` | English (default/fallback) |
| `Strings.de.resx` | German |
| `Strings.es.resx` | Spanish |
| `Strings.fr.resx` | French |
| `Strings.it.resx` | Italian |
| `Strings.ja.resx` | Japanese |
| `Strings.ko.resx` | Korean |
| `Strings.nl.resx` | Dutch |
| `Strings.pt-BR.resx` | Brazilian Portuguese |
| `Strings.zh-Hans.resx` | Simplified Chinese |

The default `Strings.resx` uses `PublicResXFileCodeGenerator` to produce `Strings.Designer.cs`, providing strongly-typed string access via `Strings.PropertyName`. Satellite `.resx` files follow the standard .NET localization convention and are compiled into satellite assemblies automatically.

### 2D Model Assets (Resource)

```xml
<!-- 2D controller model assets (Gamepad-Asset-Pack by AL2009man, MIT license) -->
<Resource Include="2DModels\**\*.png" />
```

PNG overlay images for 2D controller schematic view:
- `2DModels/DS4/` -- DualShock 4 parts
- `2DModels/XBOX360/` -- Xbox 360 parts

These use `Resource` (not `EmbeddedResource`) so they can be loaded as WPF pack URIs (`pack://application:,,,/2DModels/...`).

### Other Resources

```xml
<Resource Include="Resources\Xbox Series Controller - Front.png" />
<Resource Include="Resources\Xbox Series Controller - Top.png" />
<Content Include="Resources\PadForge.ico" />
```

- Controller PNG images used in the mapping UI.
- `PadForge.ico` is the application icon, referenced via `<ApplicationIcon>` in the csproj.
- `Resources/ControllerIcons.xaml` contains XAML vector icon definitions (loaded as a resource dictionary).

## CI/CD (GitHub Actions)

The repository has a GitHub Actions workflow at `.github/workflows/build.yml`.

### Triggers

```yaml
on:
  push:
    branches: [v2-dev]
  pull_request:
    branches: [v2-dev]
  workflow_dispatch:
```

Builds run on every push/PR to `v2-dev` and can be triggered manually.

### Build Steps

1. **Checkout** -- `actions/checkout@v4` with `fetch-depth: 0` (full history for commit counting)
2. **Setup .NET** -- `actions/setup-dotnet@v4` with `dotnet-version: 10.x`
3. **Publish** -- `dotnet publish PadForge.App/PadForge.App.csproj -c Release`
4. **Upload artifact** -- Uploads the publish directory as a downloadable artifact named `PadForge_r{COMMIT_COUNT}@{COMMIT_SHORT}`

### Automatic Releases (push to v2-dev only)

On push (not PR), the workflow creates two GitHub releases:

- **`archive-v2-dev`** -- Accumulates every build as a separate zip (`PadForge_r{N}@{SHA}.zip`). Each upload uses `--clobber` for the latest, while preserving the archive release tag across builds.
- **`latest-v2-dev`** -- Recreated from scratch on every push (deletes the old release first). Always contains `PadForge.zip` with the most recent build. This is the "always up to date" download link.

Both are marked as `--prerelease`. The archive release cross-links to the latest release in its notes, and vice versa.

### Artifact Naming

```
PadForge_r{COMMIT_COUNT}@{7-char COMMIT_SHA}
```

Example: `PadForge_r342@f35bb36`

### Environment Variables

```yaml
env:
  DOTNET_NOLOGO: true
  DOTNET_CLI_TELEMETRY_OPTOUT: true
```

### Formal Releases

Formal releases (e.g., `v2.0.0`, `v2.1.0-beta1`) are created manually using `gh release create` with a version tag. See the [Release Workflow](#release-workflow) section below.

## Deployment

PadForge is a portable application -- no installer required.

### Local Deployment

Copy the publish output to any folder:
```bash
cp PadForge.App/bin/Release/net10.0-windows10.0.26100.0/win-x64/publish/PadForge.exe C:\PadForge\PadForge.exe
```

The following files must be alongside PadForge.exe:
- `SDL3.dll` -- SDL3 native library
- `libusb-1.0.dll` -- WinUSB access for Switch 2 Pro Controller
- `gamecontrollerdb_padforge.txt` -- SDL3 gamepad mapping database (optional, enhances device recognition)
- `LICENSE.txt` -- License file (CC BY-NC-SA 4.0)

These are automatically placed by `dotnet publish`.

### Development Deploy Scripts

The `tools/` directory includes convenience scripts for rapid iteration:

```bash
# Build, publish, and copy to C:\PadForge
tools/deploy.ps1

# Build, kill running PadForge, deploy, restart
tools/deploy_and_restart.ps1
```

### First Run

On first run, PadForge creates `PadForge.xml` in the same directory as the executable to store all settings, mappings, and profiles.

If the vJoy driver is installed, PadForge requests administrator privileges on startup (auto-elevation in `App.xaml.cs`).

## Release Workflow

### 1. Update Version (if needed)

Edit both AssemblyInfo files:
- `PadForge.App/Properties/AssemblyInfo.cs` -- `AssemblyVersion` and `AssemblyFileVersion`
- `PadForge.Engine/Properties/AssemblyInfo.cs` -- only if the Engine API changed

### 2. Build

```bash
dotnet publish -c Release
```

### 3. Deploy and Test

```bash
cp PadForge.App/bin/Release/net10.0-windows10.0.26100.0/win-x64/publish/PadForge.exe C:\PadForge\PadForge.exe
```

Run `C:\PadForge\PadForge.exe` and verify functionality.

### 4. Commit and Push

```bash
git add -A
git commit -m "Release vX.Y.Z"
git push
```

### 5. Create Binary Zip

```bash
cd PadForge.App/bin/Release/net10.0-windows10.0.26100.0/win-x64/publish
zip -r PadForge-vX.Y.Z-win-x64.zip .
```

### 6. Create GitHub Release

```bash
gh release create vX.Y.Z --title "PadForge vX.Y.Z" --notes "Release notes here"
gh release upload vX.Y.Z PadForge-vX.Y.Z-win-x64.zip
```

Use `--prerelease` for beta/RC releases. Use `--latest` to make it the default download.

## Diagnostic Tools (`tools/`)

The `tools/` directory contains standalone diagnostic utilities and development scripts.

### DsuDiag

```bash
cd tools/DsuDiag
dotnet run
```

| Property | Value |
|----------|-------|
| Target framework | net8.0 |
| Dependencies | None |
| Purpose | Real-time DSU/Cemuhook UDP client displaying received motion data per slot |

Useful for verifying gyro/accelerometer axis mapping against the DSU motion server.

### VJoyTest

```bash
cd tools/vJoy/Test
dotnet run -- axes=6 buttons=11 povs=1
```

| Property | Value |
|----------|-------|
| Target framework | net8.0-windows (win-x64) |
| Dependencies | None (P/Invoke to vJoyInterface.dll) |
| Purpose | Creates a vJoy device with specified configuration and runs input test with WinMM readback |

### FfbTest

```bash
cd tools/vJoy/FfbTest
dotnet run
```

| Property | Value |
|----------|-------|
| Target framework | net8.0 |
| Dependencies | SharpDX 4.2.0, SharpDX.DirectInput 4.2.0 |
| Purpose | DirectInput force feedback test tool with interactive menu for ConstantForce and Sine effects |

Uses a message-only window (`HWND_MESSAGE`) for DirectInput Exclusive cooperative level.

### Development Scripts

The `tools/` directory also contains PowerShell scripts for development workflows:

| Script | Purpose |
|--------|---------|
| `deploy.ps1` | Build + publish + copy to `C:\PadForge` |
| `deploy_and_restart.ps1` | Deploy + kill running instance + restart |
| `capture_screenshots.ps1` | Automated wiki screenshot capture |
| `capture_pads.ps1` | Screenshot the Pads/mapping page |
| `capture_macros.ps1` | Screenshot the Macros page |
| `capture_3d_2d.ps1` | Screenshot 3D/2D controller views |
| `cleanup_vjoy.ps1` | Remove orphaned vJoy device nodes |
| `check_vjoy_state.ps1` | Diagnostic: inspect vJoy driver and device state |

The remaining ~50 scripts are ad-hoc diagnostic and test utilities for vJoy device lifecycle, UI automation testing, and driver debugging.

## Troubleshooting Build Issues

| Issue | Cause | Fix |
|-------|-------|-----|
| `SDL3.dll` not found at runtime | DLL not in `Resources\SDL3\x64\` | Download from SDL3 releases or build from fork |
| MIDI package not found | `nuget.config` missing or `nuget-local/` folder missing | Ensure both are present at solution root |
| Missing WPF types | Using `dotnet build` instead of `dotnet publish` for deployment | Always use `dotnet publish -c Release` for deployment |
| `System.Drawing` ambiguity | WinForms implicit usings conflict with WPF | Ensure `<Using Remove="System.Drawing" />` is in csproj |
| HelixToolkit errors | Package restore failed | Run `dotnet restore` first |
| Large exe size (~102 MB) | Expected -- self-contained with .NET runtime bundled | `EnableCompressionInSingleFile` is already enabled |
| CI build fails | .NET 10 SDK not available in runner | Check `actions/setup-dotnet` version supports .NET 10 preview |
| vJoy P/Invoke `DllNotFoundException` | vJoy driver not installed | Expected -- app degrades gracefully without vJoy |

---

**See also:** [[Architecture Overview]] | [[Engine Library]] | [[Settings and Serialization]] | [[SDL3 Integration]]
