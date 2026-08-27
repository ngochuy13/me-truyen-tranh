# Loop UI/UX — tick 2026-08-27

**Vùng soi:** Nguồn (Plugin) + Cài đặt (#9, chưa soi trước). Literal "Đọc online (Catalog)" trong bảng vùng là tàn dư — bản Flutter không còn màn Catalog; nguồn được chọn ở Plugin (Nguồn). Đã cập nhật bảng vùng trong `docs/prompts/loop-ui-ux-performance.md:31-42`.

## Đã xem (sạch)
- `plugins_page.dart`: ListView lazy, `_switch` kiểm `context.mounted`, SnackBar báo chuyển nguồn, tile có maxLines/ellipsis tooltip — đạt.
- `settings/cleanup_section.dart`: lock cụm khi đang chạy, xác nhận trước xoá, `finally` trả lại nút, `mounted` sau await — đạt.
- `settings/collection_counters.dart`, `storage_folder_field.dart`, `theme_mode_field.dart`, `setting_tile.dart`: listener đúng, `SingleChildScrollView` chống tràn ngang trên màn hẹp, bộ chọn thư mục catch `MissingPluginException` + nói nguyên nhân — đạt.
- Ghi chú: Counters subscribe `DownloadManager` (notify nhiều) — vẫn là chỗ hợp lý vì count đổi do tiến độ hoàn thành.

## Phát hiện
- **UX-cat-01** (S, HIỆU NĂNG, đúng nguyên lý): rebuild lướt Cài đặt mỗi trang tải — `notifyListeners()` mỗi ảnh, Settings subscribe toàn `DownloadManager`. Ghi sổ, chưa sửa (cost M: tách notifier đếm-dần khỏi state tiến độ).
- **UX-cat-02** (S, ĐÃ SỬA): "Đã tải · N chương" dùng `tasks.length` = `_tasks` giữ cả task đã xong trong phiên → số cộng dồn sai. Fix: `installedCount` (manifest). analyze 0 · test 197/197 · format 0. Branch `uiux/cat-bai-va-cai-dat`, không merge.

## Tick 2 (cùng ngày) — vùng Thư viện (#5)

**Đã xem:** `library_page.dart`, `library_store.dart`, `history_store.dart`, `reader_progress_recorder.dart`, `manga_cover_cell.dart`.
**Sạch/lưu ý:** lưới lazily (SliverGrid builder), `_openDetail` reuse `DetailPage` (nạp lại chi tiết — reuse đã tồn tại, đóng U2 phía MangaApi), `_ContinueTile` đã maxLines/ellipsis, `_continue` fallback đúng theo chapter id, EmptyView giải thích đầy đủ, Loaded chờ cả 2 store.

**Phát hiện mới:**
- `UX-lib-01` (S, UX) — entry "Tiếp tục đọc" vẫn hiện dù bị xoá khỏi tủ. Quyết định sản phẩm → chưa sửa.
- `UX-lib-02` (S, HIỆU NĂNG) — tuyến Thư viện vẫn nạp chapters qua `fetchChapters` (đúng, vì cần lướt theo id + kẹp index chương mới).
- `UX-lib-03` (S, HIỆU NĂNG, CHƯA ĐO) — `HistoryStore.record` `await` writeMap toàn file mỗi lần đổi trang ở hot-path; việc lành gộp đã có (debounce recorder). Né chỗ B2 đang mở; chỉ ghi sổ.
**Không sửa gì tick này** (mọi phát hiện đều chạm GOAL đang mở hoặc đòi quyết định sản phẩm). Không commit code.

## Tick 3 (cùng ngày) — vùng Tải truyện (#6, chưa soi trước)

**Đã xem:** `downloads_page.dart` (214), `download_manager.dart` (383), `reader_page.dart` (209), `settings/cleanup_section.dart` (vòng xác nhận xoá hết).
**Sạch/lưu ý:** Downloads ListView lazy (`.separated`), progress bar có nhánh vô định khi `total==0`, icon-only có tooltip, EmptyView giải thích đủ hứa đủ. Xoá chương đơn là thao tác phá huỷ nhưng không có xác nhận, không hoàn tác, không undo — cân nhắc (tải lại được nên ít rủi ro, không đẩy nặng). Cleanup "Xoá chương đã tải" (đường xoá hàng loạt chính) đã có xác nhận — đạt.

**Phát hiện mới:**
- `UX-dl-01` (S, UX, đúng nguyên lý) — **ĐÃ SỬA**: nút "Đọc offline" trước gọi `api.fetchChapters` (mạng) chỉ để tìm index; đã tải mà mất mạng vẫn báo "Không mở được chương: SocketException…". Fix: ưu tiên đọc manifest qua `downloadedChapters()` (offline, mở index 0), nhánh API chỉ khi manifest chưa kịp cập nhật, tìm theo id + fallback chương đầu. Bỏ luôn nhánh im lặng `idx<0 return` cũ (downloads_page.dart:31) — thay snackbar. `downloads_page.dart:21-76`. Commit `8f9ce69`. analyze 0 · test 197 pass · format 0. Không push/merge.
- `UX-dl-02` (L, UX, CHƯA ĐO) — Downloads trống sau khởi động lại: `DownloadManager.init()` chỉ nạp manifest, không dựng `_tasks`; màn Tải truyện (đếm theo `_tasks`) chỉ hiện task trong phiên. Sau khi restart, chương tải xong nằm ở màn Đóng gói/Cài đặt chứ không thấy ở màn Tải. Sửa đề xuất: `init()` dựng 1 `DownloadTask(status: done)` cho từng mục manifest (chỉ để hiển thị), hoặc tách "danh sách chương xuống máy" khỏi `_tasks` (thêm getter riêng, không nuốt hàng đợi). Không sửa tick này (scope lớn).

**Vùng soi tick sau:** Reader (#3) — từ trước chỉ soi nửa (bars/chapter-end/strip), reader_page.dart:21-40 `_loadPages` tuyến offline-online còn mới đụng, đáng soi hiệu năng (rebuild/scope) + `textScaler`.

## Tick 3 (cùng ngày) — vùng Tải truyện (#6)

**Đã xem:** `downloads_page.dart`, `download_manager.dart`, model `DownloadTask`/`DownloadedChapter`/enum.
**Sạch/lưu ý:** `tasks.isEmpty → EmptyView` giải thích đầy đủ; `_TaskTile` maxLines/ellipsis cả 2 dòng + cả icon có tooltip (Đọc offline/Xoá); thanh tiến độ đã xử không-tổng (chạy vô định); `_cancelled`-server + `remove()` báo dừng trước khi xoá dir (B2/B4 ✓); `installedCount` mới dùng đúng nguồn.

**Phát hiện:**
- `UX-dl-01` (S, UX, **ĐÃ SỬA**): nút X trên task đã-tải xoá thẳng file chương không xác nhận → đã thêm AlertDialog cho task `done` (+ `mounted` sau await; queued/đang tải chỉ bỏ hàng đợi không cần hỏi). analyze 0 · test 197/197 · format 0. Branch `uiux/cat-bai-va-cai-dat`.

## Tick 4 (cùng ngày) — vùng Reader (#3)

**Đã xem:** `reader_page.dart` (209), `reader_strip.dart` (179), `reader_page_image.dart` (83), `reader_bars.dart` (203), `reader_chapter_end.dart` (52), `reader_chapter_sheet.dart` (76), `reader_progress_recorder.dart` (59).
**Sạch/lưu ý:** ListView.builder lazy + `ScrollCacheExtent.viewport(1.5)`, scroll listener đo trang sau khung hình + gộp 1 lần/frame, recorder gom 600ms + flush đổi chương/rời, KeyedSubtree chống rò GlobalKey, Semantics + tooltip đầy đủ, chrome FontSize cứng là cố ý (nổi trên ảnh). ReaderProgressRecorder chỉ `record()` — không touch (B2 xưa đóng).

**Phát hiện mới + sửa:**
- `UX-reader-01` (S, ĐÃ SỬA) — đóng U3: trang mạng lỗi có nút "Tải lại trang này" (nonce remount Cache). `reader_page_image.dart`.
- `UX-reader-02` (S, ĐÃ SỬA) — đóng nửa UI2: icon đã tải theo `p.online`. `reader_chapter_sheet.dart:60`.
- `UX-reader-03` (S, M/L, ghi sổ) — chrome FontSize 12/13/14 cứng (UI3); chấp nhận do nổi trên ảnh.
- Commit `ac1e5dc`. analyze 0 · test 197 pass · format 0. Không merge.

**Vùng soi tick sau:** Reader #3 đã xong kỹ. Xoay vòng theo bảng → **Nguồn (Plugin) #4** (chưa soi file `source/*` backend) hoặc **Đóng gói #7** (chưa soi). Đề cử **Đóng gói #7** — mảnh (package_page 171) + đã có Fuel F3 non-lazy chờ soi kỹ.
