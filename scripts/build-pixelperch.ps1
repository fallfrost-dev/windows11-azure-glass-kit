param(
  [string]$WorkDir = "$env:USERPROFILE\.cache\pixelperch-live-wp",
  [string]$Tag = "v1.4.1",
  [string]$PatchPath = "$PSScriptRoot\..\pixelperch\pixelperch-v1.4.1-live-wallpaper.patch",
  [string]$EngineFile = "$PSScriptRoot\..\pixelperch\engine.rs",
  [switch]$Deploy
)

$ErrorActionPreference = "Stop"
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) { throw "Rust/cargo not found. Install from https://rustup.rs first." }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git not found." }
if (-not (Test-Path $PatchPath)) { throw "Patch not found: $PatchPath" }
if (-not (Test-Path $EngineFile)) { throw "Missing file: $EngineFile" }

if (Test-Path $WorkDir) {
  Write-Host "Reusing $WorkDir (resetting to $Tag)..."
  git -C $WorkDir checkout -- .
  git -C $WorkDir fetch --depth 1 origin tag $Tag
  git -C $WorkDir checkout $Tag
} else {
  git clone --depth 1 --branch $Tag https://github.com/Rover1218/PixelPerch.git $WorkDir
}

Copy-Item $EngineFile (Join-Path $WorkDir "src\wallpaper\engine.rs") -Force
git -C $WorkDir apply --check $PatchPath
git -C $WorkDir apply $PatchPath

Push-Location $WorkDir
cargo build --release
Pop-Location

$built = Join-Path $WorkDir "target\release\pixelperch.exe"
if (-not (Test-Path $built)) { throw "Built exe missing: $built" }
Write-Host "Built OK: $built ($((Get-Item $built).Length) bytes)"

if ($Deploy) {
  $instDir = "$env:LOCALAPPDATA\Programs\PixelPerch"
  $inst = "$instDir\pixelperch.exe"
  $bak = "$instDir\pixelperch.exe.orig-$Tag.bak"
  New-Item -ItemType Directory -Path $instDir -Force | Out-Null

  if ((Test-Path $inst) -and -not (Test-Path $bak)) {
    Copy-Item $inst $bak -Force
    Write-Host "Backed up original to $bak"
  }
  Stop-Process -Name "pixelperch" -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 2
  Copy-Item $built $inst -Force

  # Ensure updates = false so PixelPerch never overwrites this custom build!
  $cfg = "$instDir\data\config.toml"
  if (Test-Path $cfg) {
    $raw = Get-Content $cfg -Raw
    if ($raw -match '(?m)^\[general\]') {
      if ($raw -match '(?m)^updates\s*=') {
        $raw = $raw -replace '(?m)^updates\s*=\s*(true|false)', 'updates = false'
      } else {
        $raw = $raw -replace '(?m)^(\[general\]\r?\n)', "`$1updates = false`r`n"
      }
    } else {
      $raw = $raw.TrimEnd() + "`r`n`r`n[general]`r`nupdates = false`r`n"
    }
    [System.IO.File]::WriteAllText($cfg, $raw, (New-Object System.Text.UTF8Encoding $false))
  }

  Start-Process explorer.exe -ArgumentList "`"$inst`""
  Write-Host "PixelPerch deployed & launched via explorer.exe (auto-update disabled)."
}
