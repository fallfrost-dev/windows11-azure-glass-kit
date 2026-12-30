# Windows 11 Azure Glass Kit

Bộ tài liệu, git patch và script tự động đầy đủ để **AI agent của bạn bè bạn học theo và tự dựng lại** toàn bộ giao diện Windows 11 trong suốt **Xanh Dương Azure Neon (`#38BDF8` / `#7DD3FC`)** — **không dùng Windhawk, không chứa Codex, không chứa dữ liệu cá nhân hay file exe biên dịch sẵn.**

## Gồm những gì?

| Thành phần | Tính năng đã tùy biến |
|---|---|
| **Smooth `v0.6.0`** (custom Rust patch) | Thanh taskbar **trong veo 100%** (`tint = 0.0`, khoét rỗng bóng đổ bên trong pill), viền xanh băng sáng `1.35px`, chữ Azure Neon sắc nét (bỏ viền đen nhòe), **popup kính mờ xanh đêm trong nhẹ (`60%–68%`)**, **nút `✕` tắt tác vụ trực tiếp** trong bảng Memory/CPU (ẩn nút ở tiến trình hệ thống, tự tắt `steam.exe` cha khi kill `steamwebhelper`), khóa `updates = false` |
| **PixelPerch `v1.4.1`** (custom Rust patch) | Dynamic Island ở cạnh trên (**tắt Glass Dock phía dưới** để không đụng Smooth) + **mục `Động` (`Live`) ngay cạnh `Ảnh`** kéo toàn bộ hình nền **Wallpaper Engine** ra chọn 1 chạm & tự đồng bộ màu nền sang Smooth, khóa `updates = false` |
| **Rainmeter `4.5+`** (`GlassSuite` 5 widget) | Đồng hồ, Hệ thống (CPU/RAM/Disk/Net), Thời tiết Open-Meteo, Lối tắt nhanh, và **AppDrawer v2.0** rộng 4 cột **icon PNG 96×96 thật** với **3 tab thu/mở kiểu sidebar**. Khóa cố định `Draggable=0`, `AlwaysOnTop=-2`, `DisableAutoUpdate=1` |
| **Hạn mức AI** (`Antigravity` only) | Script `scripts/sync-ai-limits.ps1` dùng lệnh chính thức `agy.exe usage --json` (Gemini + Claude/GPT 5h/tuần) đẩy thẳng vào bảng **Hạn mức AI** của Smooth mỗi 2 phút qua Scheduled Task ẩn — **không chạm `auth.json`, không dùng Codex** |
| **Thông báo gọn gàng** | Script `scripts/silence-corner-banners.ps1` tắt banner góc phải Windows (`ShowBanner = 0`) + tắt popup trong pill Smooth để **chỉ duy nhất Dynamic Island báo** |

## Cách dùng cho bạn của bạn

Gửi link repo này cho AI agent (Antigravity / Claude Code / Cursor...) kèm câu prompt:

> Đọc `SKILL.md` và `references/GOTCHAS.md` trong repo `windows11-azure-glass-kit`, rồi dựng lại bộ giao diện Windows 11 Azure Glass này phù hợp với máy tôi (hỏi tôi trước khi gỡ Windhawk nếu có, kiểm tra độ phân giải/DPI, thành phố thời tiết, danh sách game/app trên máy tôi, và nhớ backup bản gốc Smooth & PixelPerch trước khi thay).

## Ghi chú
- Cần cài sẵn **Rust (`rustup`) + Visual Studio C++ Build Tools** nếu muốn tự biên dịch patch Smooth & PixelPerch từ source.
- Đổi tông màu khác cho Smooth? Chỉnh mã hex trong `smooth/smooth-v0.6.0-azure-glass.patch` (`crates/shapes/src/color.rs`, `crates/shell/src/surface.rs`, `crates/compose/src/painter.rs`).
- Đổi tông màu cho Rainmeter? Sửa duy nhất `rainmeter/GlassSuite/@Resources/Theme.inc` (mặc định đang là bộ màu ấm, có ghi chú đổi sang Azure Blue `#38BDF8` trong `SKILL.md`).
