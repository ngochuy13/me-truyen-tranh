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
