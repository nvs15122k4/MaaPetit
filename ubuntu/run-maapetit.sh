#!/bin/bash
# Chạy MaaPetit.exe bằng Wine (GE-Proton của Heroic) trong CÙNG prefix với game.
# Chỉnh 4 biến dưới cho khớp máy bạn.
APP_DIR="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"                      # thư mục đã giải nén MaaPetit-win-x86_64.zip
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/shared/pfx}"             # prefix mà Heroic dùng cho game
WINE_BIN="${WINE_BIN:-$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/GE-Proton-latest/files/bin}"
WV2="X:\\Games\\Heroic\\MaaPetit\\cache\\webview2_runtime\\Microsoft.WebView2.FixedVersionRuntime.145.0.3800.65.x64"

export WINEPREFIX="$PREFIX" PATH="$WINE_BIN:$PATH" WINEDEBUG=-all WINEESYNC=0 WINEFSYNC=0
export WEBVIEW2_BROWSER_EXECUTABLE_FOLDER="$WV2"
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"   # tính trước khi cd
cd "$APP_DIR" || exit 1

# Đồng bộ code nhánh ubuntu vào thư mục bot trước khi mở (app tự cập nhật hay ghi đè interface.json về FramePool).
"$HERE/sync-to-bot.sh" >&2 || exit 1
# Giữ đồng bộ trong lúc app chạy: nếu bị ghi đè sau khi mở thì chép lại.
(
  SYNC="$HERE/sync-to-bot.sh"
  SRC_IF="$HERE/../interface.json"
  for _ in $(seq 30); do pgrep -f 'MaaPetit.exe' >/dev/null && break; sleep 2; done  # chờ app khởi động
  while pgrep -f 'MaaPetit.exe' >/dev/null; do
    sleep 5
    cmp -s "$SRC_IF" "$APP_DIR/interface.json" || "$SYNC" >/dev/null 2>&1
  done
) &

exec wine 'X:\Games\Heroic\MaaPetit\MaaPetit.exe' >/dev/null 2>&1
