# Mê Truyện Tranh (Flutter)

App đọc & tải truyện tranh viết bằng **Flutter**, mô phỏng kiến trúc của
`me-truyen-chu` và lấy lại các tính năng cốt lõi của app Electron cũ (download
& đọc offline, thư viện, lịch sử). Dữ liệu từ **nhiều nguồn truyện** (REST +
scraper HTML) — xem chi tiết ở mục [Nguồn dữ liệu](#nguồn-dữ-liệu).

## Tính năng

App gồm **7 tab** (khai trong `main.dart`), điều hướng bằng `NavigationRail`
trên màn rộng và drawer trên màn nhỏ:

| Tab | Trạng thái |
|-----|------------|
| Tải truyện | ✅ hàng đợi + tiến độ, giữ chương đã tải qua restart (manifest) |
| Mới cập nhật | ✅ danh sách truyện theo nguồn + bộ lọc |
| Thư viện | ✅ theo dõi + "Tiếp tục đọc" theo lịch sử |
| Đóng gói | 🟡 vỏ — xuất CBZ (chưa nối hết logic) |
| Ảnh trùng | ✅ quét & gom truyện trùng theo tiêu đề |
| Plugin | ✅ quản lý nguồn |
| Cài đặt | ✅ theme, nguồn, dữ liệu, thư mục lưu |

- **Truyện mới (Trang chủ)**: danh sách truyện + hero carousel thu gọn khi
  cuộn + bộ lọc (sắp xếp, trạng thái, ngôn ngữ vi/en) + cuộn vô hạn + đổi nguồn.
- **Tìm kiếm**: search-as-you-type, lịch sử tìm, và "Đọc nhiều" khi query rỗng.
- **Chi tiết truyện**: bìa lớn, tác giả, thể loại, thống kê, mô tả xem thêm,
  danh sách chương, **thanh đọc ghim đáy** (Tiếp tục / Đọc từ đầu), và dòng
  **"Cùng tác giả"** (tự ẩn khi nguồn không hỗ trợ — không bao giờ làm sập màn).
- **Đọc truyện**: reader ảnh từng trang, phóng to, chuyển chương; **tự ưu
  tiên ảnh offline** nếu chương đã tải; **tự ghi tiến độ đọc**.
- **Thư viện**: theo dõi (heart) truyện yêu thích + **Tiếp tục đọc** theo lịch sử.
- **Tải xuống**: tải chương (từng chương / tất cả) về máy, đọc offline, hàng đợi
  kèm tiến độ, giữ lại qua restart.

## Nguồn dữ liệu

Có **12 nguồn có backend chạy thật** trong Flutter:

| Nguồn | host | Kiểu |
|-------|------|------|
| MangaDex | api.mangadex.org | REST (có bản tiếng Việt) |
| TruyenQQ | truyenqqko.com | scraper HTML |
| FoxTruyen | foxtruyen2.com | scraper HTML |
| NetTruyenAR | nettruyenar.com | scraper HTML |
| NetTruyenGG | nettruyen.gg | scraper HTML |
| MangaBall | mangaball.net | scraper HTML (đa ngôn ngữ) |
| Comick | comick.live | REST (đa ngôn ngữ EN) |
| TruyenQQ.vn | truyenqq.com.vn | scraper HTML |
| TopTruyenZone2 | toptruyenzone10.com | scraper HTML |
| SuicaoDex | suicaodex.com | scraper HTML |
| ViviComic | vivicomic.com | scraper HTML |
| Yurineko | yurinekoz.com | scraper HTML |

Ngoài ra registry (`services/source/source_catalog.dart`) còn đăng ký **nhiều
nguồn placeholder** (đồng bộ ~61 site với app Electron cũ) để hiển thị/ghi nhận
lựa chọn; chỉ nguồn `hasBackend: true` mới cho người dùng chọn.

## Yêu cầu & chạy

```bash
flutter pub get
flutter run -d macos    # hoặc -d chrome / -d <device>
```

## Kiểm tra

```bash
flutter analyze          # cổng bắt buộc — đang 0 lỗi
flutter test             # đơn vị + widget
flutter test --tags live # test live nguồn (gọi mạng thật)
dart format .            # 0 khác biệt
flutter build web        # hoặc build khác nền tảng
```

## Cấu trúc

```
lib/
  main.dart                  shell đa tab (7 tab, xem bảng trên)
  models/                    manga, chapter, api_types, filter
  services/
    manga_api.dart           facade nguồn (cache list/detail/stats)
    source/                  SourceBackend hợp đồng + source catalog registry
    mangadex/ truyenqq/ comick/ foxtruyen/ mangaball/ nettruyen/
    suicaodex/ toptruyenzone2/ truyenqqvn/ vivicomic/ yurineko/   ← backend nguồn
    download/                download manager + offline (ảnh lưu documents/)
    storage/                 thư viện, lịch sử, search history (JSON/shared_prefs)
  pages/                     home, search, detail, reader, library, downloads,
                             package, duplicates, plugins, settings
  widgets/                   cover, tile, card, hero_carousel, detail_read_bar,
                             related_stories, status views, glass card, …
  theme/                     tokens + glass light/dark theme
  utils/                     responsive helpers
```

## Ghi chú
- Phần **60+ scraper nguồn** và pipeline native (sharp/pdfkit/unrar để đóng
  CBZ/PDF) không port sang Flutter được — đây là backend Node + native libs.
- Source Electron cũ nằm ở `/tmp/manga-old-backup` (ngoài repo) và trong lịch
  sử git.
- Dữ liệu download lưu tại thư mục documents của app (`manga/<mangaId>/<ch>`).
- Các đề xuất / backlog theo dõi trong `docs/` (ledger chiến dịch).
