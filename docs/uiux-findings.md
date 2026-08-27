# UI/UX findings — track Flutter (me-truyen-tranh)

> Sổ phát hiện UI/UX tích luỹ từ `SOI-UIUX` (PHA A của team-loop-goal). Mỗi phát hiện: lăng kính, file:line, mô tả, mức.
> Sổ này là **backlog phụ** — chỉ làm khi backlog chính (TONG-HOP-flutter.md) cạn hoặc mục đủ nặng để đổi hạng mục.
> Nguồn: PHA A tick 1 (2026-08-25) — soi vùng hạ tầng test / các màn bị smoke test dựng.

## Phát hiện mới

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| ~~F1~~ | HIỆU NĂNG | manga_api.dart:99-103 | ✅ **ĐÃ SỬA** 2026-08-27 — cache `fetchManga`/`searchManga` qua TtlCache (TTL 30s, key riêng theo source:filter/status:lang:page; search theo keyword:page). Thêm helper `_listCacheKey`/`_searchCacheKey`; `_invalidateCaches()` clear list cache khi đổi nguồn/lang. 7 test mới (`test/manga_api_list_cache_test.dart`). Analyze 0 · test pass · format 0. Commit `d95342c`. | S — ĐÃ ĐÓNG |
| F2 | HIỆU NĂNG | detail_page.dart:92-95 | `_downloadAll` lặp `for await _downloadChapter` tải mọi chương TUẦN TỰ, không gối nhau (D1 chỉ pool 4 trang/chương, không pool giữa chương). "Tải tất cả" 50 chương nối đuôi. | S — CHƯA ĐO |
| F3 | HIỆU NĂNG | package_page.dart:100 | `...chapters.map(...)` dựng toàn tile vào children ListView (non-lazy). Tác động thấp (list local nhỏ). | S — CHƯA ĐO |
| U1 | ĐỘ BỀN | detail_page.dart:251-256 | `_Header._loadStats` là Future async KHÔNG try/catch trong initState. MangaDex nuốt `ApiException` nhưng `SocketException` (mất mạng) thành unhandled async — treo/crash. Các `_load` khác đều có catch. | M — đúng nguyên lý |
| U2 | ĐỘ BỀN | home_page.dart:104; reader_page.dart:111 | `_error = e.toString()` hiện thô lên ErrorView. `SocketException` tiếng Anh kỹ thuật lọt thẳng từ Mangadex (không wrap). Màn "mất mạng" nói câu máy móc thay vì "Mất kết nối". | S — đúng nguyên lý |
| U3 | ĐỘ BỀN | reader_page_image.dart:79-88 | Trang ảnh lỗi chỉ icon `broken_image`, không nút retry; mạng chập chờn → ảnh vỡ vô cứu. | S — đúng nguyên lý |
| U4 | ĐỘ BỀN | library_page.dart:155-160; downloads_page.dart:42-47 | SnackBar `'Không mở được truyện: $err'` thô; `downloads_page.dart:31 if (idx<0) return` im lặng. | S |
| UI1 | UI | detail_page.dart:280 | `Text(m.title)` không maxLines/overflow — tiêu đề dài bọc tràn, đẩy lệch hàng stats; không ellipsis. | S — đúng nguyên lý |
| UI2 | UI | detail_page.dart:127, :422 | Màu hardcode `Colors.redAccent` (tim theo dõi), `Colors.green` (icon đã tải) — không qua token `p.online` dù tokens.dart đã khai online. Phá hệ token (sáng/tối giữ nguyên). | S — đúng nguyên lý |
| UI3 | UI | home_page.dart:215; reader_bars.dart:123; reader_chapter_end.dart:33,40 | `fontSize: 11/12/13/14` hardcode (bypass textTheme), không theo textScaler. | S — đúng nguyên lý |
| UI4 | UI | home_page.dart:370-386 | Chip `_FilterMenu` padding 6 + labelMedium → vùng bấm ~26-28px < 48dp. | S — đúng nguyên lý |
| UI5 | UI | detail_page.dart:377-385 | Nút "Xem thêm/Thu gọn" `tapTargetSize: shrinkWrap` + `minimumSize: Size.zero` → vùng chạm < 48dp. | S — đúng nguyên lý |
| UI6 | UI | tokens.dart:175-176; manga_cover.dart:42-43 | Bìa cố định 112x156 (MangaTile width/height cứng), không theo bề rộng/tỷ lệ; textScaler lớn + childAspectRatio 0.52/0.6 (home_page.dart:308) → chữ tràn/thu nhỏ. | M — CẦN ĐO |

## Đã ghi nhận, không sửa tick này (trạng thái gate)
- `screens_smoke_test.dart` đỏ 2 case Home/Detail: phân tích đọc-only cho thấy mock **khớp** scraper (fetchManga truyenqq /truyen-moi-cap-nhat → `_listHtml`; detail → `_detailHtml` h1 + 3 chương). Không tìm thấy lỗi production mà mock bắt được. 2 nghi vấn cần đo khi chạy: `_Header._loadStats` không catch (U1 trên), và test dùng `tester.pump()` nhạy timing. **Ngoài phạm vi T1** — để tick sau nếu còn đỏ thật.
- '$HOME' `_built = {0}` lazy-dựng tab (main.dart:129-132) — đã xử đúng, note.
- `storyColumns` <720 → 1 cột (responsive.dart:26-33) — đúng breakpoint, note.
- Reader NavigationRail/Chrome dùng `Flexible` tránh infinite width (reader_bars.dart:181-192) — đã handle, note.
- UI lăng kính cải thiện hơn kỳ vọng: A1 tooltip/Semantics đã đóng (detail AppBar, reader bars, downloads/catalog có tooltip; reader_strip.dart:157 Semantics toggle); token màu light/dark nhất quán; reader nền đen chữ trắng không lệch theme.

## PHA A tick N2 (engine NetTruyen, điều phối bên ngoài 2026-08-26) — nguồn thêm không đụng layout màn mới, 2 phát hiện mới

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| F5 | UX | download_manager.dart:238, :406-409 (đọc downloadImageHeaders lúc tải từng ảnh) | **Referer không chốt theo task tải.** `downloadImageHeaders()` đọc `ImageHeaders.instance.referer.value` toàn cục, bị `MangaApi._applyImageReferer` (manga_api.dart:178) ghi đè mỗi lần đổi nguồn — tại thời điểm tải từng ảnh, không phải lúc enqueue. Đổi nguồn khi hàng đợi còn chạy ⇒ ảnh còn lại tải bằng referer nguồn mới/null ⇒ 403. Có sẵn (truyenqq↔mangadex) nhưng dễ phơi hơn với 2 nguồn NetTruyen bắt buộc referer đúng origin. Ngoài phạm vi N2 → ghi nợ. | S — đúng nguyên lý |
| F6 | UI | screens_smoke_test.dart:79 (fakeApi chỉ tiêm truyenqq), :141 (screenTest Plugin) | Smoke test "Plugin" chỉ dựng 1 nguồn, không render 4 nguồn thật (`plugins_page.dart:40` / `home_page.dart:205`) → lỗi render riêng của 4-mục (host tràn/thứ tự/menu cao) không bị bắt. Ngoài phạm vi N2 → ghi nợ. | S — đúng nguyên lý |

## Loop tick 2026-08-27 — vùng Nguồn (Plugin) + Cài đặt, 1 phát hiện MỚI + 1 ĐÃ SỬA

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| UX-cat-01 | HIỆU NĂNG | download_manager.dart:227 (onPage), collection_counters.dart:23 | **Rebuild lướt `CollectionCounters` mỗi trang tải.** Settings subscribe `DownloadManager.instance`; `_downloadTask` call `notifyListeners()` mỗi trang (`onPage`) — trong lúc tải nhiều chương, màn Cài đặt (nếu đang mở) dựng lại 2 SettingTile x mỗi ảnh. Đúng nguyên lý, không đo được mức độ (Settings thường ít mở khi đang tải, và `_tasks.length` thay đổi hiếm). Sửa được (tách notifier đếm tải dần khỏi state tiến độ) nhưng cost M — chỉ ghi sổ. | S — đúng nguyên lý |
| UX-cat-02 | UX | collection_counters.dart:23; download_manager.dart | **Màn Cài đặt "Đã tải · N chương" đếm sai nguồn.** `tasks.length` = hàng đợi `_tasks` (giữ task **đã xong** trong phiên để Downloads hiển thị, không tự evict) → con số cộng dồn "đang tải + đã xong", không phải "chương đã tải trên đĩa". Giữa lúc undo/đóng lại app thì reset (manifest không lẫn), nhưng trong phiên hiển thị sai. Đã sửa: thêm `DownloadManager.installedCount` (= `_manifest.length`, con số bền theo manifest) + dùng nó. Branch `uiux/cat-bai-va-cai-dat`. analyze 0 · test 197/197 · format 0. | S — ĐÃ SỬA |
