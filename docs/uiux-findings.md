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

## Loop tick trong ngày 2026-08-27 (2) — vùng Thư viện (#5), 3 phát hiện

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| UX-lib-01 | UX | library_page.dart:118 (`_continue`) | Index lịch sử đã có fallback đúng theo chương id (`_openDetail` ít dùng — Tiếp tục đọc mở thẳng Reader). Cột "Tiếp tục đọc": nếu truyện bị **xoá khỏi tủ**, entry history **vẫn hiện** và mở thẳng Reader (manga chỉ cần id+title+cover từ history) — ý định không rõ, có thể muốn "xoá khỏi tủ thì ẩn luôn dòng tiếp tục", hoặc vẫn giữ. Chưa sửa — quyết định sản phẩm, cần hỏi. | S — CHƯA ĐO (quyết định sản phẩm) |
| UX-lib-02 | HIỆU NĂNG | library_page.dart:107-108, :119; reader progress recorder | `_continue(...)` gọi `api.fetchChapters` — ĐÚNG (cần lướt danh sách tìm chapter-id + kẹp index khi nguồn ra chương mới đã có lời trong comment). Ngược lại `ReaderPage` skeleton (`_openDetail`, manga `id` thôi) **tự fetch chapters trong initState** → mở tủ-truyện lướt 1 tuyến nhưng vẫn nạp chapters + đọc-local theo manga-id. (Cùng dạng TtlCache khác màn — đã đóng U2 phía `MangaApi`, không phải là request lặp lỗi.) Phát hiện mảnh, ghi sổ. | S — CHƯA ĐO |
| UX-lib-03 | HIỆU NĂNG | history_store.dart:87-98; reader_progress_recorder.dart:53 | `HistoryStore.record` gọi `_save()` (writeMap **toàn file**) ⇒ **mỗi lần đổi trang** mở lên `notifyListeners` → `_Root` (main.dart:69 area) + `LibraryPage` (Listenable.merge) re-`build` lướt trong lúc đọc, kéo theo nạp lại `HistoryStore.fromStore`. (Recorder vẫn ghi có gom — debounce 600ms + flush đổi chương/rời; B2 progress nhảy lùi đang mở trong TONG-HOP liên quan recorder, KHÔNG đụng.) Ghi sổ, việc lành gộp đã có sẵn — né vì song song hẹn (B2 progress recorder). Sửa đề xuất: `record` thành sync (dùng một task `_save` bất đồng bộ gom) để không `await` I/O trong hot-path. | S — CHƯA ĐO |

## Loop tick 2026-08-27 (3) — vùng Tải truyện (#6), 2 phát hiện

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| UX-dl-01 | UX | downloads_page.dart:21-76 | **"Đọc offline" trước gọi `api.fetchChapters` (mạng) chỉ để tìm index** — đã tải về máy mà mất mạng vẫn báo "Không mở được chương: SocketException…". Đã sửa: ưu tiên đọc manifest qua `downloadedChapters()` (offline, mở index 0), nhánh API chỉ khi manifest chưa kịp tick; tìm theo id + fallback chương đầu. Bỏ luôn `if (idx<0) return` im lặng (trùng U4) → snackbar. Commit `8f9ce69`. Branch `uiux/cat-bai-va-cai-dat`. analyze 0 · test 197 pass · format 0. | S — ĐÃ SỬA |
| UX-dl-02 | UX | download_manager.dart:103-119 (init) | **Màn Tải truyện trống sau khởi động lại app.** `init()` chỉ nạp manifest, không dựng `_tasks`; Downloads đếm/hiển thị theo `_tasks` nên chỉ thấy task trong phiên. Chương tải xong sau restart nằm ở Đóng gói/Cài đặt chứ không ở màn Tải — người dùng tưởng mất. Sửa đề xuất: `init()` dựng task(done) từ manifest chỉ để hiển thị, hoặc tách getter "chương đã xuống" khỏi `_tasks`. M/L — chỉ ghi sổ. | L — CHƯA ĐO |

## Loop tick trong ngày 2026-08-27 (3) — vùng Tải truyện (#6), 1 phát hiện ĐÃ SỬA

> Ghi chú: TONG-HOP cho thấy mọi mục GOAL đã ✅ đóng (B1/B2/B4/T1/T2/R1/S1/N3); danh sách "GOAL đang mở" trong prompt loop là lạc hậu. B3 thuộc `duplicates_page`, không phải vùng này.

| ID | Lăng kính | file:line | Mô tả | Mức |
|----|-----------|-----------|-------|-----|
| UX-dl-01 | UX | downloads_page.dart:128 (onRemove→`dm.remove`) | **Xoá chương đã tải từ màn Tải xuống là thao tác phá huỷ không xác nhận.** Nút X → `dm.remove()` gỡ file ảnh thật khỏi đĩa + manifest (B4 đã cho huỷ đúng task). Task `done` xoá thẳng mà không hỏi, không hoàn tác. Đã sửa: task `done` hỏi `AlertDialog` ("Xoá chương đã tải?", không hoàn tác được, vẫn đọc online); queued/downloading/error (chỉ bỏ khỏi hàng đợi, không phá file) vẫn xoá thẳng. Reuse pattern xác nhận của CleanupSection. Branch `uiux/cat-bai-va-cai-dat`. analyze 0 · test 197/197 · format 0. | S — ĐÃ SỬA |

## Loop tick 2026-08-27 (4) — vùng Reader (#3), 2 sửa code + 1 ghi sổ

### Đã sửa (commit `ac1e5dc`, branch `uiux/cat-bai-va-cai-dat`, analyze 0 · test 197 pass · format 0)
- **UX-reader-01** (S, UX, đúng nguyên lý) — đóng **U3**: `reader_page_image.dart` trang mạng lỗi thành nút refresh "Tải lại trang này" (bấm `setState` tăng nonce → remount `CachedNetworkImage` qua `ValueKey`, tải lại). Ngoại tuyến (`Image.file`) không có nút (không tải ảo được).
- **UX-reader-02** (S, UI, đúng nguyên lý) — đóng nửa **UI2**: `reader_chapter_sheet.dart:60` icon "đã tải" dùng `p.online` thay `Colors.green`. (Nửa còn lại `detail_page.dart:127` `redAccent` vẫn mở.)
- **UX-reader-03** (S, UX) — [CHƯA SỬA, ghi sổ] `reader_chapter_end.dart:33,40` font `14/13` hardcode + `reader_bars.dart:124` `fontSize:12` (đã liệt kê sẵn trong UI3). Không kéo textScaler vì chrome nổi trên ảnh cần cỡ cố định đọc được; đã có comment lý do. M/L.
