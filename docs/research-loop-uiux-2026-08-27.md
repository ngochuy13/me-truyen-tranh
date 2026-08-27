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
