# Hướng dẫn mở bot và cập nhật bản mới (Ubuntu)

Quy ước đường dẫn (sửa nếu máy bạn khác):

- Repo (mã nguồn): `~/Downloads/autohotkey/petit/MaaPetit`
- Thư mục bot đang chạy: `~/Games/Heroic/MaaPetit`

`git pull` / `git rebase` chỉ cập nhật repo. Bot chạy từ thư mục bot, nên phải chép code sang đó.

## 1. Mở bot

Mở game Petit Planet bằng Heroic trước, rồi chạy:

```bash
cd ~/Downloads/autohotkey/petit/MaaPetit
./ubuntu/run-maapetit.sh
```

## 2. Tắt và mở lại bot

```bash
./ubuntu/restart-bot.sh
```

Lệnh này chỉ tắt bot và WebView2 của nó, không đụng game.

Chỉ tắt, không mở lại:

```bash
pkill -f '[M]aaPetit.exe'; pkill -f '[m]sedgewebview2'
```

## 3. Cập nhật code mới

### Bước 1: lấy code mới

```bash
cd ~/Downloads/autohotkey/petit/MaaPetit
git pull --rebase origin ubuntu
```

### Bước 2: chép code sang thư mục bot

Tắt bot trước, rồi chép và mở lại:

```bash
pkill -f '[M]aaPetit.exe'; pkill -f '[m]sedgewebview2'
./ubuntu/sync-to-bot.sh
./ubuntu/run-maapetit.sh
```

Hoặc chép thủ công (không cần script):

```bash
SRC=~/Downloads/autohotkey/petit/MaaPetit
APP=~/Games/Heroic/MaaPetit
rsync -a $SRC/{agent,tasks,resource,options,ai} $SRC/interface.json $APP/
```

Cách thủ công này không vá `PrintWindow`. Nên dùng `sync-to-bot.sh`.

`interface.json` trong repo giữ đúng như upstream (`FramePool`, không chạy trên Wine). `sync-to-bot.sh` tự vá bản trong thư mục bot thành `PrintWindow`. `run-maapetit.sh` cũng tự đồng bộ trước khi mở app và vá lại nếu bị ghi đè lúc chạy.

## 4. Tự động chép sau mỗi lần pull/rebase (tùy chọn)

Script `ubuntu/sync-to-bot.sh` đã có sẵn trong repo (chép code, rồi vá `interface.json` của bot sang `PrintWindow`).

Cài git hook (chạy một lần trong thư mục repo):

```bash
chmod +x ubuntu/sync-to-bot.sh
for h in post-merge post-rewrite post-checkout; do
  printf '#!/bin/bash\nexec "$(git rev-parse --show-toplevel)/ubuntu/sync-to-bot.sh"\n' > .git/hooks/$h
  chmod +x .git/hooks/$h
done
```

Sau đó mỗi lần `git pull`, `git pull --rebase`, `git rebase` hoặc đổi nhánh, code tự được chép sang bot.
Hook không tự khởi động lại bot, nên chạy `./ubuntu/restart-bot.sh` sau đó.

Hook nằm trong `.git/hooks`, không được commit. Máy khác phải cài lại.

## 5. Khi nào phải tải bản release mới

Nếu bản mới đổi cả `.exe`, runtime hoặc thư mục `client`, chép code Python là không đủ. Khi đó:

1. Tải `MaaPetit-v<phiên bản>-win-x86_64.zip` từ trang Releases.
2. Tắt bot (lệnh `pkill` ở mục 2).
3. Giải nén đè lên `~/Games/Heroic/MaaPetit`, không xoá `cache/webview2_runtime`.
4. Mở lại: `./ubuntu/run-maapetit.sh` (tự đồng bộ và vá lại `PrintWindow`).

## 6. App báo có bản cập nhật

Đừng bấm cài trong app. App tải bản upstream về và ghi đè `agent/`, `tasks/`, `resource/`, `interface.json` trong thư mục bot (đưa `interface.json` về `FramePool`, bot sẽ chụp ảnh đen và lỗi). Lần mở sau, `run-maapetit.sh` chép code repo đè lại, nên bạn quay về code cũ và app vẫn báo cập nhật.

App báo cập nhật khi `version` trong `interface.json` thấp hơn bản upstream mới nhất. Cách xử lý khi upstream ra bản mới:

1. `git fetch upstream` rồi rebase nhánh `ubuntu` lên `upstream/main`.
2. Chạy `./ubuntu/run-maapetit.sh`. Version trong repo lúc đó bằng upstream nên thông báo biến mất.

Nếu lỡ bấm cài và bot lỗi ảnh đen, đóng app và chạy lại `./ubuntu/run-maapetit.sh`.

## 7. Tiếng Việt

Giao diện app chỉ có zh-CN, zh-TW, en-US, ja-JP, ko-KR (biên dịch sẵn trong `.exe`, không thêm được tiếng Việt). Nên tên và mô tả của task/tuỳ chọn được dịch trong `resource/i18n/vi_vn.json`, và `sync-to-bot.sh` trỏ khóa `en_us` sang file này. Để hiện tiếng Việt: đặt ngôn ngữ app là **English** (Settings), rồi mở lại app.

Thuật ngữ game (tên địa điểm, tính năng, nhân vật như Galactic Bazaar, Mailbox, Loomi Footprints, Elsasani, Yunguo) được giữ nguyên tiếng Anh, chỉ dịch phần diễn giải. Khi upstream thêm chuỗi mới vào `en_us.json`, bản Việt chưa có sẽ không hiện: thêm khoá đó vào `vi_vn.json`.

## 8. Bảng tra Resident Assist Manager (trợ lý thường trực)

Bảng này (mở bằng F9) hiện tiếng Anh vì nằm trong `.exe`. Tra nhanh:

**Exploration & Interaction** (di chuyển, tương tác)

| Tên trong bảng | Tác dụng |
| --- | --- |
| Auto-Dialogue | Tự đẩy hội thoại và xử lý lựa chọn theo thiết lập của bạn |
| Auto-Pickup | Nhấn F khi có gợi ý [F] Pick up / Gather / Harvest, không nói chuyện với NPC |
| Auto-Jump | Tự nhấn Space khi gợi ý nhảy màu vàng hiện ở bên phải |
| Auto-Eat Food | Nhấn Z khi thể lực về 0 và đã gắn đồ ăn ở ô nhanh; bỏ qua ô trống |

**Gathering & Activities** (thu thập, hoạt động)

| Tên trong bảng | Tác dụng |
| --- | --- |
| Auto-Reel Fishing | Tự kéo cá khi cá cắn sau khi bạn quăng tay; có bảo vệ dây căng đỏ, chạy được ở nền |
| Auto-Clamming | Tự bấm chuột trái khi cầm kẹp bắt nghêu (Clamming Tongs) và gợi ý bắt màu vàng hiện ra |
| Auto-Bug Catching | Tự bấm chuột trái khi cầm vợt bắt côn trùng (Bug Net) và gợi ý bướm màu vàng hiện ra |
| Auto-Rhythm Challenge | Nhìn động tác người dẫn trong Alai Stage Rhythm Challenge và bấm lại A/W/D đúng nhịp |
| Cooking Assist | Nhấn Esc để bỏ qua đoạn phim nấu ăn và màn hình Item Obtained, không di chuyển chuột |

**UI Auto-Claim** (tự nhận thưởng khi bạn mở trang)

| Tên trong bảng | Tác dụng |
| --- | --- |
| Footprints Auto-Claim | Khi mở Loomi Footprints, tự nhận các mốc đang hiện và thưởng vòng hằng ngày |
| Encyclopedia Auto-Claim | Khi mở Encyclopedia, tự nhận huy hiệu quà màu cam và thưởng mốc |

Các nút: **Master** bật/tắt toàn bộ; **Disable Group** tắt cả nhóm; **Reset Defaults** về mặc định; **Disable All** tắt hết; **Done** đóng bảng. Thay đổi được lưu ngay và các công tắc đang bật có hiệu lực tức thì.

Auto-Clamming và Auto-Bug Catching cần đang cầm đúng dụng cụ mới chạy.

## 9. Xử lý nhanh

- Bot báo `No windows found`: bot và game không cùng wineserver. Xem lại mục "Các bước" trong `ubuntu/README.md`.
- Cửa sổ bot trắng: kéo đổi kích thước cửa sổ.
- GNOME báo "Is Not Responding": bấm Wait, hoặc `gsettings set org.gnome.mutter check-alive-timeout 0`.
- Bot không thấy cá cắn (ảnh đen): kiểm tra `interface.json` trong thư mục bot có dùng `PrintWindow` không. Nếu không, chạy `./ubuntu/sync-to-bot.sh`.
