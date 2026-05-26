<#
.SYNOPSIS
    Captures screenshots of every PadForge page for the GitHub wiki.
.DESCRIPTION
    Uses UI Automation to reliably navigate PadForge's interface regardless of
    window size, DPI, or sidebar state. Produces one PNG per page/tab.
.NOTES
    - PadForge must be running with at least one controller slot and one macro defined.
    - MUST run elevated. PadForge declares requireAdministrator in its manifest, and
      non-elevated UIA queries return zero descendants on elevated processes (UIPI).
      This script self-elevates if not already admin.
    - For the best macro screenshot, create at least one macro with a few actions.
#>

param(
    [string]$OutputDir = "C:\Users\sonic\OneDrive\Documents\GitHub\PadForge.wiki\images"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# --- Self-elevate -------------------------------------------------------------
$isAdmin = ([System.Security.Principal.WindowsPrincipal][System.Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Re-launching capture.ps1 elevated. PadForge runs as administrator, and a non-elevated UIA reader returns zero descendants on it (UIPI)."
    $argList = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$MyInvocation.MyCommand.Path)
    if ($OutputDir) { $argList += @('-OutputDir', $OutputDir) }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
    exit
}

# --- Assemblies ---------------------------------------------------------------
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

# --- P/Invoke -----------------------------------------------------------------
Add-Type @"
using System;
using System.Runtime.InteropServices;

public class Win32 {
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int n);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern uint SendInput(uint n, INPUT[] inp, int sz);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc p, IntPtr l);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
    public delegate bool EnumWindowsProc(IntPtr hwnd, IntPtr lParam);

    public static readonly IntPtr TOPMOST = new IntPtr(-1);
    public static readonly IntPtr NOTOPMOST = new IntPtr(-2);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int dx, dy;
        public uint mouseData, dwFlags, time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Explicit, Size = 40)]
    public struct INPUT {
        [FieldOffset(0)] public uint type;
        [FieldOffset(8)] public MOUSEINPUT mi;
    }

    public static void ClickAt(int px, int py) {
        int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1);
        int nx = (int)(((long)px * 65535) / (sw - 1));
        int ny = (int)(((long)py * 65535) / (sh - 1));
        INPUT[] i = new INPUT[3];
        i[0].type = 0; i[0].mi.dx = nx; i[0].mi.dy = ny; i[0].mi.dwFlags = 0x8001;
        i[1].type = 0; i[1].mi.dx = nx; i[1].mi.dy = ny; i[1].mi.dwFlags = 0x8002;
        i[2].type = 0; i[2].mi.dx = nx; i[2].mi.dy = ny; i[2].mi.dwFlags = 0x8004;
        SendInput(3, i, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void MoveTo(int px, int py) {
        int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1);
        int nx = (int)(((long)px * 65535) / (sw - 1));
        int ny = (int)(((long)py * 65535) / (sh - 1));
        INPUT[] i = new INPUT[1];
        i[0].type = 0; i[0].mi.dx = nx; i[0].mi.dy = ny; i[0].mi.dwFlags = 0x8001;
        SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void ForceFG(IntPtr hwnd) {
        IntPtr fg = GetForegroundWindow();
        uint fgTid, myTid = GetCurrentThreadId();
        GetWindowThreadProcessId(fg, out fgTid);
        if (fgTid != myTid) AttachThreadInput(myTid, fgTid, true);
        // SW_SHOW (5) shows the window in its current state without un-maximizing.
        // Using SW_RESTORE (9) here was causing every Cap() call to demote a maximized
        // window back to its restored size mid-run, producing inconsistent screenshot dimensions.
        ShowWindow(hwnd, 5);
        SetForegroundWindow(hwnd);
        if (fgTid != myTid) AttachThreadInput(myTid, fgTid, false);
    }
}
"@

[Win32]::SetProcessDPIAware() | Out-Null

# --- UIA helpers --------------------------------------------------------------
$TC = [System.Windows.Automation.TreeScope]::Children
$TD = [System.Windows.Automation.TreeScope]::Descendants
$TRUE_COND = [System.Windows.Automation.Condition]::TrueCondition

function Find-UIA {
    param(
        [System.Windows.Automation.AutomationElement]$Parent = $script:uiaWin,
        [string]$Name,
        [string]$Aid,
        [System.Windows.Automation.ControlType]$CT
    )
    $conds = @()
    if ($Name) {
        $conds += New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::NameProperty, $Name)
    }
    if ($Aid) {
        $conds += New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::AutomationIdProperty, $Aid)
    }
    if ($CT) {
        $conds += New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::ControlTypeProperty, $CT)
    }
    if ($conds.Count -eq 0) { return $null }
    $c = if ($conds.Count -eq 1) { $conds[0] }
         else { New-Object System.Windows.Automation.AndCondition($conds) }
    return $Parent.FindFirst($TD, $c)
}

function Find-AllUIA {
    param(
        [System.Windows.Automation.AutomationElement]$Parent = $script:uiaWin,
        [System.Windows.Automation.ControlType]$CT
    )
    $c = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty, $CT)
    return $Parent.FindAll($TD, $c)
}

function Click-El {
    param(
        [System.Windows.Automation.AutomationElement]$El,
        [int]$Delay = 800,
        [string]$Label
    )
    if (-not $El) { Write-Host "  !! NOT FOUND: $Label" -ForegroundColor Red; return $false }
    $r = $El.Current.BoundingRectangle
    if ($r.IsEmpty -or $r.Width -le 0) {
        Write-Host "  !! EMPTY BOUNDS: $Label" -ForegroundColor Red; return $false
    }
    $cx = [int]($r.X + $r.Width / 2); $cy = [int]($r.Y + $r.Height / 2)
    $n = if ($Label) { $Label } else { $El.Current.Name }
    Write-Host ("  Click '{0}' at ({1},{2}) [{3}x{4}]" -f $n, $cx, $cy, [int]$r.Width, [int]$r.Height)
    [Win32]::ForceFG($script:hwnd)
    Start-Sleep -Milliseconds 100
    [Win32]::ClickAt($cx, $cy)
    Start-Sleep -Milliseconds $Delay
    return $true
}

function Cap {
    param([string]$Name)
    [Win32]::ForceFG($script:hwnd)
    Start-Sleep -Milliseconds 300
    # Park mouse in status bar to avoid hover highlights
    $r = New-Object Win32+RECT
    [Win32]::GetWindowRect($script:hwnd, [ref]$r) | Out-Null
    $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
    if ($w -le 0 -or $h -le 0) {
        Write-Host "  !! Invalid window size ${w}x${h}, skipping $Name (PadForge window minimized/closed?)" -ForegroundColor Red
        return
    }
    [Win32]::MoveTo(($r.Right - 100), ($r.Bottom - 15))
    Start-Sleep -Milliseconds 200
    try {
        $bmp = New-Object System.Drawing.Bitmap($w, $h)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($r.Left, $r.Top, 0, 0, [System.Drawing.Size]::new($w, $h))
        $g.Dispose()
        $p = Join-Path $script:OutputDir "$Name.png"
        $bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        $kb = [math]::Round((Get-Item $p).Length / 1024)
        Write-Host "  >> $Name.png (${kb}KB)" -ForegroundColor Green
    } catch {
        Write-Host "  !! Cap failed for $Name : $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Select a UIA element via SelectionItemPattern (no mouse click needed)
function Select-El {
    param(
        [System.Windows.Automation.AutomationElement]$El,
        [int]$Delay = 800,
        [string]$Label
    )
    if (-not $El) { Write-Host "  !! NOT FOUND: $Label" -ForegroundColor Red; return $false }
    $n = if ($Label) { $Label } else { $El.Current.Name }
    try {
        $pat = $El.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
        Write-Host "  Select '$n' (SelectionItemPattern)"
        $pat.Select()
        Start-Sleep -Milliseconds $Delay
        return $true
    } catch {
        Write-Host "  Select '$n' -- no SelectionItemPattern, falling back to click"
        return (Click-El $El -Label $Label -Delay $Delay)
    }
}

# Navigate sidebar item by name using SelectionItemPattern
function Nav {
    param([string]$Name)
    foreach ($ctName in @("ListItem", "TreeItem")) {
        $ct = [System.Windows.Automation.ControlType]::$ctName
        $el = Find-UIA -Name $Name -CT $ct
        if ($el) { return (Select-El $el -Label $Name) }
    }
    $el = Find-UIA -Name $Name
    if ($el) { return (Select-El $el -Label $Name) }
    Write-Host "  !! Nav '$Name' not found" -ForegroundColor Red
    return $false
}

# Find controller slot:
# 1. Try sidebar nav by AutomationName "Pad1".."Pad16" (set via AutomationProperties.SetName).
# 2. If WPF virtualization hides those, fall back to clicking the first card inside
#    Dashboard's SlotsItemsControl (Border with Tag={Binding PadIndex}, has a
#    PreviewMouseLeftButtonDown handler that fires SlotCardClicked). Caller is
#    expected to have navigated to Dashboard first.
function Find-Slot {
    for ($i = 1; $i -le 16; $i++) {
        $el = Find-UIA -Name "Pad$i"
        if ($el) { Write-Host "  Slot found via sidebar: 'Pad$i'"; return $el }
    }
    # Fallback: dashboard card
    $slots = Find-UIA -Aid "SlotsItemsControl"
    if ($slots) {
        $children = $slots.FindAll($TC, [System.Windows.Automation.Condition]::TrueCondition)
        if ($children -and $children.Count -gt 0) {
            Write-Host "  Slot found via dashboard card (count=$($children.Count))"
            return $children[0]
        }
    }
    return $null
}

# Click tab (RadioButton by name) -- the TabStripButton style fires its
# action on Click, not on IsChecked-via-SelectionItemPattern, so we must
# do a real mouse click. If the tab is off-screen (the strip wraps when
# narrow), ScrollIntoView brings it into the window first.
function Tab {
    param([string]$Name)
    $padPage = Find-UIA -Aid "PadPageView"
    $searchIn = if ($padPage) { $padPage } else { $script:uiaWin }
    $el = Find-UIA -Parent $searchIn -Name $Name -CT ([System.Windows.Automation.ControlType]::RadioButton)
    if (-not $el) {
        Start-Sleep -Milliseconds 500
        $padPage = Find-UIA -Aid "PadPageView"
        $searchIn = if ($padPage) { $padPage } else { $script:uiaWin }
        $el = Find-UIA -Parent $searchIn -Name $Name -CT ([System.Windows.Automation.ControlType]::RadioButton)
    }
    if (-not $el) { $el = Find-UIA -Name $Name }
    if (-not $el) {
        Write-Host "  !! Tab '$Name' not found" -ForegroundColor Yellow
        return $false
    }
    try { $el.GetCurrentPattern([System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView() } catch {}
    Start-Sleep -Milliseconds 150
    return (Click-El $el -Label "Tab:$Name" -Delay 1000)
}

# --- Setup --------------------------------------------------------------------
if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }

$proc = Get-Process PadForge -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Error "PadForge is not running! Start PadForge first."; exit 1 }

$hwnd = $proc.MainWindowHandle
Write-Host "PadForge PID=$($proc.Id) HWND=$hwnd"

# Hide ONLY the PadForge Touchpad overlay window if it's currently visible —
# it's the one secondary window that can bleed into screenshots. Do NOT touch
# any other PadForge-owned window. Earlier versions of this script hid
# everything (IME helpers, .NET broadcast windows, MediaContextNotificationWindow,
# etc.) and then "restored" them with SW_SHOWNA, which actually MADE THEM VISIBLE
# because they were never visible to begin with. Don't repeat that.
$script:hiddenHwnds = New-Object System.Collections.ArrayList
$enumCb = [Win32+EnumWindowsProc]{
    param($h, $l)
    if (-not [Win32]::IsWindowVisible($h)) { return $true }   # skip already-hidden
    $pid_ = 0
    [Win32]::GetWindowThreadProcessId($h, [ref]$pid_) | Out-Null
    if ($pid_ -ne $proc.Id -or $h -eq $hwnd) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [Win32]::GetWindowText($h, $sb, 256) | Out-Null
    $title = $sb.ToString()
    if ($title -eq "PadForge Touchpad") {
        [Win32]::ShowWindow($h, 0) | Out-Null
        [void]$script:hiddenHwnds.Add($h)
    }
    return $true
}
[Win32]::EnumWindows($enumCb, [IntPtr]::Zero) | Out-Null
Write-Host "Hidden $($script:hiddenHwnds.Count) PadForge Touchpad overlay window(s) for clean captures"

[Win32]::ForceFG($hwnd)
[Win32]::ShowWindow($hwnd, 3) | Out-Null  # SW_MAXIMIZE
Start-Sleep -Milliseconds 800
[Win32]::SetWindowPos($hwnd, [Win32]::TOPMOST, 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Milliseconds 500

$rect = New-Object Win32+RECT
[Win32]::GetWindowRect($hwnd, [ref]$rect) | Out-Null
$winW = $rect.Right - $rect.Left; $winH = $rect.Bottom - $rect.Top
Write-Host "Window: ${winW}x${winH} at ($($rect.Left),$($rect.Top))"
Write-Host "Screen: $([Win32]::GetSystemMetrics(0))x$([Win32]::GetSystemMetrics(1))"

$uiaRoot = [System.Windows.Automation.AutomationElement]::RootElement
$pidCond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ProcessIdProperty, $proc.Id)
$uiaWin = $uiaRoot.FindFirst($TC, $pidCond)
if (-not $uiaWin) { Write-Error "PadForge not in UIA tree!"; exit 1 }
Write-Host "UIA: '$($uiaWin.Current.Name)'"

# Expand sidebar if compact
$hamburger = Find-UIA -Aid "TogglePaneButton" -CT ([System.Windows.Automation.ControlType]::Button)
if (-not $hamburger) {
    $hamburger = Find-UIA -Name "Toggle navigation" -CT ([System.Windows.Automation.ControlType]::Button)
}
if ($hamburger) {
    $dash = Find-UIA -Name "Dashboard"
    if ($dash -and $dash.Current.BoundingRectangle.Width -lt 120) {
        Write-Host "Sidebar compact -- expanding..."
        Click-El $hamburger -Label "Hamburger" -Delay 500
    } else {
        Write-Host "Sidebar already expanded"
    }
}

# --- Capture ------------------------------------------------------------------
Write-Host ""
Write-Host "=== CAPTURING ===" -ForegroundColor Cyan
Write-Host ""

# Warm-up click to ensure PadForge has input focus (first SendInput can be absorbed)
[Win32]::ForceFG($hwnd)
Start-Sleep -Milliseconds 200
$wr = New-Object Win32+RECT
[Win32]::GetWindowRect($hwnd, [ref]$wr) | Out-Null
[Win32]::ClickAt([int](($wr.Left + $wr.Right) / 2), ($wr.Top + 30))
Start-Sleep -Milliseconds 500

# 1. Dashboard
Write-Host "[1/13] Dashboard"
Nav "Dashboard"; Cap "dashboard"

# 2. Profiles
Write-Host "[2/13] Profiles"
Nav "Profiles"; Cap "profiles"

# 3. Devices
Write-Host "[3/13] Devices"
Nav "Devices"; Cap "devices"

# 4-10. Controller slot + tabs
Write-Host "[4/13] Controller (3D view)"
$slot = Find-Slot
if ($slot) {
    Select-El $slot -Label "Controller Slot" -Delay 1500

    # Click the first (unnamed) RadioButton in PadPageView -- this is the 3D visualization tab
    $padPage = Find-UIA -Aid "PadPageView"
    if ($padPage) {
        $rbCond = New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
            [System.Windows.Automation.ControlType]::RadioButton)
        $tabs = $padPage.FindAll($TC, $rbCond)
        if ($tabs.Count -gt 0) {
            $firstTab = $tabs[0]
            Write-Host "  Clicking first tab: '$($firstTab.Current.Name)' (3D view)"
            Click-El $firstTab -Label "3D View Tab" -Delay 2000
        }
    } else {
        Write-Host "  !! PadPageView not found" -ForegroundColor Yellow
    }
    Cap "pad-controller-3d"

    # 5. 2D view toggle
    # ViewModeToggle is inside the TabControl content. The TabControl's custom
    # ContentPresenter template strips its descendants from the UIA tree even
    # with AutomationProperties.AutomationId set on the Button. Click via
    # screen coords: toggle is at PadPageView origin + (27, 125) DIPs.
    # Verified 2026-04-26 at 1.5x DPI: PadPageView=(349,75), toggle=(390,263).
    Write-Host "[5/13] Controller (2D view)"
    $padPage2 = Find-UIA -Aid "PadPageView"
    if ($padPage2) {
        $ppRect = $padPage2.Current.BoundingRectangle
        $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
        $dpiScale = $g.DpiX / 96.0
        $g.Dispose()
        $toggleX = [int]($ppRect.X + 27 * $dpiScale)
        $toggleY = [int]($ppRect.Y + 125 * $dpiScale)
        Write-Host "  Clicking 2D toggle at ($toggleX, $toggleY) [PadPageView+(27,125) DIPs * scale=$dpiScale]"
        [Win32]::ForceFG($script:hwnd)
        Start-Sleep -Milliseconds 100
        [Win32]::ClickAt($toggleX, $toggleY)
        Start-Sleep -Milliseconds 1500
        Cap "pad-controller-2d"
        # Click again to go back to 3D so the rest of the captures show 3D
        Start-Sleep -Milliseconds 200
        [Win32]::ClickAt($toggleX, $toggleY)
        Start-Sleep -Milliseconds 500
    } else {
        Write-Host "  !! PadPageView not found, skipping 2D" -ForegroundColor Yellow
    }

    # 6. Macros -- click into the second macro (which has a sample action).
    # Macros listbox is inside the TabControl content, which is stripped from UIA
    # tree by the custom ContentPresenter template, so list items are not findable.
    # Click via screen coords: Macro 2 row sits at PadPageView+(50,242) DIPs.
    # Verified 2026-04-26 at 1.5x DPI: PadPageView=(349,75), Macro 2=(415,397).
    Write-Host "[6/13] Macros"
    if (Tab "Macros") {
        Start-Sleep -Milliseconds 800
        $padPageM = Find-UIA -Aid "PadPageView"
        if ($padPageM) {
            $ppRect = $padPageM.Current.BoundingRectangle
            $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
            $dpiScale = $g.DpiX / 96.0
            $g.Dispose()
            $macroX = [int]($ppRect.X + 44 * $dpiScale)
            $macroY = [int]($ppRect.Y + 215 * $dpiScale)
            Write-Host "  Clicking Macro 2 at ($macroX, $macroY) [PadPageView+(44,215) DIPs * scale=$dpiScale]"
            [Win32]::ForceFG($script:hwnd)
            Start-Sleep -Milliseconds 100
            [Win32]::ClickAt($macroX, $macroY)
            Start-Sleep -Milliseconds 1500
        } else {
            Write-Host "  !! PadPageView missing - falling back to fixed coords"
            [Win32]::ClickAt(415, 397)
            Start-Sleep -Milliseconds 1500
        }
    }
    Cap "pad-macros"

    # 7. Mappings
    Write-Host "[7/13] Mappings"
    Tab "Mappings"; Cap "pad-mappings"

    # 8. Sticks
    Write-Host "[8/13] Sticks"
    Tab "Sticks"; Cap "pad-sticks"

    # 8a/8b. Sticks dropdowns (deadzone shape, sensitivity preset).
    # WPF Popup contents are not exposed to UIA, but the parent ComboBox
    # supports ExpandCollapsePattern. Expand opens the popup visually,
    # then we capture pixels and Collapse closes.
    #
    # Target the combo by AutomationId where the XAML provides one --
    # iterating all ComboBoxes and probing for item names opens the
    # Preset and Assigned-Device combos transiently and can capture
    # the wrong dropdown if the right one isn't on the active tab.
    function Capture-DropdownByAutomationId {
        param([string]$AutomationId, [string]$OutName)
        $cb = Find-UIA -Aid $AutomationId -CT ([System.Windows.Automation.ControlType]::ComboBox)
        if (-not $cb) {
            Write-Host "  !! Combo '$AutomationId' not found for $OutName" -ForegroundColor Yellow
            return $false
        }
        try { $cb.GetCurrentPattern([System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView() } catch {}
        Start-Sleep -Milliseconds 150
        try {
            $ep = $cb.GetCurrentPattern([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
            $ep.Expand()
            Start-Sleep -Milliseconds 600
            Cap $OutName
            $ep.Collapse()
            Start-Sleep -Milliseconds 200
            return $true
        } catch {
            Write-Host "  !! Combo '$AutomationId' has no ExpandCollapsePattern" -ForegroundColor Yellow
            return $false
        }
    }

    # Fallback: probe combos by item name, but only inside the active
    # PadPageView so the Preset and Assigned-Device combos in the slot
    # header don't fire.
    function Capture-PadPageDropdownByItemName {
        param([string]$ProbeName, [string]$OutName)
        $padPage = Find-UIA -Aid "PadPageView"
        if (-not $padPage) {
            Write-Host "  !! PadPageView not found for $OutName" -ForegroundColor Yellow
            return $false
        }
        $combos = $padPage.FindAll(
            [System.Windows.Automation.TreeScope]::Descendants,
            (New-Object System.Windows.Automation.PropertyCondition(
                [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
                [System.Windows.Automation.ControlType]::ComboBox)))
        foreach ($cb in $combos) {
            $aid = $cb.Current.AutomationId
            if ($aid -in @("AssignedDevicesCombo","ProfileCombo","PresetCombo","DeviceCombo")) { continue }
            try {
                $ep = $cb.GetCurrentPattern([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
                $ep.Expand()
                Start-Sleep -Milliseconds 500
                $hit = Find-UIA -Parent $cb -Name $ProbeName
                if ($hit) {
                    Cap $OutName
                    $ep.Collapse()
                    Start-Sleep -Milliseconds 200
                    return $true
                }
                $ep.Collapse()
                Start-Sleep -Milliseconds 100
            } catch { }
        }
        Write-Host "  !! No PadPage combo with item '$ProbeName' found for $OutName" -ForegroundColor Yellow
        return $false
    }

    Write-Host "[8a] Sticks: deadzone shape dropdown"
    Capture-DropdownByAutomationId -AutomationId "DeadZoneShapeCombo" -OutName "pad-sticks-deadzone-dropdown" | Out-Null

    Write-Host "[8b] Sticks: sensitivity curve dropdown"
    Capture-DropdownByAutomationId -AutomationId "SensitivityXCombo" -OutName "pad-sticks-sensitivity-dropdown" | Out-Null

    # 9. Triggers
    Write-Host "[9/13] Triggers"
    Tab "Triggers"; Cap "pad-triggers"

    # 9a. Triggers sensitivity dropdown
    Write-Host "[9a] Triggers: sensitivity curve dropdown"
    Capture-DropdownByAutomationId -AutomationId "TriggerPresetCombo" -OutName "pad-triggers-sensitivity-dropdown" | Out-Null

    # 10. Force Feedback
    Write-Host "[10/N] Force Feedback"
    Tab "Force Feedback"; Cap "pad-forcefeedback"

    # 11. Impulse Triggers (3.2 — visible on slots with trigger-motor pads)
    Write-Host "[11/N] Impulse Triggers"
    if (Tab "Impulse Triggers") { Cap "pad-impulse-triggers" } else { Write-Host "  Impulse Triggers tab hidden, skipping" -ForegroundColor Yellow }

    # 12. Adaptive Triggers (visible when a DualSense is assigned as source)
    Write-Host "[12/N] Adaptive Triggers"
    if (Tab "Adaptive Triggers") { Cap "pad-adaptive-triggers" } else { Write-Host "  Adaptive Triggers tab hidden on slot 1, skipping" -ForegroundColor Yellow }

    # 13. Lighting (visible when a DS4 or DualSense is assigned as source)
    Write-Host "[13/N] Lighting"
    if (Tab "Lighting") { Cap "pad-lighting" } else { Write-Host "  Lighting tab hidden on slot 1, skipping" -ForegroundColor Yellow }

    # 14. Gyro (visible on slots with a motion-capable pad)
    Write-Host "[14/N] Gyro"
    if (Tab "Gyro") { Cap "pad-gyro" } else { Write-Host "  Gyro tab hidden, skipping" -ForegroundColor Yellow }

    # 15. Touchpad (visible on slots whose source exposes a touchpad surface:
    # DualSense / DualSense Edge / DS4, Web Controller in touchpad mode, the
    # on-screen Touchpad Overlay, or a Windows Precision Touchpad).
    Write-Host "[15/N] Touchpad"
    if (Tab "Touchpad") { Cap "pad-touchpad" } else { Write-Host "  Touchpad tab hidden, skipping" -ForegroundColor Yellow }

} else {
    Write-Host "  !! No controller slot found -- create one in PadForge first" -ForegroundColor Red
}

# Walk through ALL slots and capture their Controller-tab view, so we get
# slot-type-specific screenshots (PlayStation, Extended/HIDMaestro, KBM, MIDI).
# Cards are children of SlotsItemsControl; click the Nth child for slot N.
function Cap-SlotControllerView {
    param([int]$SlotNumber, [string]$OutName)
    Nav "Dashboard"; Start-Sleep -Milliseconds 400
    $slots = Find-UIA -Aid "SlotsItemsControl"
    if (-not $slots) { Write-Host "  !! SlotsItemsControl missing" -ForegroundColor Red; return }
    $children = $slots.FindAll($TC, [System.Windows.Automation.Condition]::TrueCondition)
    $idx = $SlotNumber - 1
    if ($children.Count -le $idx) {
        Write-Host "  !! Only $($children.Count) slot cards (need slot $SlotNumber)" -ForegroundColor Yellow; return
    }
    Click-El $children[$idx] -Label "Slot $SlotNumber card" -Delay 1500 | Out-Null
    # Click the Controller tab to land on the type-specific config view.
    # The first tab has empty Name; find it by AutomationId="TabController".
    $ctrlTab = Find-UIA -Aid "TabController" -CT ([System.Windows.Automation.ControlType]::RadioButton)
    if ($ctrlTab) {
        Click-El $ctrlTab -Label "Tab:Controller (slot $SlotNumber)" -Delay 1000 | Out-Null
    } else {
        Write-Host "  !! TabController AutomationId missing for slot $SlotNumber" -ForegroundColor Yellow
    }
    Start-Sleep -Milliseconds 600
    Cap $OutName
}

Write-Host "[+] Slot-type-specific captures"
# Slot indexes assume the active PadForge.xml lays out slots as:
# 1: Xbox, 2: Xbox, 3: PlayStation, 4: Extended, 5: KBM, 6: MIDI.
Cap-SlotControllerView -SlotNumber 3 -OutName "pad-playstation-configbar"

# PlayStation-only tabs (Adaptive Triggers + Lighting). The PlayStation
# slot is still selected from the configbar capture above; just navigate
# to each tab and snap.
# AT/Lighting captures live in the slot-1 sequence above where a DualSense
# source makes those tabs visible. The slot-3 (PS) flow only needs the
# Controller-view configbar capture above.

Cap-SlotControllerView -SlotNumber 4 -OutName "pad-extended-configbar"
Cap-SlotControllerView -SlotNumber 5 -OutName "pad-kbm-preview"
Cap-SlotControllerView -SlotNumber 6 -OutName "pad-midi-configbar"

# 11. Settings (with sub-tab variants)
Write-Host "[11/N] Settings"
Nav "Settings"; Cap "settings"
# Settings has sub-sections accessible by scrolling — capture HidHide and Drivers
# by using Find-UIA on the section headers + scroll into view if needed.
$hidhideHeader = Find-UIA -Name "HidHide"
if ($hidhideHeader) {
    try { $hidhideHeader.GetCurrentPattern([System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView() } catch {}
    Start-Sleep -Milliseconds 500
    Cap "settings-hidhide"
}
$driversHeader = Find-UIA -Name "Drivers"
if ($driversHeader) {
    try { $driversHeader.GetCurrentPattern([System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView() } catch {}
    Start-Sleep -Milliseconds 500
    Cap "settings-drivers"
}

# 12. About
Write-Host "[12/N] About"
Nav "About"; Cap "about"

# 13. Add Controller popup
Write-Host "[13/N] Add Controller popup"
Nav "Dashboard"; Start-Sleep -Milliseconds 500
$addEl = Find-UIA -Name "Add Controller"
if ($addEl) {
    Click-El $addEl -Label "Add Controller" -Delay 800
    Cap "add-controller-popup"
    [System.Windows.Forms.SendKeys]::SendWait("{ESC}")
    Start-Sleep -Milliseconds 300
} else { Write-Host "  !! 'Add Controller' not found" -ForegroundColor Yellow }

# --- Cleanup ------------------------------------------------------------------
[Win32]::SetWindowPos($hwnd, [Win32]::NOTOPMOST, 0, 0, 0, 0, 0x0003) | Out-Null

# Restore the touchpad overlay we hid (only — see top-of-script comment)
foreach ($h in $script:hiddenHwnds) {
    [Win32]::ShowWindow($h, 5) | Out-Null  # SW_SHOW
}

Write-Host ""
Write-Host "=== DONE ===" -ForegroundColor Cyan
Write-Host "Screenshots in: $OutputDir"
Write-Host ""
Get-ChildItem "$OutputDir\*.png" | Sort-Object Name | ForEach-Object {
    Write-Host ("  {0} ({1}KB)" -f $_.Name, [math]::Round($_.Length / 1024))
}

# --- Web controller (Edge headless) ----------------------------------------
# Capture web-landing.png and web-controller.png by launching Edge headless
# against PadForge's embedded WebSocket server. PadForge must have
# EnableWebController=true and the server listening on the configured port.
Write-Host ""
Write-Host "[+] Web controller (Edge headless)"

$xml = Join-Path "C:\PadForge" "PadForge.xml"
$webEnabled = $false
$webPort = 8080
if (Test-Path $xml) {
    $content = Get-Content $xml -Raw
    if ($content -match "<EnableWebController>(true|false)</EnableWebController>") { $webEnabled = ($matches[1] -eq "true") }
    if ($content -match "<WebControllerPort>(\d+)</WebControllerPort>") { $webPort = [int]$matches[1] }
}

if (-not $webEnabled) {
    Write-Host "  !! EnableWebController is false; skipping web captures (set it true in PadForge.xml + restart)" -ForegroundColor Yellow
} else {
    $edge = $null
    foreach ($p in @(
        "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
    )) { if (Test-Path $p) { $edge = $p; break } }

    if (-not $edge) {
        Write-Host "  !! msedge.exe not found; skipping web captures" -ForegroundColor Yellow
    } else {
        $landing = Join-Path $script:OutputDir "web-landing.png"
        $controller = Join-Path $script:OutputDir "web-controller.png"
        Write-Host "  Edge headless -> http://localhost:$webPort/"
        & $edge --headless --disable-gpu --hide-scrollbars `
            --window-size=1280,720 `
            --screenshot="$landing" `
            "http://localhost:$webPort/" 2>$null | Out-Null
        Start-Sleep -Seconds 2
        Write-Host "  Edge headless -> http://localhost:$webPort/controller.html?layout=xbox360"
        & $edge --headless --disable-gpu --hide-scrollbars `
            --window-size=1280,720 `
            --screenshot="$controller" `
            "http://localhost:$webPort/controller.html?layout=xbox360" 2>$null | Out-Null
        Start-Sleep -Seconds 2

        if (Test-Path $landing)    { Write-Host "  >> web-landing.png    ($([math]::Round((Get-Item $landing).Length/1024))KB)" -ForegroundColor Green }
        if (Test-Path $controller) { Write-Host "  >> web-controller.png ($([math]::Round((Get-Item $controller).Length/1024))KB)" -ForegroundColor Green }
    }
}
