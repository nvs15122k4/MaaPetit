#!/bin/bash
# Cập nhật bot từ artifact CI (workflow "Build Windows artifact (no release)") của fork.
# Dùng: update-bot.sh [run-id]   (bỏ trống = run thành công mới nhất của nhánh hiện tại)
# Biến: APP_DIR, REPO (mặc định lấy từ remote origin), BRANCH (mặc định nhánh hiện tại), KEEP_BACKUP=1
set -euo pipefail
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP="${APP_DIR:-$HOME/Games/Heroic/MaaPetit}"
cd "$HERE/.."
REPO="${REPO:-$(git remote get-url origin | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')}"
BRANCH="${BRANCH:-$(git rev-parse --abbrev-ref HEAD)}"
WF="build-windows-artifact.yml"
[ -d "$APP" ] || { echo "Không thấy $APP"; exit 1; }
command -v gh >/dev/null || { echo "Cần gh (GitHub CLI)"; exit 1; }

RUN="${1:-}"
if [ -z "$RUN" ]; then
  RUN=$(gh run list --repo "$REPO" --workflow "$WF" --branch "$BRANCH" --status success --limit 1 --json databaseId -q '.[0].databaseId')
  [ -n "$RUN" ] || { echo "Không có run thành công nào của $WF trên nhánh $BRANCH"; exit 1; }
fi
echo "==> Dùng run $RUN ($REPO, nhánh $BRANCH)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/update-bot.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
echo "==> Tải artifact (~340MB)"
gh run download "$RUN" --repo "$REPO" -D "$TMP/dl"
ZIP=$(find "$TMP/dl" -name '*-win-x86_64.zip' | head -1)
SUMS=$(find "$TMP/dl" -name '*SHA256SUMS.txt' | head -1)
[ -f "$ZIP" ] && [ -f "$SUMS" ] || { echo "Artifact thiếu file zip hoặc SHA256SUMS"; exit 1; }

echo "==> Kiểm tra SHA-256"
want=$(grep -F "$(basename "$ZIP")" "$SUMS" | awk '{print $1}')
have=$(sha256sum "$ZIP" | awk '{print $1}')
[ -n "$want" ] && [ "$want" = "$have" ] || { echo "SHA-256 không khớp, dừng (không đụng tới bot)"; exit 1; }

echo "==> Giải nén"
mkdir -p "$TMP/stage"
unzip -q "$ZIP" -d "$TMP/stage"
[ -f "$TMP/stage/MaaPetit.exe" ] || { echo "Zip không có MaaPetit.exe"; exit 1; }

echo "==> Tắt bot"
pkill -f '[m]sedgewebview2' || true
pkill -f '[M]aaPetit.exe' || true
for _ in $(seq 10); do pgrep -f '[M]aaPetit.exe' >/dev/null || break; sleep 1; done
sleep 3

BAK="$(dirname "$APP")/MaaPetit.exe.bak-$(date +%m%d%H%M)"
cp -p "$APP/MaaPetit.exe" "$BAK" && echo "==> Sao lưu exe cũ: $BAK"
# Giữ lại 3 bản sao lưu mới nhất
ls -1t "$(dirname "$APP")"/MaaPetit.exe.bak-* 2>/dev/null | tail -n +4 | xargs -r rm -f

echo "==> Chép đè (giữ config/cache/debug/logs)"
rsync -a --exclude interface.json --exclude config --exclude cache --exclude debug --exclude logs "$TMP/stage"/ "$APP"/
cmp "$TMP/stage/MaaPetit.exe" "$APP/MaaPetit.exe"

echo "==> Đồng bộ nhánh ubuntu + vá interface.json"
"$HERE/sync-to-bot.sh"

echo "==> Mở lại bot"
setsid "$HERE/run-maapetit.sh" </dev/null >/dev/null 2>&1 &
echo "Xong. Phiên bản: $(basename "$ZIP")"
