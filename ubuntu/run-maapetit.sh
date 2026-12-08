#!/bin/bash
# Chạy MaaPetit.exe bằng Wine (GE-Proton của Heroic) trong CÙNG prefix với game.
# Chỉnh 4 biến dưới cho khớp máy bạn.
APP_DIR="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"                      # thư mục đã giải nén MaaPetit-win-x86_64.zip
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/shared/pfx}"             # prefix mà Heroic dùng cho game
WINE_BIN="${WINE_BIN:-$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/GE-Proton-latest/files/bin}"
WV2="X:\\Games\\Heroic\\MaaPetit\\cache\\webview2_runtime\\Microsoft.WebView2.FixedVersionRuntime.145.0.3800.65.x64"

export WINEPREFIX="$PREFIX" PATH="$WINE_BIN:$PATH" WINEDEBUG=-all WINEESYNC=0 WINEFSYNC=0
export WEBVIEW2_BROWSER_EXECUTABLE_FOLDER="$WV2"
cd "$APP_DIR" || exit 1
exec wine 'X:\Games\Heroic\MaaPetit\MaaPetit.exe' >/dev/null 2>&1
