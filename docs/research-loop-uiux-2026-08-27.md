
## Tick 5 (cùng ngày) — vùng Đóng gói (#7)

**Đã xem:** `package_page.dart` (171→~208), `settings/cleanup_section.dart` (xoá CBZ), `storage_cleaner.dart` (deleteExports lọc đuôi `.cbz` — đúng, không xoá nhầm đồ người dùng).
**Sạch/lưu ý:** `_load` async ngoài build, nghe DownloadManager (IndexedStack không dựng lại), Loading/Empty/Error đủ 3 trạng thái. F3 `...map` non-lazy: danh sách manifest local nhỏ, tile nhẹ → đóng "không đáng làm".

**Phát hiện mới:**
- `UX-pkg-01` (S, ĐÃ SỬA) — "Xuất CBZ" không trạng thái đang chạy + nút không khoá → bấm hai phát hai luồng chồng đè; gói chương to im lặng dài. Fix `_exporting` khoá nút + spinner "Đang xuất…". Commit `4fa0ac2`.
- `UX-pkg-02` (M, ghi sổ) — `_export` đọc toàn bộ trang vào 1 Archive trong RAM rồi mới ghi, chương to ~trăm MB. Đề xuất: ZipFileEncoder trôi chảy. CHƯA ĐO.
- Ghi nhận: agent GOAL song song đang làm `UX-dl-02` (restart dựng task done từ manifest) ngay trên nhánh này — thấy diff không đụng, chờ agent commit.

**Không merge. Commit `4fa0ac2` chỉ chứa package_page (tránh nuốt đồ agent song song).**

**Vùng soi tick sau:** sau #7 còn Ảnh trùng (#8) chưa soi (duplicates_page 112). Đề cử **Ảnh trùng #8**.
