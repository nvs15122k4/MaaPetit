# Quy trình cập nhật MaaPetit (lấy code upstream, dịch, build, chạy)

Tóm tắt: lấy code mới từ upstream, dịch phần tiếng Trung sang tiếng Việt, đẩy lên fork để CI build, rồi chạy `update-bot.sh` để cập nhật bot. Hướng dẫn mở/tắt bot nằm ở `HUONG-DAN.md`.

## Sơ đồ

```
upstream (architect9331/MaaPetit)
        │  git fetch + rebase
        ▼
nhánh ubuntu (fork nvs15122k4/MaaPetit)
        │  dịch tiếng Trung → Việt, commit, push
        ▼
GitHub Actions "Build Windows artifact (no release)"
        │  update-bot.sh tải artifact
        ▼
~/Games/Heroic/MaaPetit  →  mở lại bằng run-maapetit.sh
```

## Bước 1. Lấy code mới từ upstream

```bash
cd ~/Downloads/autohotkey/petit/MaaPetit
git status                      # sạch rồi mới làm tiếp, thay đổi dở thì commit trước
git fetch upstream
git log --oneline ubuntu..upstream/main    # xem upstream có gì mới
git rebase upstream/main                   # nhánh ubuntu = upstream + commit ubuntu của mình
```

Gặp xung đột thì sửa file, `git add`, `git rebase --continue`. Chỗ hay xung đột: `ubuntu/*`, `resource/i18n/vi_vn.json`, các file mình đã dịch.

## Bước 2. Tìm phần tiếng Trung mới

Chỉ xem dòng thêm vào của các commit mới:

```bash
git diff ORIG_HEAD..HEAD -U0 -- . ':!client/src/i18n' ':!resource/i18n' ':!docs' \
  | awk '/^\+\+\+ /{f=$2} /^\+[^+]/ && /[一-鿿]/{print f": "$0}'
```

(`ORIG_HEAD` là vị trí nhánh trước khi rebase. Hoặc dùng `git show <commit>` cho từng commit.)

## Bước 3. Dịch gì, giữ gì

**Dịch sang tiếng Việt:**
- Comment trong code (Rust, TS, Python).
- Chuỗi log (`log(...)`, `info!(...)`, `warn!(...)`).
- File `changelog.d/*.md`.
- Chuỗi giao diện trong `client/src/types/*.ts` (label, description).

**KHÔNG dịch** (dịch sẽ làm bot không nhận ra game hoặc làm hỏng dữ liệu):
- Chuỗi khớp OCR/giao diện game: `重试`, `支付`, `网络异常`, `OCRHit("...")` trong `network_recovery.py` và test của nó.
- Tên nút/banner game trong dấu backtick: `继续制作`, `制作完成`, `确认制作`, `[Esc] 跳过`.
- Dữ liệu test và tên trong game: `沙丁鱼`, `领取邮件`, regex `/钓鱼/`.
- File locale: `client/src/i18n/locales/*`, `resource/i18n/zh_cn.json`, `docs/zh-cn/`.

**Chuỗi mới trong `en_us.json`:** thêm khoá tương ứng vào `resource/i18n/vi_vn.json` (giữ nguyên thuật ngữ game bằng tiếng Anh, chỉ dịch phần diễn giải), nếu không bản Việt sẽ không hiện.

**Lưu ý khi sửa chuỗi trong code:**
- Chuỗi Python/TS có dấu nháy kép bên trong phải escape: `"Bấm \"继续制作\""`.
- Đừng dùng thay thế hàng loạt kiểu `）。` → `).` (sẽ làm hỏng các dòng khác). Thay từng chuỗi cụ thể.
- Sau khi sửa: `python3 -m py_compile <file>.py` và `grep` xem test có phụ thuộc chuỗi log không.

## Bước 4. Kiểm tra, commit, push

```bash
python3 -m py_compile src/maapetit/agent/**/*.py     # hoặc từng file đã sửa
pytest tests -q                                      # nếu chạy được
git add <các file đã dịch>
git commit -m "chore(i18n): dịch comment, log, changelog mới từ tiếng Trung sang tiếng Việt"
git push origin ubuntu          # sau rebase phải: git push --force-with-lease origin ubuntu
```

Tách riêng commit dịch và commit chức năng (`ubuntu/*`) để dễ rebase lần sau.

## Bước 5. Chờ CI build, rồi cập nhật bot

Workflow `build-windows-artifact.yml` tự chạy khi push (hoặc chạy tay: `gh workflow run build-windows-artifact.yml --ref ubuntu`). Theo dõi:

```bash
gh run list --workflow build-windows-artifact.yml --branch ubuntu --limit 3
```

Khi run mới nhất ở trạng thái success:

```bash
./ubuntu/update-bot.sh            # lấy run thành công mới nhất của nhánh hiện tại
./ubuntu/update-bot.sh <run-id>   # hoặc chỉ định run
```

Script làm theo thứ tự: tải artifact (~340MB) → kiểm tra SHA-256 (không khớp thì dừng, chưa đụng bot) → tắt bot → sao lưu `MaaPetit.exe` cũ (giữ 3 bản gần nhất) → chép đè, giữ `config`, `cache`, `debug`, `logs` → `sync-to-bot.sh` (vá `interface.json` cho Wine) → mở lại bot.

**Lưu ý:** script tắt bot đang chạy, nên đừng chạy khi bot đang làm tác vụ. Cần `gh` đã đăng nhập (`gh auth status`).

## Bước 6. Nếu chỉ đổi code Python/tasks/resource (không cần build exe)

Không cần chờ CI:

```bash
./ubuntu/sync-to-bot.sh           # chép tasks, resource, options, ai, src/maapetit sang thư mục bot
./ubuntu/restart-bot.sh           # mở lại bot
```

Chỉ khi `client/` (giao diện Tauri) hoặc phần Rust đổi thì mới phải build exe mới (Bước 5).

## Biến môi trường hữu ích

| Biến | Tác dụng |
| --- | --- |
| `APP_DIR` | Thư mục bot (mặc định `~/Games/Heroic/MaaPetit`) |
| `SRC_DIR` | Nguồn tasks/resource khác (ví dụ worktree của một tag) |
| `BRANCH`, `REPO` | Nhánh/repo lấy artifact của `update-bot.sh` |
| `KEEP_BACKUP=1` | Giữ bản sao lưu |
| `~/.config/maapetit-ubuntu.env` | File đặt sẵn các biến trên, `sync-to-bot.sh` tự nạp |

## Xử lý nhanh

- **App báo có bản cập nhật:** đừng bấm cài trong app (nó ghi đè `interface.json` về FramePool, bot chụp ảnh đen). Xem mục 6 của `HUONG-DAN.md`.
- **Bot chụp màn hình đen:** chạy lại `./ubuntu/sync-to-bot.sh` để vá `screencap=PrintWindow`.
- **`update-bot.sh` báo SHA-256 không khớp:** tải lỗi, chạy lại. Bot chưa bị đụng tới.
- **Khôi phục bản cũ:** chép `~/Games/Heroic/MaaPetit.exe.bak-*` đè lên `MaaPetit/MaaPetit.exe`.
