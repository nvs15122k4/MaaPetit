# Chạy MaaPetit trên Ubuntu (Wine + Heroic)

Nhánh `ubuntu` ghi lại cách chạy MaaPetit (bản Windows) trên Ubuntu cùng game *Petit Planet* chạy bằng Heroic + GE-Proton.
Đã thử trên Ubuntu GNOME Wayland, Heroic 2.22.4, GE-Proton-latest, card NVIDIA. Đây là ghi chú cá nhân, không phải bản hỗ trợ chính thức.

## Vì sao khó

Bot dùng API Windows (chụp màn hình, gửi phím) nên phải chạy **cùng wineserver với game**, nếu không nó báo `No windows found`.
Heroic bản **Flatpak** và container **UMU/pressure-vessel** đều cho game một `/tmp` riêng nên bot không thấy game.

## Các bước

1. **Dùng Heroic native, không dùng Flatpak.** Tải AppImage, nếu thiếu FUSE thì giải nén:
   `./Heroic-*.AppImage --appimage-extract` rồi chạy `squashfs-root/heroic --no-sandbox`.
2. **Tắt UMU cho game.** Trong `~/.config/heroic/GamesConfig/<id>.json` đặt `"disableUMU": true`
   (sửa khi Heroic đã thoát). Thêm biến môi trường game: `WINEFSYNC=0`, `WINEESYNC=0`, `PROTON_NO_FSYNC=1`, `PROTON_NO_ESYNC=1`.
   Kiểm tra: tiến trình game phải cùng mount namespace với shell của bạn (`readlink /proc/<pid>/ns/mnt`).
3. **Game để ngôn ngữ 简体中文.** OCR và template của bot chỉ hỗ trợ tiếng Trung giản thể.
4. **Giải nén bản `MaaPetit-v*-win-x86_64.zip`** vào `~/Games/Heroic/MaaPetit` (container Flatpak chỉ thấy `~/Games/Heroic`;
   với Heroic native thì đặt đâu cũng được nhưng phải sửa đường dẫn `X:\...` trong script).
5. **WebView2:** client tự tải runtime nhưng bước giải nén dùng `expand.exe` hỏng trên Wine. Cách xử lý:
   chạy một lần để nó tải file `.cab` (nằm trong `drive_c/users/*/AppData/Local/Temp/`; tạo hard link để giữ lại trước khi bị xoá),
   rồi `cabextract -d <app>/cache/webview2_runtime <file>.cab`.
6. **Chạy bot:** `ubuntu/run-maapetit.sh` (biến `APP_DIR`, `PREFIX`, `WINE_BIN` chỉnh được). Mở lại: `ubuntu/restart-bot.sh`.
   Ổ `S:` của prefix có thể trỏ `/home`, nên script dùng ổ `X:` (= `$HOME`).

## Thay đổi trong repo này

`interface.json`: thứ tự chụp màn hình đổi từ `FramePool` (WGC, không chạy trên Wine) sang
`PrintWindow`, dự phòng `ScreenDC` rồi `DXGI_DesktopDup_Window`.
Trên Xwayland, `ScreenDC` chụp root window nên ra ảnh **đen**, bot sẽ không thấy cá cắn.

## Mẹo

- Cửa sổ WebView2 hay trắng sau khi mở: kéo đổi kích thước cửa sổ để nó vẽ lại.
- GNOME hay hiện "maapetit.exe Is Not Responding": bấm Wait, hoặc `gsettings set org.gnome.mutter check-alive-timeout 0`.
- Nếu game báo `fixme:fsync` tràn log, đừng bật `WINEDEBUG` rộng. Log có thể phình hàng chục GB.
- Chưa kiểm chứng: Xorg thay Wayland, `PrintWindow` trên mọi bản Proton.
