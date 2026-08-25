# Mê Truyện Tranh (Flutter)

App đọc truyện tranh — **đang dựng lại bằng Flutter**. Codebase cũ (Electron + React +
Vite + TypeScript) đã được thay bằng project Flutter mới. Source cũ nằm trong backup
`/tmp/manga-old-backup` và trong lịch sử git, đề phòng cần tham khảo lại.

## Yêu cầu

- Flutter SDK ≥ 3.44 (stable)
- Dart SDK đi kèm

## Chạy

```bash
flutter pub get          # lấy dependencies
flutter run              # chạy trên thiết bị/emulator đã chọn
```

## Cấu trúc

```
lib/          # mã nguồn Dart chính (main.dart)
test/         # widget test
android/      # build Android
ios/          # build iOS
linux/        # build Linux
macos/        # build macOS
windows/      # build Windows
web/          # build Web
```

## Kiểm tra

```bash
flutter analyze          # static analysis — cổng bắt buộc trước khi commit
flutter test             # chạy test
```

## Ghi chú chuyển đổi

- Project name: `me_truyen_tranh`, org: `com.metruyentranh`.
- Backend crawler Node.js (sharp, cheerio, epub/pdf/zip…) **không chạy được trong
  Flutter** — cần thiết kế lại nếu muốn port sang bản di động/desktop Flutter.
- Docs cũ về kiến trúc Electron còn giữ tại `docs/` và `ARCHITECTURE.md` (chỉ để
  tham khảo, không còn khớp code hiện tại).
