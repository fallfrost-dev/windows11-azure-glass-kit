param(
  [int]$RightColumnLogicalX = 1218,
  [int]$LeftDrawerLogicalX = 20,
  [int]$TopLogicalY = 56
)

$ErrorActionPreference = "Stop"
$rmExe = @("C:\Program Files\Rainmeter\Rainmeter.exe", "C:\Program Files (x86)\Rainmeter\Rainmeter.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $rmExe) { throw "Rainmeter not found. Install Rainmeter 4.5+ from https://www.rainmeter.net/" }

$iniPath = "$env:APPDATA\Rainmeter\Rainmeter.ini"
if (-not (Test-Path $iniPath)) { throw "Rainmeter.ini not found at $iniPath. Run Rainmeter once first." }

$iniRaw = Get-Content $iniPath -Raw
$skinPath = if ($iniRaw -match '(?m)^SkinPath=(.+)$') { $matches[1].Trim().TrimEnd('\') } else { "$env:USERPROFILE\Documents\Rainmeter\Skins" }
$dest = Join-Path $skinPath "GlassSuite"
$src = Join-Path $PSScriptRoot "..\rainmeter\GlassSuite"

Write-Host "Installing GlassSuite templates to: $dest"
Stop-Process -Name "Rainmeter" -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1

# Remove any crashing cached Rainmeter 5.0.3 updater
$updDir = "$env:APPDATA\Rainmeter\Updates"
if (Test-Path $updDir) {
  Get-ChildItem $updDir -Filter "Rainmeter-*.exe" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}

# Copy templates and convert INI/INC UTF-8 -> UTF-16 LE BOM (required for Vietnamese!)
Get-ChildItem $src -Recurse -File | ForEach-Object {
  $rel = $_.FullName.Substring($src.Length).TrimStart('\')
  $target = Join-Path $dest $rel
  New-Item -ItemType Directory -Path (Split-Path $target -Parent) -Force | Out-Null
  if ($_.Extension -in ".ini", ".inc") {
    $text = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8)
    $text = $text.Replace("%USERPROFILE%", $env:USERPROFILE)
    [System.IO.File]::WriteAllText($target, $text, [System.Text.Encoding]::Unicode)
  } else {
    Copy-Item $_.FullName $target -Force
  }
}

Copy-Item $iniPath "$iniPath.bak" -Force
$ini = [System.IO.File]::ReadAllText($iniPath, [System.Text.Encoding]::Unicode)

# Disable auto-update to avoid the Rainmeter 5.0.3 ntdll.dll crash loop
if ($ini -match '(?m)^DisableAutoUpdate=') {
  $ini = $ini -replace '(?m)^DisableAutoUpdate=.*', 'DisableAutoUpdate=1'
} else {
  $ini = $ini -replace '(?m)^(\[Rainmeter\]\r?\n)', "`$1DisableAutoUpdate=1`r`n"
}

$ini = [regex]::Replace($ini, '(?ms)^\[GlassSuite\\[^\]]+\].*?(?=^\[|\z)', '')

$block = @"

[GlassSuite\Clock]
Active=1
WindowX=$RightColumnLogicalX
WindowY=$TopLogicalY
ClickThrough=0
Draggable=0
SnapEdges=1
KeepOnScreen=1
AlwaysOnTop=-2
SavePosition=1
FadeDuration=150

[GlassSuite\System]
Active=1
WindowX=$RightColumnLogicalX
WindowY=$($TopLogicalY + 158)
ClickThrough=0
Draggable=0
SnapEdges=1
KeepOnScreen=1
AlwaysOnTop=-2
SavePosition=1
FadeDuration=150

[GlassSuite\Weather]
Active=1
WindowX=$RightColumnLogicalX
WindowY=$($TopLogicalY + 364)
ClickThrough=0
Draggable=0
SnapEdges=1
KeepOnScreen=1
AlwaysOnTop=-2
SavePosition=1
FadeDuration=150

[GlassSuite\QuickLinks]
Active=1
WindowX=$RightColumnLogicalX
WindowY=$($TopLogicalY + 504)
ClickThrough=0
Draggable=0
SnapEdges=1
KeepOnScreen=1
AlwaysOnTop=-2
SavePosition=1
FadeDuration=150

[GlassSuite\AppDrawer]
Active=1
WindowX=$LeftDrawerLogicalX
WindowY=$TopLogicalY
ClickThrough=0
Draggable=0
SnapEdges=1
KeepOnScreen=1
AlwaysOnTop=-2
SavePosition=1
FadeDuration=150
"@

$ini = $ini.TrimEnd() + "`r`n" + $block + "`r`n"
[System.IO.File]::WriteAllText($iniPath, $ini, [System.Text.Encoding]::Unicode)

# Ensure Rainmeter.lnk is enabled in Windows StartupApproved
$sfKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"
if ((Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\Rainmeter.lnk") -and (Test-Path $sfKey)) {
  Set-ItemProperty -Path $sfKey -Name "Rainmeter.lnk" -Value ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary
}

Start-Process explorer.exe -ArgumentList "`"$rmExe`""
Write-Host "GlassSuite deployed & Rainmeter launched!"
