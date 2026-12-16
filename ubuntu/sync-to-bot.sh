#!/bin/bash
# Đồng bộ code sang thư mục bot, rồi vá interface.json cho Wine (không sửa file trong repo, tránh xung đột khi rebase).
[ -f "$HOME/.config/maapetit-ubuntu.env" ] && . "$HOME/.config/maapetit-ubuntu.env"
SRC="${SRC_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"   # SRC_DIR: nguồn tasks/resource khác (vd. worktree của một tag)
APP="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"
[ -d "$APP" ] || { echo "Không thấy $APP"; exit 1; }
rsync -a "$SRC"/{tasks,resource,options,ai} "$SRC/interface.json" "$APP/"
# Mã agent Python: trong bản Windows nằm ở python/Lib/site-packages/maapetit (nguồn: src/maapetit)
if [ -d "$SRC/src/maapetit" ] && [ -d "$APP/python/Lib/site-packages" ]; then
  rsync -a --delete --exclude '__pycache__' "$SRC/src/maapetit/" "$APP/python/Lib/site-packages/maapetit/"
fi
python3 - "$APP/interface.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding="utf-8"))
for c in d.get("controller", []):
    w = c.get("win32")
    if w:  # WGC (FramePool) không chạy trên Wine -> dùng PrintWindow
        w["screencap"] = "PrintWindow"
        w["screencap_fallbacks"] = ["ScreenDC", "DXGI_DesktopDup_Window"]
# App không có sẵn tiếng Việt: trỏ khoá en_us sang vi_vn.json (đặt ngôn ngữ app là English để hiện tiếng Việt)
d.setdefault("languages", {})["en_us"] = "resource/i18n/vi_vn.json"
d["languages"]["vi_vn"] = "resource/i18n/vi_vn.json"   # client có ngôn ngữ vi-VN gốc (Tiếng Việt)
# Tắt tự cập nhật: không có github/mirrorchyan_rid thì app bỏ qua kiểm tra cập nhật. Tự cập nhật bằng git fetch/rebase + build.
d.pop("github", None)
d.pop("mirrorchyan_rid", None)
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
PY
echo "Đã đồng bộ code sang $APP (screencap=PrintWindow, en_us=tiếng Việt)"
