param(
  [string]$WorkDir = "$env:USERPROFILE\.cache\smooth-azure-glass",
  [string]$Tag = "v0.6.0",
  [string]$PatchPath = "$PSScriptRoot\..\smooth\smooth-v0.6.0-azure-glass.patch",
  [switch]$Deploy
)

$ErrorActionPreference = "Stop"
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) { throw "Rust/cargo not found. Install from https://rustup.rs first." }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git not found." }
if (-not (Test-Path $PatchPath)) { throw "Patch not found: $PatchPath" }

if (Test-Path $WorkDir) {
  Write-Host "Reusing $WorkDir (resetting to $Tag)..."
  git -C $WorkDir checkout -- .
  git -C $WorkDir fetch --depth 1 origin tag $Tag
  git -C $WorkDir checkout $Tag
} else {
  git clone --depth 1 --branch $Tag https://github.com/fursonek/smooth.git $WorkDir
}

git -C $WorkDir apply --check $PatchPath
git -C $WorkDir apply $PatchPath

Push-Location $WorkDir
cargo build --release
Pop-Location

$built = Join-Path $WorkDir "target\release\smooth.exe"
if (-not (Test-Path $built)) { throw "Built exe missing: $built" }
Write-Host "Built OK: $built ($((Get-Item $built).Length) bytes)"

if ($Deploy) {
  $instDir = "$env:LOCALAPPDATA\Programs\Smooth"
  $inst = "$instDir\smooth.exe"
  $bak = "$instDir\smooth.exe.orig-$Tag.bak"
  New-Item -ItemType Directory -Path $instDir -Force | Out-Null

  if ((Test-Path $inst) -and -not (Test-Path $bak)) {
    Copy-Item $inst $bak -Force
    Write-Host "Backed up original to $bak"
  }
  if (Test-Path $inst) {
    Start-Process -FilePath $inst -ArgumentList "--quit" -Wait -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Stop-Process -Name "smooth" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
  }

  Copy-Item $built $inst -Force
  $lnk = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Smooth.lnk"
  if (Test-Path $lnk) { Start-Process explorer.exe -ArgumentList "`"$lnk`"" } else { Start-Process explorer.exe -ArgumentList "`"$inst`"" }
  Write-Host "Smooth deployed & launched via explorer.exe. Wait 4-5s for wallpaper glass to load."
}
