#!/bin/bash
# Chạy MaaPetit.exe bằng Wine (GE-Proton của Heroic) trong CÙNG prefix với game.
# Chỉnh 4 biến dưới cho khớp máy bạn.
APP_DIR="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"                      # thư mục đã giải nén MaaPetit-win-x86_64.zip
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/shared/pfx}"             # prefix mà Heroic dùng cho game
WINE_BIN="${WINE_BIN:-$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/GE-Proton-latest/files/bin}"
WV2="X:\\Games\\Heroic\\MaaPetit\\cache\\webview2_runtime\\Microsoft.WebView2.FixedVersionRuntime.145.0.3800.65.x64"

export WINEPREFIX="$PREFIX" PATH="$WINE_BIN:$PATH" WINEDEBUG=-all WINEESYNC=0 WINEFSYNC=0
export WEBVIEW2_BROWSER_EXECUTABLE_FOLDER="$WV2"
# Laptop 2 GPU: dồn render sang NVIDIA để iGPU Intel (i915) không bị treo máy khi chạy lâu (USE_NVIDIA=0 để tắt).
if [ "${USE_NVIDIA:-1}" = 1 ]; then
  export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only
fi
# WebView2 giao diện app: tiến trình GPU của Chromium chạy phần mềm trong Wine, ngốn ~40% CPU và làm UI "Not responding".
# Tắt GPU cho riêng WebView2 (UI nhẹ, không ảnh hưởng game/bot). WV2_GPU=1 để bật lại.
if [ "${WV2_GPU:-0}" != 1 ]; then
  export WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS="--disable-gpu --disable-gpu-compositing"
fi
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"   # tính trước khi cd
cd "$APP_DIR" || exit 1

# Đồng bộ code nhánh ubuntu vào thư mục bot trước khi mở (app tự cập nhật hay ghi đè interface.json về FramePool).
"$HERE/sync-to-bot.sh" >&2 || exit 1
# Giữ đồng bộ trong lúc app chạy: nếu bị ghi đè sau khi mở thì chép lại.
(
  SYNC="$HERE/sync-to-bot.sh"
  for _ in $(seq 30); do pgrep -f 'MaaPetit.exe' >/dev/null && break; sleep 2; done  # chờ app khởi động
  # Wayland/WebView2 có thể khởi động với frame trắng; thay đổi kích thước nhẹ buộc Xwayland vẽ lại.
  if command -v xdotool >/dev/null 2>&1; then
    sleep 5
    for WIN in $(xdotool search --name '^MaaPetit ' 2>/dev/null); do
      xdotool windowactivate --sync "$WIN" >/dev/null 2>&1 || true
      GEOMETRY=$(xdotool getwindowgeometry --shell "$WIN" 2>/dev/null)
      WIDTH=$(printf '%s\n' "$GEOMETRY" | sed -n 's/^WIDTH=//p')
      HEIGHT=$(printf '%s\n' "$GEOMETRY" | sed -n 's/^HEIGHT=//p')
      if [ -n "$WIDTH" ] && [ -n "$HEIGHT" ]; then
        xdotool windowsize "$WIN" "$((WIDTH + 1))" "$((HEIGHT + 1))" >/dev/null 2>&1 || true
        sleep 1
        xdotool windowsize "$WIN" "$WIDTH" "$HEIGHT" >/dev/null 2>&1 || true
      fi
    done
  fi
  while pgrep -f 'MaaPetit.exe' >/dev/null; do
    sleep 5
    { grep -q "\"screencap\": \"PrintWindow\"" "$APP_DIR/interface.json" && ! grep -q '"mirrorchyan_rid"' "$APP_DIR/interface.json"; } || "$SYNC" >/dev/null 2>&1
  done
) &

exec wine 'X:\Games\Heroic\MaaPetit\MaaPetit.exe' >/dev/null 2>&1
