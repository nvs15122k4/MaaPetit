#!/bin/bash
# Đồng bộ code sang thư mục bot, rồi vá interface.json cho Wine (không sửa file trong repo, tránh xung đột khi rebase).
SRC="$(cd "$(dirname "$0")/.." && pwd)"
APP="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"
[ -d "$APP" ] || { echo "Không thấy $APP"; exit 1; }
rsync -a "$SRC"/{agent,tasks,resource,options,ai} "$SRC/interface.json" "$APP/"
python3 - "$APP/interface.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding="utf-8"))
for c in d.get("controller", []):
    w = c.get("win32")
    if w:  # WGC (FramePool) không chạy trên Wine -> dùng PrintWindow
        w["screencap"] = "PrintWindow"
        w["screencap_fallbacks"] = ["ScreenDC", "DXGI_DesktopDup_Window"]
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
PY
echo "Đã đồng bộ code sang $APP (screencap=PrintWindow)"
