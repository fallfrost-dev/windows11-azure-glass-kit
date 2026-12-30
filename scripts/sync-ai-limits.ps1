# Sync Antigravity quota usage to Smooth's ai.sources JSON file.
# Uses ONLY the officially documented `agy.exe usage --json` subcommand (no secrets, no auth.json).

$ErrorActionPreference = "SilentlyContinue"
$outDir = "$env:LOCALAPPDATA\Smooth"
$outFile = "$outDir\ai-limits.json"
$tmpFile = "$outDir\ai-limits.tmp"
$agyExe = "$env:LOCALAPPDATA\agy\bin\agy.exe"

$accounts = @()

function To-UnixSeconds($value) {
  if ($null -eq $value -or "$value" -eq "") { return 0 }
  if ($value -is [int] -or $value -is [long] -or $value -is [double]) {
    $n = [double]$value
    if ($n -gt 1e11) { return [long][math]::Floor($n / 1000.0) }
    return [long][math]::Floor($n)
  }
  try {
    return [DateTimeOffset]::Parse("$value").ToUnixTimeSeconds()
  } catch {
    return 0
  }
}

if (Test-Path $agyExe) {
  try {
    $raw = & $agyExe usage --json 2>$null
    if ($raw) {
      $j = ($raw -join "`n") | ConvertFrom-Json
      $groups = $j.command.data.groups
      $nowUnix = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
      foreach ($g in $groups) {
        $shortName = switch -Wildcard ($g.name) {
          "Gemini*" { "Antigravity - Gemini" }
          "Claude*" { "Antigravity - Claude/GPT" }
          default   { "Antigravity - $($g.name)" }
        }
        $wins = @()
        foreach ($b in $g.buckets) {
          if ($null -eq $b.remaining_fraction) { continue }
          $used = [math]::Round((1.0 - [double]$b.remaining_fraction) * 100.0, 1)
          $mins = switch ($b.window) {
            "5h"     { 300 }
            "weekly" { 10080 }
            default  { 0 }
          }
          $wins += [ordered]@{
            label = ""
            used = [math]::Max(0.0, [math]::Min(100.0, $used))
            of = 100
            resets_at = To-UnixSeconds $b.reset_time
            minutes = $mins
          }
        }
        if ($wins.Count -gt 0) {
          $wins = $wins | Sort-Object { $_.minutes }
          $accounts += [ordered]@{
            name = $shortName
            windows = @($wins)
            seen = $nowUnix
          }
        }
      }
    }
  } catch {}
}

if ($accounts.Count -gt 0) {
  $payload = [ordered]@{ accounts = $accounts } | ConvertTo-Json -Depth 6
  New-Item -ItemType Directory -Path $outDir -Force | Out-Null
  [System.IO.File]::WriteAllText($tmpFile, $payload, (New-Object System.Text.UTF8Encoding $false))
  Move-Item -Path $tmpFile -Destination $outFile -Force
}
