# MeetInk

Ứng dụng macOS chép lời cuộc họp ngay trên máy. Yêu cầu macOS 26 trở lên.

Bản hiện tại mới là khung: chưa có thu âm và chép lời.

## Cài đặt

1. Tải file `.dmg` ở trang [Releases](https://github.com/quocvan1999/MeetInk/releases/latest).
2. Mở DMG, kéo **MeetInk** vào **Applications**.
3. Mở app. macOS sẽ chặn vì app chưa được Apple notarize: vào **System Settings > Privacy & Security** và bấm **Open Anyway**.

Các bản sau cập nhật trong app: menu **MeetInk > Kiểm tra cập nhật…**.

## Phát hành (dành cho người phát triển)

Lần đầu duy nhất, tạo khoá ký và đưa vào GitHub (cần `gh` đã đăng nhập):

```bash
scripts/setup-signing.sh
```

Sao lưu thư mục `~/MeetInk-signing`. Mỗi bản mới:

```bash
git tag v0.1.0 && git push origin v0.1.0
```

Push lên `main` chỉ build thử, không phát hành. Số tag phải lớn hơn bản đang cài thì app mới nhận là bản mới. Không sửa hay xoá tag đã phát hành, và repo phải để public.
