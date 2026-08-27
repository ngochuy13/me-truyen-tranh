
## Loop tick 2026-08-27 (5) — vùng Đóng gói (#7), 1 sửa code + ghi nợ

### Đã sửa — **UX-pkg-01** (S, UX, đúng nguyên lý), **ĐÃ SỬA** (tick 5, commit `4fa0ac2`)
- "Xuất CBZ" không có trạng thái đang chạy + nút không khoá → bấm hai phát chạy hai luồng đọc file/ghi zip chồng đè; gói chương nhiều trang là im lặng dài. Fix: `_exporting` (key manga:chapter), khoá mọi nút khi đang xuất, nút đang gói hiện spinner "Đang xuất…". `package_page.dart:55-79,108-118,175-187`. analyze 0 · test 200 pass · format 0. Không merge.

### Ghi nhận song hành (KHÔNG phải việc tick này)
- `UX-dl-02` (Màn Tải trống sau restart) — **agent GOAL song song đang làm ngay trên nhánh này**: `download_manager.dart` init() dựng lại task `done` từ manifest (+3 test `download_manager_test.dart`). Thấy diff, không đụng — chờ agent kia commit. Không chép lại.

### Ghi nợ (chưa sửa, M/L)
- **UX-pkg-02** (M, HIỆU NĂNG/UX, CHƯA ĐO): `_export` đọc **toàn bộ** trang chương vào một `Archive` trong RAM (`for readAsBytes` + zip encode) rồi mới ghi file — chương to thì trăm MB trong bộ nhớ một lúc. Sửa đề xuất: ghi từng trang vào `ZipFileEncoder`/archive trôi chảy hoặc nén từng file, không giữ hết byte trong RAM. Cost M, chỉ ghi sổ.
- **F3** (Đóng gói non-lazy): `...chapters.map` dựng toàn tile — danh sách manifest local nhỏ (có vài chục), tile nhẹ; không đáng chuyển `.builder`. Kéo xuống mức "không làm".
