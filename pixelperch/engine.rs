//! Local Wallpaper Engine integration: discovers all subscribed Workshop &
//! local project wallpapers, reads the active wallpaper from `config.json`,
//! switches live wallpapers via `-control openWallpaper`, and syncs the
//! scene's preview image to Windows' desktop wallpaper so Smooth's
//! `glass = "wallpaper"` mirrors the active live scene automatically.

use std::os::windows::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::SystemTime;

use serde_json::Value;

use super::desk;
use super::sources::Picture;
use crate::log;
use crate::render::image::save_cut;

const CREATE_NO_WINDOW: u32 = 0x0800_0000;
const WE_APP_ID: &str = "431960";
const DEFAULT_STEAM_ROOTS: [&str; 4] = [
    r"C:\Program Files (x86)\Steam",
    r"C:\Program Files\Steam",
    r"D:\SteamLibrary",
    r"E:\SteamLibrary",
];

#[derive(Clone, Debug)]
pub struct Entry {
    pub id: String,
    pub title: String,
    pub dir: PathBuf,
    pub project: PathBuf,
    pub preview: PathBuf,
    pub kind: String,
    pub modified: SystemTime,
}

fn steam_roots() -> Vec<PathBuf> {
    let mut roots: Vec<PathBuf> = DEFAULT_STEAM_ROOTS.iter().map(PathBuf::from).collect();
    // Parse libraryfolders.vdf from standard Steam root if present.
    for base in [r"C:\Program Files (x86)\Steam", r"C:\Program Files\Steam"] {
        let vdf = Path::new(base).join("steamapps").join("libraryfolders.vdf");
        if let Ok(text) = std::fs::read_to_string(&vdf) {
            for line in text.lines() {
                if let Some(rest) = line.trim().strip_prefix("\"path\"") {
                    let val = rest.trim().trim_matches('"').replace("\\\\", "\\");
                    let p = PathBuf::from(val);
                    if !roots.iter().any(|r| r.as_os_str().eq_ignore_ascii_case(p.as_os_str())) {
                        roots.push(p);
                    }
                }
            }
        }
    }
    roots.retain(|p| p.is_dir());
    roots
}

pub fn we_dir() -> Option<PathBuf> {
    for r in steam_roots() {
        let d = r.join("steamapps").join("common").join("wallpaper_engine");
        if d.join("wallpaper64.exe").is_file() || d.join("wallpaper32.exe").is_file() {
            return Some(d);
        }
    }
    None
}

fn we_exe() -> Option<PathBuf> {
    let d = we_dir()?;
    let x64 = d.join("wallpaper64.exe");
    if x64.is_file() { Some(x64) } else { Some(d.join("wallpaper32.exe")) }
}

fn find_preview(dir: &Path) -> Option<PathBuf> {
    for name in ["preview.jpg", "preview.jpeg", "preview.png", "preview.gif"] {
        let p = dir.join(name);
        if p.is_file() {
            return Some(p);
        }
    }
    None
}

fn read_entry(dir: &Path, id: String) -> Option<Entry> {
    let project = dir.join("project.json");
    if !project.is_file() {
        return None;
    }
    let preview = find_preview(dir)?;
    let raw = std::fs::read(&project).ok()?;
    let v: Value = serde_json::from_slice(&raw).ok()?;
    let title = v.get("title").and_then(Value::as_str).unwrap_or(&id).trim().to_string();
    let kind = v.get("type").and_then(Value::as_str).unwrap_or("scene").to_lowercase();
    let modified = std::fs::metadata(&project).and_then(|m| m.modified()).unwrap_or(SystemTime::UNIX_EPOCH);
    Some(Entry { id, title, dir: dir.to_path_buf(), project, preview, kind, modified })
}

fn scan_parent(parent: &Path, prefix: &str, out: &mut Vec<Entry>) {
    let Ok(rd) = std::fs::read_dir(parent) else { return };
    for item in rd.flatten() {
        let path = item.path();
        if !path.is_dir() {
            continue;
        }
        let Some(name) = path.file_name().and_then(|n| n.to_str()) else { continue };
        let clean: String = name.chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_' || *c == '-').collect();
        if clean.is_empty() {
            continue;
        }
        let id = format!("{prefix}{clean}");
        if let Some(e) = read_entry(&path, id) {
            out.push(e);
        }
    }
}

/// All installed Wallpaper Engine wallpapers, newest first.
pub fn entries() -> Vec<Entry> {
    let mut out = Vec::new();
    for root in steam_roots() {
        let ws = root.join("steamapps").join("workshop").join("content").join(WE_APP_ID);
        scan_parent(&ws, "we-", &mut out);
        let my = root.join("steamapps").join("common").join("wallpaper_engine").join("projects").join("myprojects");
        scan_parent(&my, "we-local-", &mut out);
    }
    out.sort_by(|a, b| b.modified.cmp(&a.modified).then_with(|| a.title.cmp(&b.title)));
    out.dedup_by(|a, b| a.id == b.id);
    out
}

pub fn list() -> Vec<Picture> {
    entries().into_iter().map(|e| Picture { id: e.id, title: e.title }).collect()
}

pub fn find(id: &str) -> Option<Entry> {
    entries().into_iter().find(|e| e.id == id)
}

pub fn preview_path(id: &str) -> Option<PathBuf> {
    find(id).map(|e| e.preview)
}

/// Reads the currently selected Monitor0 wallpaper ID from Wallpaper Engine's `config.json`.
pub fn active_id() -> Option<String> {
    let cfg = we_dir()?.join("config.json");
    let raw = std::fs::read(&cfg).ok()?;
    // Strip UTF-8 BOM if present (PowerShell sometimes writes one).
    let raw = raw.strip_prefix(&[0xEF, 0xBB, 0xBF]).unwrap_or(&raw);
    let v: Value = serde_json::from_slice(raw).ok()?;
    let obj = v.as_object()?;
    for (key, val) in obj {
        if key.starts_with('?') {
            continue;
        }
        let file = val.pointer("/general/wallpaperconfig/selectedwallpapers/Monitor0/file").and_then(Value::as_str)?;
        let norm = file.replace('\\', "/");
        if let Some(rest) = norm.split("/workshop/content/431960/").nth(1) {
            if let Some(folder) = rest.split('/').next() {
                if !folder.is_empty() {
                    return Some(format!("we-{folder}"));
                }
            }
        }
        if let Some(rest) = norm.split("/projects/myprojects/").nth(1) {
            if let Some(folder) = rest.split('/').next() {
                if !folder.is_empty() {
                    return Some(format!("we-local-{folder}"));
                }
            }
        }
    }
    None
}

/// Applies a Wallpaper Engine item live and mirrors its preview to Windows
/// desktop wallpaper so Smooth's `glass = "wallpaper"` follows automatically.
pub fn apply(id: &str, size: (u32, u32)) -> Result<(), String> {
    let exe = we_exe().ok_or_else(|| "Wallpaper Engine not found".to_string())?;
    let entry = find(id).ok_or_else(|| "Live wallpaper not found".to_string())?;
    let status = Command::new(&exe)
        .args(["-control", "openWallpaper", "-file"])
        .arg(&entry.project)
        .creation_flags(CREATE_NO_WINDOW)
        .spawn()
        .map_err(|e| format!("Couldn't start Wallpaper Engine: {e}"))?;
    let _ = status;

    // Best-effort mirror to Windows wallpaper for Smooth glass color sync.
    if let Ok(bytes) = std::fs::read(&entry.preview) {
        let sync_dir = PathBuf::from(std::env::var_os("LOCALAPPDATA").unwrap_or_default()).join("Smooth").join("we-sync");
        if std::fs::create_dir_all(&sync_dir).is_ok() {
            let out_jpg = sync_dir.join("we-active.jpg");
            let part = sync_dir.join("we-active.part");
            match save_cut(&bytes, size, &part) {
                Ok(()) => {
                    if std::fs::rename(&part, &out_jpg).is_ok() {
                        let _ = desk::set_all(&out_jpg.to_string_lossy());
                    }
                }
                Err(e) => log::debug(&format!("we preview sync skipped: {e}")),
            }
        }
    }
    Ok(())
}
