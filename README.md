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
| Plugin | ✅ quản lý nguồn + ẩn nguồn đã chết |
| Cài đặt | ✅ theme, nguồn, dữ liệu, thư mục lưu |

- **Truyện mới (Trang chủ)**: lưới bìa + hero carousel thu gọn khi cuộn + bộ
  lọc (sắp xếp, trạng thái, ngôn ngữ vi/en) + cuộn vô hạn + đổi nguồn.
- **Lưới ⇄ danh sách**: một nút đổi bố cục dùng chung cho Truyện mới / Tìm kiếm
  / Tủ truyện, **nhớ lựa chọn** qua các lần mở app.
- **Tìm kiếm**: search-as-you-type, lịch sử tìm, và "Đọc nhiều" khi query rỗng.
- **Chi tiết truyện**: bìa lớn, tác giả, thể loại, thống kê, mô tả xem thêm,
  danh sách chương, **thanh đọc ghim đáy** (Tiếp tục / Đọc từ đầu), và dòng
  **"Cùng tác giả"** (tự ẩn khi nguồn không hỗ trợ — không bao giờ làm sập màn).
- **Đọc truyện**: reader ảnh từng trang, phóng to, chuyển chương; **tự ưu
  tiên ảnh offline** nếu chương đã tải; **tự ghi tiến độ đọc**.
- **Thư viện**: theo dõi (heart) truyện yêu thích + **Tiếp tục đọc** theo lịch
  sử + **ô tìm trong tủ** (khớp cả tên truyện lẫn tên tác giả) khi tủ đã đông.
  Theo dõi / bỏ theo dõi có snackbar xác nhận kèm **Hoàn tác**.
- **Ẩn truyện khỏi "Tiếp tục đọc"**: lỡ mở thử một chương rồi bỏ thì vuốt
  trái cho nó rời danh sách — **ẩn chứ không xoá**, chỗ đọc dở còn nguyên,
  đọc lại là tự hiện ra. Thanh "Đang ẩn N truyện" + **Xem** luôn còn đó để
  lấy lại, snackbar có **Hoàn tác**, truyện đã ẩn không tính vào chấm đỏ
  "chương mới" và cũng không tốn lượt dò. Trạng thái ẩn **đồng bộ giữa các máy** theo dấu thời gian riêng của nó, tách khỏi dấu tiến độ: máy A đọc thêm còn máy B giấu thì giữ **cả hai** việc, và bỏ ẩn ở máy này không bị gói cũ của máy kia ẩn lại.
- **Chấm "N chương mới"**: truyện đang theo dõi tự dò định kỳ, ra chương mới thì
  hiện số ngay trên thẻ ở Tủ truyện; mở truyện ra là mốc "đã thấy" nhảy lên,
  không báo lại.
- **Tải xuống**: tải chương (từng chương / tất cả) về máy, đọc offline, hàng đợi
  kèm tiến độ, giữ lại qua restart.

## Giao diện & mobile

Cùng bộ token và cùng luật bố cục với [me-truyen-chu](../me-truyen-chu) — app
chuẩn của bộ:

- **Token tập trung** — `theme/tokens.dart` giữ `AppPalette` / `AppSpace` /
  `AppControl` / `AppMotion`; không có màu hay khoảng cách "chế" rải trong page.
- **Lưới bìa trên điện thoại là 2 cột** — `Breakpoints.coverColumns` tách hẳn
  khỏi `storyColumns` của app truyện chữ: app truyện *tranh* mà mỗi hàng một bìa
  thì màn dọc thành danh sách chữ và phải cuộn gấp đôi để xem cùng số truyện.
  Chỉ dưới 380px (cửa sổ chia đôi, màn ngoài máy gập) mới rơi về 1 cột. Ô hẹp
  được tỉ lệ cao hơn (`coverAspectRatio`), và thẻ bìa **tự bớt dòng** theo chiều
  cao đo được thay vì đoán trước — không tràn chữ ở đáy thẻ.
- **`ContentWidth(maxWidth: 1500)`** — màn siêu rộng không để lưới trải hết bề
  ngang; bìa phình to mà mắt phải quét cả gang tay mỗi hàng.
- **Skeleton dùng đúng tỉ lệ ô** của lưới thật, nên lúc dữ liệu về không có
  hàng nào nhảy vị trí.
- **Empty & error luôn có lối ra** — tủ rỗng → "Tìm truyện để đọc"; lọc không ra
  gì → "Xoá từ khoá"; mọi lỗi đều có "Thử lại".
- **Accessibility** — thẻ bìa và dòng danh sách gộp thành **một nhãn** cho trình
  đọc màn hình thay vì đọc rời từng mảnh trang trí.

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

**Ẩn nguồn đã chết**: site đóng cửa hoặc đổi tên miền thì bấm nút mắt ở tab
Plugin cho nó rời danh sách. Thanh "Đang ẩn N nguồn" + **Xem** luôn còn đó để
hiện lại, snackbar có **Hoàn tác**, và **không bao giờ ẩn được nguồn đang dùng**
— ẩn xong là hết đường đổi nguồn. Lựa chọn lưu trong `HiddenSourceStore` và
**đồng bộ giữa các máy**: mỗi lần giấu/hiện lại đóng một dấu thời gian riêng
cho nguồn đó, nên hai máy giấu hai nguồn khác nhau thì giữ cả hai, còn
giấu/hiện cùng một nguồn thì bên ra tay sau thắng — bỏ ẩn ở máy này không bị
máy kia ẩn lại ở vòng đồng bộ sau.

## Yêu cầu & chạy

```bash
flutter pub get
flutter run -d macos    # hoặc -d chrome / -d <device>
```

## Kiểm tra

```bash
dart format lib/ test/   # 0 khác biệt
flutter analyze          # cổng bắt buộc — đang 0 lỗi
flutter test             # 347 test (đơn vị + widget)
flutter test --tags live # test live nguồn (gọi mạng thật)
flutter build web        # hoặc build khác nền tảng
```

Smoke test dựng **cả hai bố cục** (lưới và danh sách) ở cả cỡ điện thoại lẫn
desktop — nhánh danh sách là cây widget khác hẳn nhánh lưới, chạy mỗi nhánh mặc
định thì tràn bố cục ở nhánh kia không ai thấy.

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
    storage/                 thư viện, lịch sử, search history, view_mode
                             (JSON/shared_prefs)
  pages/                     home, search, detail, reader, library, downloads,
                             package, duplicates, plugins, settings
  widgets/                   cover, tile, card, hero_carousel, detail_read_bar,
                             related_stories, status views, glass card, …
  theme/                     tokens + glass light/dark theme
  utils/                     responsive helpers (coverColumns, breakpoints)
```

## Ghi chú
- Phần **60+ scraper nguồn** và pipeline native (sharp/pdfkit/unrar để đóng
  CBZ/PDF) không port sang Flutter được — đây là backend Node + native libs.
- Source Electron cũ nằm ở `/tmp/manga-old-backup` (ngoài repo) và trong lịch
  sử git.
- Dữ liệu download lưu tại thư mục documents của app (`manga/<mangaId>/<ch>`).
- Các đề xuất / backlog theo dõi trong `docs/` (ledger chiến dịch).
