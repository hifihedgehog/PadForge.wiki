<#
.SYNOPSIS
    Converts wiki PNG screenshots to JPG for PadForge/screenshots and padforge.org/assets.
.DESCRIPTION
    The wiki captures full-fidelity PNGs. The README and website want compact JPGs with
    different naming conventions:
      wiki/images/dashboard.png         -> PadForge/screenshots/dashboard.jpg
                                          padforge.org/assets/screenshot-dashboard.jpg
      wiki/images/pad-controller-3d.png -> PadForge/screenshots/controller.jpg
                                          padforge.org/assets/screenshot-controller.jpg
      wiki/images/pad-extended-configbar.png -> PadForge/screenshots/extended.jpg
                                                padforge.org/assets/screenshot-extended.jpg
      ... etc.

    Skips icon.png and logo.png (used as-is).
#>

param(
    [string]$WikiImageDir   = "C:\Users\sonic\OneDrive\Documents\GitHub\PadForge.wiki\images",
    [string]$ScreenshotsDir = "C:\Users\sonic\OneDrive\Documents\GitHub\PadForge\screenshots",
    [string]$WebsiteAssetsDir = "C:\Users\sonic\OneDrive\Documents\GitHub\padforge.org\assets",
    [int]$Quality = 80
)

Add-Type -AssemblyName System.Drawing

# Map wiki PNG name -> short JPG name (used in PadForge/screenshots).
# Website uses "screenshot-{short}" with a few exceptions.
$nameMap = @{
    "dashboard.png"                  = "dashboard"
    "profiles.png"                   = "profiles"
    "devices.png"                    = "devices"
    "settings.png"                   = "settings"
    "settings-hidhide.png"           = "settings-hidhide"
    "settings-drivers.png"           = "settings-drivers"
    "about.png"                      = "about"
    "add-controller-popup.png"       = "add-controller-popup"
    "web-controller.png"             = "web-controller"
    "web-landing.png"                = "web-landing"
    "pad-controller-3d.png"          = "controller"
    "pad-controller-2d.png"          = "controller-2d"
    "pad-mappings.png"               = "mappings"
    "pad-sticks.png"                 = "sticks"
    "pad-sticks-deadzone-dropdown.png" = "sticks-deadzone-dropdown"
    "pad-sticks-sensitivity-dropdown.png" = "sticks-sensitivity-dropdown"
    "pad-triggers.png"               = "triggers"
    "pad-triggers-sensitivity-dropdown.png" = "triggers-sensitivity-dropdown"
    "pad-forcefeedback.png"          = "force-feedback"
    "pad-macros.png"                 = "macros"
    "pad-kbm-preview.png"            = "kbm-preview"
    "pad-extended-configbar.png"     = "extended"
    "pad-midi-configbar.png"         = "midi"
    "pad-playstation-configbar.png"  = "playstation"
    "pad-adaptive-triggers.png"      = "adaptive-triggers"
    "pad-lighting.png"               = "lighting"
    "pad-gyro.png"                   = "gyro"
    "pad-impulse-triggers.png"       = "impulse-triggers"
    "pad-shift-layers.png"           = "shift-layers"
    "pad-touchpad.png"               = "touchpad"
}

# Encoder + quality params
$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() |
    Where-Object { $_.MimeType -eq "image/jpeg" } | Select-Object -First 1
$encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
$encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter(
    [System.Drawing.Imaging.Encoder]::Quality, [long]$Quality)

function Convert-One {
    param([string]$SourcePng, [string]$ShortName)
    $img = [System.Drawing.Image]::FromFile($SourcePng)
    try {
        # PadForge/screenshots/{short}.jpg
        $dest1 = Join-Path $ScreenshotsDir "$ShortName.jpg"
        $img.Save($dest1, $jpegCodec, $encParams)
        $kb1 = [math]::Round((Get-Item $dest1).Length / 1024)
        Write-Host ("  -> {0} ({1}KB)" -f $dest1, $kb1) -ForegroundColor Green

        # padforge.org/assets/screenshot-{short}.jpg
        $dest2 = Join-Path $WebsiteAssetsDir "screenshot-$ShortName.jpg"
        $img.Save($dest2, $jpegCodec, $encParams)
        $kb2 = [math]::Round((Get-Item $dest2).Length / 1024)
        Write-Host ("  -> {0} ({1}KB)" -f $dest2, $kb2) -ForegroundColor Green
    } finally {
        $img.Dispose()
    }
}

if (-not (Test-Path $ScreenshotsDir))   { New-Item -ItemType Directory -Path $ScreenshotsDir | Out-Null }
if (-not (Test-Path $WebsiteAssetsDir)) { New-Item -ItemType Directory -Path $WebsiteAssetsDir | Out-Null }

Write-Host "Converting wiki PNGs -> JPGs (quality=$Quality)" -ForegroundColor Cyan
Write-Host "  ScreenshotsDir : $ScreenshotsDir"
Write-Host "  WebsiteAssets  : $WebsiteAssetsDir"
Write-Host ""

foreach ($entry in $nameMap.GetEnumerator() | Sort-Object Name) {
    $src = Join-Path $WikiImageDir $entry.Key
    if (-not (Test-Path $src)) {
        Write-Host "  SKIP (missing): $($entry.Key)" -ForegroundColor Yellow
        continue
    }
    Write-Host "$($entry.Key) -> $($entry.Value)"
    Convert-One -SourcePng $src -ShortName $entry.Value
}

Write-Host ""
Write-Host "=== DONE ===" -ForegroundColor Cyan
