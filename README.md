<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo/meetink-lockup-dark.svg">
    <img src="assets/logo/meetink-lockup.svg" alt="MeetInk" width="480">
  </picture>
</p>

# MeetInk

Ứng dụng macOS chép lời cuộc họp ngay trên máy. Yêu cầu macOS 26 trở lên.

- Thu micro và âm thanh hệ thống thành hai kênh ("Tôi" và "Người khác"), hoặc import file âm thanh, video.
- Chép lời tiếng Việt sau khi thu xong, bằng [TinyASR](https://github.com/dkaraush/tinyasr). Âm thanh không rời khỏi máy.
- Tìm trong các bản chép lời, bấm vào mốc thời gian để nghe lại.

Nên đeo tai nghe khi họp: dùng loa ngoài thì micro thu lại cả giọng người khác, và câu bị chép hai lần.

## Cài đặt

1. Tải file `.dmg` ở trang [Releases](https://github.com/quocvan1999/MeetInk/releases/latest).
2. Mở DMG, kéo **MeetInk** vào **Applications**.
3. Mở app. macOS sẽ chặn vì app chưa được Apple notarize: vào **System Settings > Privacy & Security** và bấm **Open Anyway**.

Các bản sau cập nhật trong app: menu **MeetInk > Kiểm tra cập nhật…**.

## Phát hành (dành cho người phát triển)

Build từ mã nguồn cần Xcode 26 và Rust. Chạy `scripts/fetch-tinyasr.sh` trước `swift build`.

Lần đầu duy nhất, tạo khoá ký và đưa vào GitHub (cần `gh` đã đăng nhập):

```bash
scripts/setup-signing.sh
```

Sao lưu thư mục `~/MeetInk-signing`. Mỗi bản mới:

```bash
git tag v0.1.0 && git push origin v0.1.0
```

Push lên `main` chỉ build thử, không phát hành. Số tag phải lớn hơn bản đang cài thì app mới nhận là bản mới. Không sửa hay xoá tag đã phát hành, và repo phải để public.
