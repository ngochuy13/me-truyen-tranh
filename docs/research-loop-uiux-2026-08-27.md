
## Tick 5 (cùng ngày) — vùng Đóng gói (#7)

**Đã xem:** `package_page.dart` (171→~208), `settings/cleanup_section.dart` (xoá CBZ), `storage_cleaner.dart` (deleteExports lọc đuôi `.cbz` — đúng, không xoá nhầm đồ người dùng).
**Sạch/lưu ý:** `_load` async ngoài build, nghe DownloadManager (IndexedStack không dựng lại), Loading/Empty/Error đủ 3 trạng thái. F3 `...map` non-lazy: danh sách manifest local nhỏ, tile nhẹ → đóng "không đáng làm".

**Phát hiện mới:**
- `UX-pkg-01` (S, ĐÃ SỬA) — "Xuất CBZ" không trạng thái đang chạy + nút không khoá → bấm hai phát hai luồng chồng đè; gói chương to im lặng dài. Fix `_exporting` khoá nút + spinner "Đang xuất…". Commit `4fa0ac2`.
- `UX-pkg-02` (M, ghi sổ) — `_export` đọc toàn bộ trang vào 1 Archive trong RAM rồi mới ghi, chương to ~trăm MB. Đề xuất: ZipFileEncoder trôi chảy. CHƯA ĐO.
- Ghi nhận: agent GOAL song song đang làm `UX-dl-02` (restart dựng task done từ manifest) ngay trên nhánh này — thấy diff không đụng, chờ agent commit.

**Không merge. Commit `4fa0ac2` chỉ chứa package_page (tránh nuốt đồ agent song song).**

**Vùng soi tick sau:** sau #7 còn Ảnh trùng (#8) chưa soi (duplicates_page 112). Đề cử **Ảnh trùng #8**.

---

## Tick 6 — vùng Ảnh trùng (#8)

**Đã xem:** `duplicates_page.dart` (112), `models/manga.dart` (title non-null), `test/duplicates_page_test.dart` (4 test cho `findDuplicates`).
**Sạch 5/5 lăng kính — 0 phát hiện mới, 0 sửa code.**
- HIỆU NĂNG: `ListenableBuilder` chỉ rebuild nhánh này, `findDuplicates` O(n) chạy trong builder cho list local nhỏ; không `notifyListeners` dày. List `children:` non-lazy — giống F3 ở Đóng gói, danh sách nhỏ nên đóng "không đáng làm".
- ĐỘ BỀN: pure sync, không `initState`/Future; `Manga.title` non-null nên cha không thể crash `norm()`.
- UI: token đủ (`AppSpace`, `context.palette`, `textTheme`), `maxLines:1` + ellipsis, không hardcode màu.
- UX: Empty 2 trường hợp (tủ trống / không trùng) có lý do; tile chỉ đọc, không hành động phá huỷ.
- A11Y: không nút icon thiếu tooltip; dòng tiêu đề là text thật.
- Lưu ý (ngoài phạm vi, ko phải bug nguyên lý): màn chỉ báo trùng, chưa cho thao tác xử lý (so/ghép/xoá) — quyết định sản phẩm, không tự làm.

**Không merge, không commit code.** Vùng đề cử tick sau: quay lại vòng — vùng lâu chưa soi nhất là **Nguồn + Cài đặt (#6)**.
