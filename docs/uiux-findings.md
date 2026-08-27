
## Loop tick 2026-08-27 (6) — vùng Ảnh trùng (#8): sạch, 0 phát hiện / 0 sửa

### Tick 6
- **Sạch 5/5 lăng kính** — `duplicates_page.dart` (112), `models/manga.dart`, `test/duplicates_page_test.dart` (4 test cho `findDuplicates`). Không phát hiện mới, không sửa code, không commit.
- Lưu ý (quyết định sản phẩm, ghi để tick sau cân nhắc): màn báo trùng nhưng chưa có thao tác xử lý trùng (so/ghép/xoá).

## Loop tick 2026-08-27 (5) — vùng Đóng gói (#7), 1 sửa code + ghi nợ

### Đã sửa — **UX-pkg-01** (S, UX, đúng nguyên lý), **ĐÃ SỬA** (tick 5, commit `4fa0ac2`)
- "Xuất CBZ" không có trạng thái đang chạy + nút không khoá → bấm hai phát chạy hai luồng đọc file/ghi zip chồng đè; gói chương nhiều trang là im lặng dài. Fix: `_exporting` (key manga:chapter), khoá mọi nút khi đang xuất, nút đang gói hiện spinner "Đang xuất…". `package_page.dart:55-79,108-118,175-187`. analyze 0 · test 200 pass · format 0. Không merge.

### Ghi nhận song hành (KHÔNG phải việc tick này)
- `UX-dl-02` (Màn Tải trống sau restart) — **agent GOAL song song đang làm ngay trên nhánh này**: `download_manager.dart` init() dựng lại task `done` từ manifest (+3 test `download_manager_test.dart`). Thấy diff, không đụng — chờ agent kia commit. Không chép lại.

### Ghi nợ (chưa sửa, M/L)
- **UX-pkg-02** (M, HIỆU NĂNG/UX, CHƯA ĐO): `_export` đọc **toàn bộ** trang chương vào một `Archive` trong RAM (`for readAsBytes` + zip encode) rồi mới ghi file — chương to thì trăm MB trong bộ nhớ một lúc. Sửa đề xuất: ghi từng trang vào `ZipFileEncoder`/archive trôi chảy hoặc nén từng file, không giữ hết byte trong RAM. Cost M, chỉ ghi sổ.
- **F3** (Đóng gói non-lazy): `...chapters.map` dựng toàn tile — danh sách manifest local nhỏ (có vài chục), tile nhẹ; không đáng chuyển `.builder`. Kéo xuống mức "không làm".

## Loop tick 2026-08-27 (6) — vùng Ảnh trùng (#8, vỏ), 1 test mới + ghi nợ

### Đã xem: `pages/duplicates_page.dart` (113 dòng, vỏ — gom theo tiêu đề chuẩn hoá, không so ảnh). 5 lăng kính: không Future/async, đọc `LibraryStore.items` trong `ListenableBuilder` đúng quy ước, `findDuplicates` hàm thuần test được, không gọi mạng, maxLines/overflow ổn.

### ĐÃ SỬA — **UX-dup-03** (S, test) — `findDuplicates` chưa có test. Thêm `test/duplicates_page_test.dart` (4 case: rỗng, không trùng, trùng chuẩn hoá hoa/thường + khoảng trắng, nhiều nhóm tách riêng). Commit `f67f5f7`. analyze 0 · test 204 pass · format 0. Không merge.

### Nợ feature (đã hỏi chủ repo, KHÔNG sửa trong tick) — **UX-dup-01** (M, UX, CHƯA ĐO): màn Ảnh trùng chỉ hiện "N bản"/nhóm trùng mà không cho thấy/đối chiếu/chọn từng mục để giữ/xoá. Chủ repo chọn biến vỏ thành **tính năng gộp/merge**: chọn bản giữ, gộp/xoá bản trùng (có xác nhận). Đây là feature — thuộc `SĂN-TÍNH-NĂNG`/research, KHÔNG làm trong tick soi loop. Đóng mục UI/UX, chuyển đề xuất tính năng (sổ `docs/research-feature-*`).
