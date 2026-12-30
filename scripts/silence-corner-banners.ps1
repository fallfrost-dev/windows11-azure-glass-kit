# Suppress Windows bottom-right toast banners for all registered apps
# while keeping Enabled intact so PixelPerch Dynamic Island still receives them.

$notifBase = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings"
$apps = Get-ChildItem $notifBase -ErrorAction SilentlyContinue
$count = 0
foreach ($a in $apps) {
  New-ItemProperty -Path $a.PSPath -Name "ShowBanner" -PropertyType DWord -Value 0 -Force | Out-Null
  $count++
}
Write-Host "Set ShowBanner=0 on $count Windows app notification keys."

$smoothCfg = "$env:LOCALAPPDATA\Smooth\config.toml"
if (Test-Path $smoothCfg) {
  $txt = Get-Content $smoothCfg -Raw
  $txt = $txt -replace '(?m)^in_pill\s*=\s*true', 'in_pill = false'
  $txt = $txt -replace '(?m)^codes\s*=\s*true', 'codes = false'
  $txt = $txt -replace '(?m)^do_not_disturb\s*=\s*false', 'do_not_disturb = true'
  Set-Content -Path $smoothCfg -Value $txt -NoNewline -Encoding UTF8
  Write-Host "Updated Smooth [alerts] to avoid duplicate pill notifications."
}
