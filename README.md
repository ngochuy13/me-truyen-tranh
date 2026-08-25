# Mê Truyện Tranh (Flutter)

App đọc truyện tranh viết lại bằng **Flutter**, mô phỏng kiến trúc của
`me-truyen-chu` và lấy lại tính năng cốt lõi của app Electron cũ (download &
đọc offline, thư viện, lịch sử). Nguồn dữ liệu hiện có: **MangaDex** (REST công
khai, có bản tiếng Việt) và **TruyenQQ** (scraper HTML).

## Tính năng

App gồm **8 tab** (khai trong `lib/main.dart`):

| Tab | Có dữ liệu/backend thật? |
|-----|--------------------------|
| Tải truyện | ✅ hàng đợi + tiến độ |
| Mới cập nhật | ✅ backend nguồn (MangaDex/TruyenQQ) |
| Đọc online | ✅ full list offline (asset) |
| Thư viện | ✅ theo dõi + lịch sử |
| Đóng gói | 🟡 vỏ (chưa nối logic đóng gói) |
| Ảnh trùng | 🟡 vỏ (chưa nối logic quét trùng) |
| Plugin | ✅ quản lý nguồn |
| Cài đặt | ✅ theme, nguồn, dữ liệu |

- **Truyện mới**: danh sách truyện + tìm kiếm + bộ lọc (sắp xếp, trạng thái,
  ngôn ngữ vi/en) + cuộn vô hạn + đổi nguồn (MangaDex / TruyenQQ).
- **Chi tiết truyện**: bìa lớn, tác giả, thể loại, thống kê (lượt theo dõi, điểm),
  mô tả xem thêm, danh sách chương.
- **Danh mục**: full list **4.100 truyện (bản Việt)** từ MangaDex đóng gói sẵn
  trong app (`assets/data/manga_full_list.json`) — duyệt/tìm offline, bấm mở chi tiết.
- **Đọc truyện**: reader ảnh từng trang, phóng to, chuyển chương; **tự ưu tiên
  ảnh offline** nếu chương đã tải; **tự ghi tiến độ đọc**.
- **Tủ truyện**: theo dõi (heart) truyện yêu thích + **Tiếp tục đọc** theo lịch sử.
- **Tải xuống**: tải chương (từng chương / tất cả) về máy, **đọc offline**, hàng
  đợi tải kèm tiến độ.

## Yêu cầu & chạy
```bash
flutter pub get
flutter run -d macos    # hoặc -d chrome / -d <device>
```

## Kiểm tra
```bash
flutter analyze          # cổng bắt buộc — đang 0 lỗi
flutter test
flutter build web        # hoặc build khác nền tảng
```

## Cấu trúc
```
lib/
  main.dart              shell đa tab (8 tab, xem bảng dưới)
  services/offline_catalog.dart   nạp full list từ asset
  models/                manga, chapter, filter
  services/
    manga_api.dart       facade nguồn (MangaDex)
    mangadex/            backend MangaDex (list/detail/chapters/pages/stats)
    storage/             thư viện + lịch sử (file JSON local)
    download/            download manager + offline (ảnh lưu documents/)
  pages/                 home, detail, reader, library, downloads
  theme/                 tokens + glass light/dark theme
  widgets/               cover, tile, status views, load more, glass card
```

## Ghi chú (so với app Electron cũ)
- Phần **60+ scraper nguồn** và pipeline native (sharp/pdfkit/unrar để đóng
  CBZ/PDF) không port sang Flutter được — đây là backend Node + native libs.
- Source cũ Electron nằm ở `/tmp/manga-old-backup` (đã đưa ra ngoài repo) và
  trong lịch sử git.
- Dữ liệu download lưu tại thư mục documents của app (`manga/<mangaId>/<ch>`).
