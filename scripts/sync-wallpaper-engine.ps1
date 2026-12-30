param(
  [string]$WeConfigPath = "C:\Program Files (x86)\Steam\steamapps\common\wallpaper_engine\config.json",
  [switch]$RestartSmooth
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $WeConfigPath)) { throw "Wallpaper Engine config not found: $WeConfigPath" }

$j = Get-Content $WeConfigPath -Raw | ConvertFrom-Json
$uk = $j.PSObject.Properties | Where-Object { $_.Name -notmatch "^\?" } | Select-Object -First 1
$sel = $uk.Value.general.wallpaperconfig.selectedwallpapers.Monitor0.file
if (-not $sel) { throw "No active Monitor0 wallpaper found in Wallpaper Engine config." }

$sceneDir = Split-Path $sel -Parent
$preview = Get-ChildItem $sceneDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "^preview\.(gif|jpg|jpeg|png)$" } | Select-Object -First 1
if (-not $preview) { throw "No preview image found in $sceneDir" }

$outDir = "$env:LOCALAPPDATA\Smooth\we-sync"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null
$outJpg = "$outDir\we-active.jpg"

Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile($preview.FullName)
$img.Save($outJpg, [System.Drawing.Imaging.ImageFormat]::Jpeg)
$img.Dispose()

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WP {
  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@
[WP]::SystemParametersInfo(20, 0, $outJpg, 3) | Out-Null
Write-Host "Synced Windows wallpaper from $($preview.FullName) -> $outJpg"

if ($RestartSmooth) {
  $inst = "$env:LOCALAPPDATA\Programs\Smooth\smooth.exe"
  if (Test-Path $inst) {
    Start-Process -FilePath $inst -ArgumentList "--quit" -Wait
    Start-Sleep -Seconds 2
    Stop-Process -Name "smooth" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    Start-Process explorer.exe -ArgumentList "`"$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Smooth.lnk`""
    Write-Host "Restarted Smooth to reload wallpaper colors."
  }
}
