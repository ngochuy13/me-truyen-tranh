# TONG-HOP — track Flutter (me-truyen-tranh)

> Sổ trạng thái backlog tối ưu code/UI/UX cho **bản Flutter** (nhánh `nguon/domain-maintenance`, code ở `lib/`).
> Đây là sổ riêng cho track Flutter — **không dùng** `docs/TONG-HOP.md` (backlog thời Electron).
> Cập nhật sau mỗi mục: ✅/⏳ + số dòng thật + kết quả analyze/test/format.

- **Baseline (2026-08-25):** `flutter analyze` 2 info (curly_braces) · `flutter test` 6/6 pass · `dart format` bẩn 28/37 file · 35 file `.dart` (~4.8k dòng) · registry 62 nguồn, 2 backend thật (mangadex, truyenqq).

## Gate (định nghĩa hoàn thành)
1. `flutter analyze` → No issues. *(giữ sạch)*
2. `flutter test` → xanh; `truyenqq_live_test.dart` gọi mạng thật. *⚠️ 2026-08-25: `screens_smoke_test.dart` (mới, của phiên khác) đỏ 2 case — Home/Detail dựng test với MockClient. Không liên quan download, chưa xử.*
3. `dart format .` không còn diff.
4. Không file nào trong `lib/` > 400 dòng. *(vượt: detail_page 443, source_catalog 403; download_manager 340 ✓)*
5. Backlog dưới đây đóng hết.

## Backlog
| Mục | Mô tả | Trạng thái | Ghi chú / bằng chứng |
|-----|-------|-----------|----------------------|
| **F1** | `dart format .` — 29 file lệch format. | ✅ 2026-08-25 | `dart format .` (29 file), dọn 2 info lint `curly_braces` (home_page:228, library_store:27). Kết quả: analyze **No issues**, test 6/6, format 0 changed. Commit `5f161b6`. |
| **X1** | README bảng tab lạc hậu: ghi 4 tab, `main.dart` thật 8 tab. | ✅ 2026-08-25 | Thêm bảng 8 tab, ghi tab vỏ (Đóng gói/Ảnh trùng), cập nhật nguồn MangaDex/TruyenQQ. Commit `40ed8db`. |
| **P1** | `PageController` tạo mới trong `build()` reader_page:140 → rò rỉ + giật. | ✅ 2026-08-25 | Thành State field + dispose; jump sau frame khi đổi chương. Branch `opt/p1-pagecontroller` `dc40e60`. analyze 0, test 6/6. |
| **P2** | `detail_page` chapter list dùng `..._map` build toàn bộ tile (không lazy). | ✅ 2026-08-25 | `ListView` → `CustomScrollView` + `SliverList.builder` (tile built on-demand). Branch `opt/p2-chapter-lazy`. analyze 0, test 6/6, build OK. |
| **P3** | `manga_cover` decode ảnh full-size (1000px+) vào RAM từng ô lưới. | ✅ 2026-08-25 | Thêm `memCacheWidth` = cỡ hiển thị × devicePixelRatio. Không đụng reader (decode riêng, cần nguyên cỡ). Branch `opt/p3-cover-decode`. analyze 0, test 6/6. |
| **A1** | `Semantics` = 0; reader + nút icon thiếu nhãn đọc được / tooltip. | ✅ 2026-08-25 | `Semantics` toggle controls trong reader + tooltip 5 nút only-icon (menu, clear search, reader back/prev/next). Branch `opt/a1-semantics`. analyze 0 (toàn repo), test 6/6, build OK. |
| **U1** | Phân trang chỉ ở home_page; catalog/library/downloads chưa có. | ✅ 2026-08-25 | Khảo sát: catalog dùng asset offline, library/downloads list cục bộ nhỏ — **không màn nào gọi mạng ngoài home_page**; không có gì để làm (đóng, không code). |
| **U2** | `MangaApi` không cache; rời chi tiết rồi quay lại là gọi mạng lại. | ✅ 2026-08-25 | Thêm `TtlCache` (detail 60s/chapters 60s/stats 120s) key theo sourceId, clear khi đổi nguồn + 4 unit test. Branch `opt/u2-cache`. analyze 0, test 10/10. |
| **D1** | Tải chương tuần tự (`_processLoop` + `for` trang). | ✅ 2026-08-25 | Thêm concurrency pool (4 trang song song trong chương, không nhiều chương cùng lúc). Branch `opt/d1-parallel-download`. analyze 0, test 10/10. |
| **D2** | `manga_source.dart` 444 dòng nhưng 60/62 nguồn là placeholder. | ✅ 2026-08-25 | Tách metadata ra `source_catalog.dart` (`sourceCatalog` const + `MangaSource`), `manga_source.dart` re-export — còn **49 dòng** (từ 444). Branch `opt/d2-source-catalog`. analyze 0, test 10/10, build OK. |
| **B1** | Tải xuống không gửi `Referer` → 403 TruyenQQ. | ✅ 2026-08-25 | `_downloadToFile` gửi `downloadImageHeaders()` (đọc `ImageHeaders.instance.referer`). Commit `3510b2a`. |
| **B2** | Tiến độ tải nhảy lùi (pool xong lệch thứ tự, gán theo index). | ✅ 2026-08-25 | `downloadPages` đếm số trang **đã xong** (`++done`), gọi `onPage(done)` — không theo index. Commit `e4e87db`. |
| **B4** | Không huỷ được download đang chạy. | ✅ 2026-08-25 | Thêm `_cancelled` Set + `shouldCancel`, `remove()` báo dừng trước khi xoá dir. Commit `e4e87db`. |
| **T1** | Test gọi mạng thật trong suite mặc định → mất mạng là cả suite đỏ, không phân biệt lỗi code với lỗi mạng. | ✅ 2026-08-25 | `test/truyenqq_live_test.dart`: named-arg `tags: ['live']` vào đúng 2 test live (test_api 0.7.11 chặn @Tags cấp test → dùng named-arg); tạo `dart_test.yaml` skip tag live. Test registry `:9-12` không tag. Suite offline **+86 ~2 pass** (2 live skip), chạy live thật `--tags live --run-skipped` **+2 pass**. NOTE: trạng thái thô trên nhánh `test/t1-tag-live` đang bị session ngoài gộp đè (xem team-loop-state). |
| **T2** | Store chưa có test (`HistoryStore`/`LibraryStore`). | ✅ 2026-08-26 | `resetForTest()` seam + `history_store_test.dart` (5 test) + `library_store_test.dart` (4 test). Commit `8fc5ede`. |
| **R1** | Tải ảnh không retry — lỗi một phát hỏng cả chương. | ✅ 2026-08-26 | `downloadToFile` retry 3 lần/lỗi thoáng qua (status≥500/429/exception); tách `download_network.dart`. Commit `cfa17d1`. |
| **S1** | File vượt trần 400 dòng. | ✅ 2026-08-26 | detail_page 444→233 (+detail_header/description/chapter_tile); source_catalog 406→193 (+source_catalog_entries). Không file lib >400. Commit `b86c725`. |
| **N3** | Thêm nguồn `foxtruyen` (engine TruyenQQ tham số hoá). | ✅ 2026-08-26 | `TruyenQQBase` + `FoxTruyenBackend`, search token CSRF, offline+live test. Commit `b369692`. |

## Tab hiện tại (X1 reference)
8 tab trong `lib/main.dart`: **Tải truyện · Mới cập nhật · Đọc online · Thư viện · Đóng gói · Ảnh trùng · Plugin · Cài đặt**.
- Có dữ liệu/backend thật: Mới cập nhật (Home), Đọc online (Catalog), Thư viện (Library), Plugin, Cài đặt, Tải truyện (Downloads).
- Vỏ (cần kiểm chứng tiếp): Đóng gói (PackagePage), Ảnh trùng (DuplicatesPage).
