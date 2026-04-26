<#
.SYNOPSIS
    Captures screenshots of every PadForge page for the GitHub wiki.
.DESCRIPTION
    Uses UI Automation to reliably navigate PadForge's interface regardless of
    window size, DPI, or sidebar state. Produces one PNG per page/tab.
.NOTES
    - PadForge must be running with at least one controller slot and one macro defined.
    - Run from any PowerShell prompt (no elevation required).
    - For the best macro screenshot, create at least one macro with a few actions.
#>

param(
    [string]$OutputDir = "C:\Users\sonic\OneDrive\Documents\GitHub\PadForge.wiki\images"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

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
        ShowWindow(hwnd, 9);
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

# Click tab (RadioButton by name) -- search under PadPageView first, retry with delay
function Tab {
    param([string]$Name)
    # Try to find under PadPageView for precision
    $padPage = Find-UIA -Aid "PadPageView"
    $searchIn = if ($padPage) { $padPage } else { $script:uiaWin }
    $el = Find-UIA -Parent $searchIn -Name $Name -CT ([System.Windows.Automation.ControlType]::RadioButton)
    if (-not $el) {
        # Retry after a brief wait (page may still be loading)
        Start-Sleep -Milliseconds 500
        $padPage = Find-UIA -Aid "PadPageView"
        $searchIn = if ($padPage) { $padPage } else { $script:uiaWin }
        $el = Find-UIA -Parent $searchIn -Name $Name -CT ([System.Windows.Automation.ControlType]::RadioButton)
    }
    if (-not $el) { $el = Find-UIA -Name $Name }
    if ($el) { return (Click-El $el -Label "Tab:$Name") }
    Write-Host "  !! Tab '$Name' not found" -ForegroundColor Yellow
    return $false
}

# --- Setup --------------------------------------------------------------------
if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }

$proc = Get-Process PadForge -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Error "PadForge is not running! Start PadForge first."; exit 1 }

$hwnd = $proc.MainWindowHandle
Write-Host "PadForge PID=$($proc.Id) HWND=$hwnd"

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
    # ViewModeToggle is in HelixToolkit's 3D airspace and not addressable by UIA
    # AutomationId. The known-good calibration from prior sessions is
    # `PadPageView.X + 52, .Y + 124` at 200% DPI. Scale linearly off that.
    Write-Host "[5/13] Controller (2D view)"
    $padPage2 = Find-UIA -Aid "PadPageView"
    if ($padPage2) {
        $ppRect = $padPage2.Current.BoundingRectangle
        $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
        $dpiScale = $g.DpiX / 96.0
        $g.Dispose()
        # Offsets in DIPs (1.0x scale). 52/124 px at 200% DPI == 26/62 DIPs.
        $toggleX = [int]($ppRect.X + 26 * $dpiScale)
        $toggleY = [int]($ppRect.Y + 62 * $dpiScale)
        Write-Host "  Clicking 2D toggle at ($toggleX, $toggleY) [PadPageView+(26,62) DIPs * scale=$dpiScale]"
        [Win32]::ForceFG($script:hwnd)
        Start-Sleep -Milliseconds 100
        [Win32]::ClickAt($toggleX, $toggleY)
        Start-Sleep -Milliseconds 1000
        Cap "pad-controller-2d"
        # Click again to go back to 3D so the rest of the captures show 3D
        Start-Sleep -Milliseconds 200
        [Win32]::ClickAt($toggleX, $toggleY)
        Start-Sleep -Milliseconds 500
    } else {
        Write-Host "  !! PadPageView not found, skipping 2D" -ForegroundColor Yellow
    }

    # 6. Macros -- click into first macro + first action
    Write-Host "[6/13] Macros"
    if (Tab "Macros") {
        Start-Sleep -Milliseconds 500
        # Find ListBoxes -- first one with items is the macro list
        $lists = Find-AllUIA -CT ([System.Windows.Automation.ControlType]::List)
        $macroClicked = $false
        foreach ($list in $lists) {
            $liCond = New-Object System.Windows.Automation.PropertyCondition(
                [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
                [System.Windows.Automation.ControlType]::ListItem)
            $items = $list.FindAll($TC, $liCond)
            if ($items.Count -gt 0) {
                Click-El $items[0] -Label "Macro: $($items[0].Current.Name)"
                $macroClicked = $true
                Start-Sleep -Milliseconds 600

                # Try clicking first action in a second ListBox (action list)
                $lists2 = Find-AllUIA -CT ([System.Windows.Automation.ControlType]::List)
                foreach ($l2 in $lists2) {
                    if ([System.Windows.Automation.Automation]::Compare($l2, $list)) { continue }
                    $acts = $l2.FindAll($TC, $liCond)
                    if ($acts.Count -gt 0) {
                        Click-El $acts[0] -Label "Action: $($acts[0].Current.Name)" -Delay 400
                    }
                    break
                }
                break
            }
        }
        if (-not $macroClicked) { Write-Host "  !! No macros to select -- add one for a better screenshot" -ForegroundColor Yellow }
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
    function Capture-DropdownByItemName {
        param([string]$ProbeName, [string]$OutName)
        $combos = Find-AllUIA -CT ([System.Windows.Automation.ControlType]::ComboBox)
        foreach ($cb in $combos) {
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
        Write-Host "  !! No combo with item '$ProbeName' found for $OutName" -ForegroundColor Yellow
        return $false
    }

    Write-Host "[8a] Sticks: deadzone shape dropdown"
    Capture-DropdownByItemName -ProbeName "Scaled Radial" -OutName "pad-sticks-deadzone-dropdown" | Out-Null

    Write-Host "[8b] Sticks: sensitivity curve dropdown"
    Capture-DropdownByItemName -ProbeName "S-Curve" -OutName "pad-sticks-sensitivity-dropdown" | Out-Null

    # 9. Triggers
    Write-Host "[9/13] Triggers"
    Tab "Triggers"; Cap "pad-triggers"

    # 9a. Triggers sensitivity dropdown
    Write-Host "[9a] Triggers: sensitivity curve dropdown"
    Capture-DropdownByItemName -ProbeName "Aggressive" -OutName "pad-triggers-sensitivity-dropdown" | Out-Null

    # 10. Force Feedback
    Write-Host "[10/N] Force Feedback"
    Tab "Force Feedback"; Cap "pad-forcefeedback"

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
    # Click the Controller tab to land on the type-specific config view
    Tab "Controller"; Start-Sleep -Milliseconds 600
    Cap $OutName
}

Write-Host "[+] Slot-type-specific captures"
Cap-SlotControllerView -SlotNumber 2 -OutName "pad-playstation-configbar"
Cap-SlotControllerView -SlotNumber 3 -OutName "pad-extended-configbar"
Cap-SlotControllerView -SlotNumber 4 -OutName "pad-kbm-preview"
Cap-SlotControllerView -SlotNumber 5 -OutName "pad-midi-configbar"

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
