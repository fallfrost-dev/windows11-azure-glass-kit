---
name: windows11-azure-glass-desktop
description: Reproduce a lightweight, crystal-clear Windows 11 desktop customization stack combining custom-patched Smooth v0.6.0 (100% clear glass taskbar, luminous Azure Blue Neon theme, translucent deep-azure frosted popups, direct end-task kill buttons with Steam watchdog handling), custom-patched PixelPerch v1.4.1 (top Dynamic Island with a Live Wallpaper Engine tab synced to Smooth), Rainmeter GlassSuite desktop widgets (Clock, System, Weather, QuickLinks, and wide 4-column collapsible AppDrawer with real 96x96 icons), Antigravity-only AI quota sync via `agy usage --json`, and silent Windows corner banners.
---

# Windows 11 Azure Glass Desktop Stack

A complete, agent-executable blueprint for replacing the default Windows 11 desktop with a sleek, lightweight, **Azure Blue Neon (`#38BDF8` / `#7DD3FC`)** glass environment. **No Windhawk, no Codex, no hardcoded secrets.**

## Stack Architecture

| Layer | Component | Role | Typical RAM (Private) |
|---|---|---|---:|
| Bottom Bar / Shell | **Smooth** (`fursonek/smooth` `v0.6.0` + patch) | 100% clear glass taskbar, translucent deep-azure popups, Start, Alt+Tab, Clipboard, direct `✕` kill buttons (handles `steamwebhelper` → `steam.exe`), AI limits panel | ~45 MB |
| Top Dynamic Island | **PixelPerch** (`Rover1218/PixelPerch` `v1.4.1` + patch) | Dynamic Island (music, notifications, file shelf, `Alt+Space` search) + **`Live` (`Động`)** Wallpaper Engine picker synced to Smooth. **Disable PixelPerch's bottom Glass Dock.** | ~32–100 MB |
| Desktop Widgets | **Rainmeter** `4.5+` (`GlassSuite`) | Fixed (`Draggable=0`, `AlwaysOnTop=-2`, `DisableAutoUpdate=1`) Clock, System, Open-Meteo Weather, QuickLinks, wide 4-col collapsible AppDrawer | ~15–25 MB |
| Animated Wallpaper | **Wallpaper Engine** *(optional)* | Live scene/video/web wallpaper; switched from inside PixelPerch's `Động` tab | ~225–900 MB |
| AI Quota Feed | **Antigravity CLI** (`agy.exe usage --json`) | Optional 2-min silent Scheduled Task feeding Gemini & Claude/GPT quota into Smooth's `Hạn mức AI` panel (NO Codex, NO `auth.json`!) | 0 MB resident |

## Repository Layout

- `README.md` — concise Vietnamese overview + copy-paste prompt
- `SKILL.md` — this playbook
- `references/GOTCHAS.md` — **READ FIRST**: real-world Windows 11 bugs encountered and fixed
- `smooth/smooth-v0.6.0-azure-glass.patch` — clean git patch (`11 files, +158/-26`) for `fursonek/smooth` `v0.6.0`
- `smooth/config.template.toml` — sanitized Smooth config (`tint = 0.0`, `glass = "wallpaper"`, `accent = "#38bdf8"`, `updates = false`)
- `pixelperch/pixelperch-v1.4.1-live-wallpaper.patch` + `pixelperch/engine.rs` — adds the local **Wallpaper Engine (`Động` / `Live`)** tab to PixelPerch `v1.4.1`
- `pixelperch/config.template.toml` — clean PixelPerch config (`updates = false`)
- `rainmeter/GlassSuite/` — UTF-8 templates (`Theme.inc`, `Clock`, `System`, `Weather`, `QuickLinks`, `AppDrawer` v2.0 `.ini` + pure-ASCII `.lua`)
- `scripts/build-smooth.ps1` — clone `v0.6.0`, apply patch, build release, backup original, deploy & launch detached
- `scripts/build-pixelperch.ps1` — clone `v1.4.1`, copy `engine.rs`, apply patch, build release, backup original, deploy & launch detached
- `scripts/deploy-rainmeter.ps1` — install `GlassSuite`, convert `.ini`/`.inc` to UTF-16 LE BOM, lock `Draggable=0`, set `DisableAutoUpdate=1`, enable `StartupApproved`
- `scripts/extract-icons.ps1` — extract crisp `96x96` transparent PNG icons using `IShellItemImageFactory` + `GetDIBits`
- `scripts/silence-corner-banners.ps1` — suppress duplicate bottom-right Windows toast banners (`ShowBanner=0`) and Smooth pill alerts
- `scripts/sync-wallpaper-engine.ps1` — one-shot sync of active Wallpaper Engine preview image to Windows wallpaper for Smooth
- `scripts/sync-ai-limits.ps1` + `scripts/sync-ai-limits.vbs` — optional Antigravity-only quota sync (`agy.exe usage --json`) → `%LOCALAPPDATA%\Smooth\ai-limits.json`

## Step-by-Step Execution Playbook

1. **Pre-flight checks**
   - Check OS (`Windows 11 x64`), screen resolution & DPI scaling, `cargo`/`rustc`/MSVC Build Tools, and whether Windhawk is installed.
   - Only uninstall Windhawk if the user explicitly agrees (backup `HKLM\SOFTWARE\Windhawk`, run `uninstall.exe /S`, restart `explorer.exe`).
   - Verify `Windows.UI.ViewManagement.UISettings.AnimationsEnabled`. If `False`, enable `SPI_SETCLIENTAREAANIMATION` (`0x1043`) + `MinAnimate = "1"` so Smooth's springs work.

2. **Install upstream Smooth `v0.6.0` & PixelPerch `v1.4.1`**
   - Smooth: download `smooth.exe` + `SHA256SUMS.txt` from `https://github.com/fursonek/smooth/releases/latest`, verify SHA256, run `smooth.exe --install`.
   - PixelPerch: download `PixelPerch-Setup.exe` from `https://github.com/Rover1218/PixelPerch/releases/latest`, run installer, remind user to **disable PixelPerch's bottom Glass Dock** and allow notification access.
   - **Always launch GUI apps detached via `explorer.exe`** (`Start-Process explorer.exe -ArgumentList '"<path>"'`) so terminating the shell job never hides `Shell_TrayWnd`!

3. **Build & deploy custom Smooth (`Azure Blue Neon`)**
   - Run `scripts/build-smooth.ps1 -Deploy`.
   - Copy `smooth/config.template.toml` to `%LOCALAPPDATA%\Smooth\config.toml` (merge if user already customized settings). **Keep `updates = false`** so upstream auto-update doesn't overwrite the custom binary.
   - Remind the user what the patch gives them:
     - 100% clear bottom taskbar (`tint = 0.0`, hollowed-out `shadow_pixels` interior) + `1.35px` glowing `#7DD3FC` rim
     - Translucent deep-azure frosted popups (`60%–68%` tint, `55%` backdrop) — airy yet legible
     - Sharp Azure Blue Neon text (`#7DD3FC` / `#E0F2FE` / `#5EC6F9`, accent `#38BDF8`) with clean `1px` drop shadow (no harsh 4-way outline)
     - Direct **`✕` end-task buttons** in Memory & CPU panels (hides on system processes; clicking `✕` on `steamwebhelper.exe` kills parent `steam.exe` first so Steam never respawns or pops up!)

4. **Build & deploy custom PixelPerch (`Live` / `Động` Wallpaper Engine tab)**
   - Run `scripts/build-pixelperch.ps1 -Deploy`.
   - Set `[general] updates = false` in `%LOCALAPPDATA%\Programs\PixelPerch\data\config.toml` (**CRITICAL** — without this, PixelPerch can overwrite the custom binary within seconds!).
   - Clicking any live wallpaper in **Dynamic Island → Wallpapers → `Động`** switches Wallpaper Engine live (`-control openWallpaper`) AND updates `%LOCALAPPDATA%\Smooth\we-sync\we-active.jpg` so Smooth's glass colors follow automatically.

5. **Deploy Rainmeter `GlassSuite` widgets**
   - Install Rainmeter `4.5+`.
   - Adjust logical `WindowX`/`WindowY` for the user's DPI scaling (e.g. 1920x1080 @ 125% = `1536x864` logical).
   - Adjust latitude/longitude in `rainmeter/GlassSuite/Weather/Weather.ini` to the user's city.
   - Optional: to match Smooth's **Azure Blue Neon** theme in Rainmeter too, update `Theme.inc`:
     ```ini
     Accent=56,189,248,255
     AccentSoft=186,230,253,245
     AccentMute=224,242,254,230
     GlassRim=125,211,252,165
     ShadowCol=2,12,28,195
     ```
   - Scan the user's own installed apps & Steam manifests, update `AppDrawer.ini` + `local counts = { ... }` in `AppDrawer.lua`, and extract real transparent icons with `scripts/extract-icons.ps1`.
   - Run `scripts/deploy-rainmeter.ps1` (auto-encodes UTF-16 LE BOM, locks `Draggable=0`, sets `AlwaysOnTop=-2`, sets `DisableAutoUpdate=1`, enables `StartupApproved\StartupFolder\Rainmeter.lnk = 2,0,0,0`).

6. **Silence duplicate corner banners**
   - Run `scripts/silence-corner-banners.ps1` (`ShowBanner = 0` per app; leaves `Enabled` intact so PixelPerch still receives all notifications!).

7. **(Optional) Wire Antigravity-only AI Limits into Smooth**
   - Only if the user has Antigravity CLI (`agy.exe`) installed:
     1. Copy `scripts/sync-ai-limits.ps1` and `scripts/sync-ai-limits.vbs` to `%LOCALAPPDATA%\Smooth\`.
     2. Run `sync-ai-limits.ps1` once to generate `%LOCALAPPDATA%\Smooth\ai-limits.json`.
     3. Add `sources = ['<LOCALAPPDATA>\Smooth\ai-limits.json']` under `[ai]` in `%LOCALAPPDATA%\Smooth\config.toml`.
     4. Schedule silent 2-min refresh (no admin required):
        ```powershell
        schtasks /create /tn "SmoothAILimitsSync" /tr "wscript.exe //B //Nologo `"$env:LOCALAPPDATA\Smooth\sync-ai-limits.vbs`"" /sc minute /mo 2 /f
        ```

8. **Verify visually**
   - Wait `4–5 s` after restarting Smooth before capturing the bottom bar (the first frame can appear dark while the wallpaper layer uploads).
   - Verify all 4 apps run cleanly, `Rainmeter` loads all 5 widgets without Vietnamese mojibake, `PixelPerch` shows the `Động` tab, and both custom builds have `updates = false`.

## Rollback / Recovery

- **Taskbar disappeared after Smooth crash:**
  ```powershell
  & "$env:LOCALAPPDATA\Programs\Smooth\smooth.exe" --restore
  ```
- **Revert custom binaries:** Copy `smooth.exe.orig-v0.6.0.bak` or `pixelperch.exe.orig-v1.4.1.bak` back over the main `.exe`.
- **Re-enable Windows corner banners:** Remove `ShowBanner` DWORD under `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\<AppId>`.
- **Unlock Rainmeter widgets:** Right-click widget → **Settings → Draggable**.
