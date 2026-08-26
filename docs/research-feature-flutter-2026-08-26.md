# Research — đề xuất tính năng (PHA A tick N2, 2026-08-26)

> Từ `SĂN-TÍNH-NĂNG` khi app đang thêm 10 nguồn (goal 2). Dùng cho tick **F** sau khi hạ tầng nguồn xong.

**Bối cảnh then chốt:** `MangaApi` là facade **một-nguồn-đang-chọn** (`_source`), không có cơ chế gộp nhiều nguồn; **không có runtime health / nguồn chết** (chỉ flag tĩnh `hasBackend`); **không fallback khi nguồn chết giữa chừng** — lỗi `ApiException` chỉ thành `_error` Home (`home_page.dart:97`) / SnackBar Detail (`detail_page.dart:69`). Referer ảnh là **đơn giá trị toàn cục** (`image_headers.dart`) — goal-10 đã kết luận không đủ.

## Đề xuất 1 — "Mới cập nhật" hợp nhất đa-nguồn (coverage) — nên làm trước
- **Người đọc:** chọn nhiều nguồn cùng lúc, một màn gộp truyện mới, gỡ trùng theo tên chuẩn hoá, card mang huy hiệu nguồn.
- **Đã có:** `home_page.dart` `_sourceMenu` (chọn đơn); `manga_api.dart` `fetchManga` (1 backend); `duplicates_page.dart` `findDuplicates`+`norm()` (gỡ trùng); model `Manga` `==` theo nguồn/id.
- **Sửa:** `manga_api.fetchMangaAcross(List<MangaSource>, filter)` (Future.wait trên `_factories`, key cache ghép nguồn); `home_page._sourceMenu` → multiselect + định nghĩa lại `_hasMore`/phân trang.
- **Chi phí:** M. **Phụ thuộc:** không package mới (optional `diacritic` chuẩn hoá tiếng Việt).
- **Rủi ro:** `home_page` chưa có unit test (chỉ smoke gián tiếp); phân trang đa-nguồn là chỗ dễ vỡ nhất.

## Đề xuất 2 — Giám sát sức khỏe nguồn + tự bỏ nguồn chết
- **Người đọc:** nguồn chết ghi nhận realtime (mạng/403/429/CDN), hiện xám + xếp cuối menu, nút thử lại.
- **Đã có:** `plugins_page.dart` (danh sách nguồn + pill Đang dùng); `truyenqq_source.dart` vòng `_mirrors` nội bộ; mẫu `LibraryStore`/`HistoryStore` (ChangeNotifier + `PersistFile`).
- **Sửa:** file mới `lib/services/source/source_health.dart`; bọc `_backend.*` trong try/catch ghi health; menu Home + plugins đọc sort/xám/badge.
- **Chi phí:** M. **Phụ thuộc:** không (dùng `PersistFile`).
- **Rủi ro:** đụng `plugins_page` + menu Home = **0 unit test** → kèm test store. Blast radius nhỏ.

## Đề xuất 3 — "Cùng truyện ở nguồn khác" + fallback khi nguồn chết giữa chừng
- **Người đọc:** mở truyện nguồn hiện chết/thiếu chương → nút "Mở bằng nguồn khác"; đọc chương fail → sẵn lựa chọn chuyển nguồn.
- **Đã có:** `detail_page._openReader`/`_downloadChapter` catch → SnackBar; `manga_api.searchManga`/`sources`; hợp đồng `SourceBackend` thống nhất; `findDuplicates` map tên.
- **Sửa:** `manga_api.findOnOtherSources(String title)` (looping `searchManga` trên sources ≠ hiện tại, lọc trùng); `detail_page` action nguồn khác; `reader_page` rẽ khi chương fail.
- **Chi phí:** M/L — to + giá trị nhất (fallback thật).
- **Rủi ro:** reader vùng 0 test; map tên dễ sai (dấu, trùng tên) → cần UI xác nhận, không tự nhảy; comick 429 cần throttle.

**Kết luận:** làm Đề xuất 1 trước (giải đúng bài toán độ phủ, tái dùng `findDuplicates`, đụng ít test hơn); Đề xuất 2 rẻ kế tiếp; Đề xuất 3 chờ backend mới để test thật.

## Batch 2 (PHA A điều phối bên ngoài, cùng tick N2) — không trùng Batch 1

**Đề xuất A — Đọc offline trọn vẹn: mở & "tiếp tục đọc" chương đã tải không cần mạng**
- Người đọc: máy bay/offline vẫn mở chương đã tải và nhảy "Tiếp tục đọc".
- Đã có: `download_manager` manifest `downloads.json`, `downloadedChapters()`/`localPages()`; reader nhánh offline `reader_page.dart:_loadPages`. Chưa có/đang sai: `downloads_page.dart:_open` + `library_page.dart:_continue` gọi `api.fetchChapters` từ mạng → đã tải vẫn không mở được offline.
- Sửa: lưu `number`/index vào `_meta` lúc `enqueue` + `localChapters(mangaId)`; 2 màn ưu tiên dữ liệu local, fallback mạng.
- Chi phí: S–M. Phụ thuộc: không package mới; mọi nền tảng. Rủi ro: thứ tự prev/next cần `number` lúc tải (migration manifest); downloads/library **0 test** (bù unit test `localChapters`).

**Đề xuất B — Lọc + sắp xếp offline (Danh mục) + tìm trong Thư viện**
- Người đọc: lọc thể loại/trạng thái/năm/điểm + sort trong Danh mục offline; ô tìm + sort Thư viện.
- Đã có: `offline_catalog.search` chỉ chứa tên; model `Manga` có `genres/status/year/rating` (`manga.dart:9-15`); `library_store.items`. Chưa có filter/sort.
- Sửa: `offline_catalog.dart` thêm `filter()`/`sort()` thuần; `catalog_page.dart` chips; `library_page.dart` tìm+sort.
- Chi phí: S–M. Phụ thuộc: không package. Rủi ro: 0 test vùng đó → tách hàm thuần + unit test.

**Đề xuất C — Trạng thái đọc từng chương + nút "đọc tiếp chương chưa đọc"**
- Người đọc: biết chương đã/đang/chưa đọc (kiểu Tachiyomi) + nhảy thẳng chương chưa đọc.
- Đã có: `history_store` (1 mục/truyện), `reader_progress_recorder`, `reader_chapter_sheet`/`detail_page._ChapterTile` hiện `isDownloaded`. Chưa có trạng thái đọc từng chương.
- Sửa: `read_state_store.dart` (PersistFile set `mangaId:chapterId` + tỷ lệ đọc); recorder.flush ghi "đã đọc"; badge trên sheet+detail.
- Chi phí: M. Phụ thuộc: không package. Rủi ro: detail/sheet 0 test → store thuần + unit test + migration ngầm "chưa đọc".

**Kết luận batch 2:** làm Đề xuất A trước (vá lỗi dễ gặp nhất, thuần local, tái dùng DownloadManager+nhánh offline đã có test).
