# Real-World Windows 11 Gotchas & Lessons Learned

Every single item below was hit live on Windows 11 (Build 26300, 1920x1080 @ 125% DPI).

## 1. Launching Smooth / Rainmeter / PixelPerch from an agent shell kills them on exit
- Starting GUI apps directly via `Start-Process` inside an ephemeral terminal command can kill them when the command job exits — leaving `Shell_TrayWnd` **hidden**.
- **Fix:** Always launch detached via Explorer:
  ```powershell
  Start-Process explorer.exe -ArgumentList '"<full-path-to-exe-or-lnk>"'
  ```
- **Emergency taskbar restore:** `& "$env:LOCALAPPDATA\Programs\Smooth\smooth.exe" --restore`.

## 2. Smooth `glass = "live"` turns pitch-black over Wallpaper Engine
- DWM's `HostBackdropBrush` may fail to sample over `wallpaper64.exe`, turning every pill solid black even with `EnableTransparency = 1`.
- **Fix:** Use `glass = "wallpaper"` in `%LOCALAPPDATA%\Smooth\config.toml` and mirror the active Wallpaper Engine preview image as Windows wallpaper.

## 3. Smooth's `tint` floor is `0.3` AND `shadow_pixels` paints black INSIDE pills
- Stock Smooth clamps `tint` to `0.3..=0.95` and adds `+0.06` black on the bottom gradient stop.
- Worse: `shadow_pixels()` draws ~70% black alpha *behind the glass inside each pill* (`d <= 0.0`).
- **Fix (in our patch):** Allow `0.0..=0.95`, remove the hidden `+0.06` floor at `tint <= 0.01`, and multiply shadow alpha by `outside = if d <= 0.0 { 0.0 } else { (d / 1.5).clamp(0.0, 1.0) }`.

## 4. Keep taskbar crystal clear, popups translucent frosted (NOT fully clear!)
- Making popups 100% transparent lets bright wallpapers and Rainmeter widgets bleed straight behind small text and strains eyes.
- **Fix (in our patch):** `apply_panel_frost()` in `surface.rs` keeps `What::Island(_)` at `tint = 0.0` while giving all popups/sheets/menus deep-azure translucent frosted glass (`top.a = 0.60`, `bot.a = 0.68`, `backdrop_opacity = 0.55`).
- Avoid harsh 4-directional dark text outlines (`sb_ring`) — they make small UI text look blurry/doubled. Use a single crisp `1px` drop shadow instead.

## 5. First frame after Smooth restart looks dark for ~1 second
- Wait `4–5 s` after relaunching Smooth before capturing or judging visually (async wallpaper upload).

## 6. Smooth springs disabled when Windows `ClientAreaAnimation` is off
- Check `UISettings.AnimationsEnabled`. If `False`, set `SPI_SETCLIENTAREAANIMATION` (`0x1043`, value `1`) + `MinAnimate = "1"`.

## 7. Auto-updaters silently overwrite custom builds & can crash Rainmeter!
- **PixelPerch:** Left enabled, PixelPerch's updater downloaded upstream and overwrote the custom `pixelperch.exe` **4 seconds after testing**, wiping out the `Động` (`Live`) tab! Always set `[general] updates = false` in `PixelPerch\data\config.toml`.
- **Smooth:** Always set `[general] updates = false` in `Smooth\config.toml`.
- **Rainmeter:** Auto-downloaded `Updates\Rainmeter-5.0.3.exe` crashed inside `ntdll.dll` (`0xc0000005` / `0xc000041d`) at logon, killing Rainmeter! Delete `%APPDATA%\Rainmeter\Updates\Rainmeter-*.exe` and set `DisableAutoUpdate=1` under `[Rainmeter]` in `Rainmeter.ini`.

## 8. Killing `steamwebhelper.exe` alone makes Steam respawn & pop up on screen
- `steam.exe` acts as a watchdog for all 7 `steamwebhelper.exe` child processes (~827 MB RAM). Killing only `steamwebhelper.exe` makes `steam.exe` immediately respawn them and pop up the Steam window!
- **Fix (in our patch):** In `Act::EndProcesses`, when killing `steamwebhelper.exe`, terminate parent `steam.exe` PIDs **first**, then any remaining `steamwebhelper.exe` PIDs. (`wallpaper64.exe` launched with `-silent` is completely independent of `steam.exe`.)

## 9. Rainmeter encoding, DPI, autostart, RAM & weather traps
- **UTF-16 LE BOM required** for `.ini`/`.inc` (Vietnamese diacritics break in UTF-8). Keep `.lua` pure ASCII.
- **DPI scaling:** 1920x1080 @ 125% = `1536x864` logical coordinates for `!Move` / `WindowX` / `WindowY`.
- **`StartupApproved` silently blocks `Rainmeter.lnk`:** If byte 0 of `HKCU:\...\StartupApproved\StartupFolder\Rainmeter.lnk` is `3`, Windows skips launching it. Set to `[byte[]](2,0,0,0,0,0,0,0,0,0,0,0)`.
- **`MeasureRAM` `Percentual=1` bug:** Mixing `Percentual=1` with `Calc` measures on one `String` meter prints `100.0/100.0 GB`. Use a dedicated `MeasureRAMPct = MeasureRAM / MeasureRAMTotal * 100`.
- **Open-Meteo greedy regex bug:** Use `[^}]*` between JSON keys so `27.0` isn't truncated to `2`.
- **Lock widgets:** Set `Draggable=0` and `AlwaysOnTop=-2` (`OnDesktop`).

## 10. Crisp transparent 96x96 app icons
- Use `IShellItemImageFactory::GetImage` (`SIIGBF_ICONONLY | SIIGBF_BIGGERSIZEOK`) + top-down `GetDIBits` into `PixelFormat.Format32bppArgb` (implemented in `scripts/extract-icons.ps1`). For Steam games, check `IconFile=` in the Start Menu `.url` shortcut.

## 11. Silencing corner toast banners without breaking Dynamic Island
- Do **not** set `Enabled = 0` globally (that starves PixelPerch). Set **`ShowBanner = 0`** per app under `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\*`, and set `in_pill = false`, `codes = false`, `do_not_disturb = true` in Smooth's `config.toml`.

## 12. Antigravity quota sync (no secrets, no admin)
- Use the official documented `agy.exe usage --json` subcommand (never probe undocumented ports or read `auth.json`).
- `Register-ScheduledTask -AtLogOn` without `-User` can return `Access is denied` for non-admin users — use `schtasks /create /tn "SmoothAILimitsSync" /tr "wscript.exe //B //Nologo \"...\"" /sc minute /mo 2 /f` instead.
- Never use `·` literals inside UTF-8-no-BOM PowerShell 5.1 scripts (use plain ASCII `" - "` to prevent mojibake).

## 13. Windhawk uninstall leaves DLL mapped until reboot
- `uninstall.exe /S` removes the service, but `windhawk.dll` stays locked inside running apps (`chrome`, `SystemSettings`, etc.) until reboot. Clean up remaining folders and `HKLM:\SOFTWARE\Windhawk` from an elevated shell after reboot.
