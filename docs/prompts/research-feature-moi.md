# RESEARCH — Feature mới nên làm (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Research** / một phiên deep-research. Chỉ đọc + viết doc, **không sửa code**.

---

**CÂU HỎI:** app Mê Truyện Tranh (Manga Crawler) nên có thêm tính năng gì, và cái nào đáng làm trước?

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` (Electron 33 + React 19 + TS + Vite + Zustand).
**Sản phẩm phải nộp:** một file mới `docs/research-feature-<YYYY-MM-DD>.md`. Không đụng file code nào.

## Bước 1 — Chốt hiện trạng bằng cách ĐỌC CODE (không đoán)

Liệt kê tính năng app **đã có**, mỗi cái kèm file thật. Vùng cần đọc:

- `README.md` mục **"Màn hình đã dựng"** và mục **"Chưa nối lại (có trong backend, chưa có UI)"** — hai bảng này là bản đồ chính. **Nhưng chúng có thể lỗi thời**, phải đối chiếu với code (ví dụ màn **Đọc online** `src/screens/read/` đã có nhưng chưa nằm trong bảng).
- `src/screens/` — 8 màn: `download`, `latest`, `library`, `package`, `duplicates`, `plugins`, `settings`, `read`.
- `src/store/` — 11 store Zustand (`useQueueStore`, `useLibraryStore`, `useOnlineReadStore`, `usePackageStore`, `useDuplicateStore`…): store nào có nghĩa là luồng đó đã chạy thật.
- `src/types/electron-api.ts` — khai báo **toàn bộ kênh IPC** renderer đang dùng. So với **110** `ipcMain.handle` trong `electron/main.js`: **kênh nào backend có mà renderer chưa gọi = tính năng có sẵn, chỉ thiếu UI — đây là mỏ vàng chi phí thấp**, phải liệt kê ra bằng chứng cụ thể.
- `ARCHITECTURE.md` §11 (xử lý ảnh & DRM), §12 (đóng gói/chuyển đổi/dọn thư viện), §13 (đọc offline), §14 (dữ liệu lưu trên máy), §9 (hệ thống plugin JS).
- `electron/lib/connectors/index.js` (**61 site**) + cờ khả năng của từng connector: `supportsApiFetch`, `supportsLatestUpdates`, `supportsBulkScan`, `requiresCookie`.
- `src/styles/tokens.css` — token thiết kế, để đề xuất UI không phá hệ màu sẵn có.

**Một đề xuất trùng thứ app đã có = hỏng cả báo cáo.** Mỗi đề xuất bắt buộc có dòng "app đã có phần nào chưa?" dẫn file thật.

## Bước 2 — Nhìn ra ngoài

So với các app/công cụ cùng loại (Tachiyomi/Mihon, Kotatsu, HakuNeko, FMD2, Komga/Kavita, YACReader, CDisplayEx) — cái gì người đọc/người sưu tầm quen có mà app này thiếu. Nếu có tool tìm kiếm web thì dùng và **ghi nguồn + ngày** cho mỗi tuyên bố; không có tool thì nói rõ "theo trí nhớ, chưa verify" thay vì trình bày như sự thật.

## Bước 3 — Đề xuất 8–12 tính năng, mỗi cái đủ 6 ô

| Ô | Yêu cầu |
|---|---------|
| Người dùng được gì | 1 câu, tiếng người thường, không jargon |
| App đã có phần nào chưa | dẫn file thật + kênh IPC nếu backend đã có |
| Sẽ sửa ở đâu | file/thư mục cụ thể trong `src/` và/hoặc `electron/` |
| Chi phí | S (<1 buổi) / M (1–3 ngày) / L (>3 ngày) |
| Phụ thuộc | package nào trên npm, **có chạy trong Electron main/renderer không, có native binary không** (native → phải khai `asarUnpack`, phải build cho cả macOS arm64 lẫn Windows x64) — phải kiểm tra thật, cấm bịa tên package hoặc API |
| Rủi ro | RAM/đĩa, site chặn, Cloudflare, bản quyền, cần backend |

**App không có backend riêng của mày** — chỉ có Supabase nhúng (auth + edge function) và Google Sheets/Drive của bản gốc, `ARCHITECTURE.md` §10. Mọi thứ cần server mới (đồng bộ đa thiết bị, đẩy thông báo chương mới) phải nói thẳng là **cần dựng BE**, đừng vẽ như làm được ngay. Anon key Supabase nằm trong bundle → **không được tin client**, mọi ràng buộc quyền phải ở RLS.

Vùng để nghĩ (không giới hạn ở đây, và **không phải cái nào cũng đáng**):
- **Nối nốt cái backend đã có** (rẻ nhất): bulk scan, đổi tên hàng loạt, convert ảnh, MangaDex covers, ebook text reader (EPUB/PDF/MOBI), catalog + review cho Member, auto-update, backup.
- Theo dõi truyện + báo có chương mới · tải hàng loạt nhiều truyện một lần · **tải song song nhiều chương** (hiện hàng đợi chạy **tuần tự** vì cờ abort + kênh progress trong `main.js` là global — `ARCHITECTURE.md` §8.4) · tự dò domain mới khi site đổi tên miền · sức khoẻ connector (nút test hàng loạt, `testConnector` đã có) · quản lý thư viện kiểu Komga (metadata, tag, đọc tiếp) · đồng bộ tiến độ đọc · lọc/ẩn truyện đã tải đủ · xuất/nhập cấu hình + danh sách truyện · chợ plugin JS.

## Bước 4 — Xếp hạng và chốt

Xếp theo **giá trị / chi phí**, chọn **top 3**, và với mỗi cái viết một *spike*: làm gì trong <1 buổi để biết chắc nó khả thi (ví dụ: gọi thử kênh IPC có sẵn, dựng prototype một màn, đo thời gian tải một chương) và **tín hiệu nào coi là thất bại** để bỏ sớm.

## Cấm

- Cấm sửa code, cấm commit.
- Cấm bịa: package không tồn tại, kênh IPC không tồn tại, con số không đo. Không chắc thì ghi "chưa verify".
- Cấm đề xuất kiểu "thêm Redux/React Query" hay "viết lại kiến trúc/chuyển sang Tauri" — kiến trúc hiện tại phù hợp quy mô, đó không phải feature.
- Cấm đề xuất thứ làm app dễ ăn kiện hơn (mở rộng vượt Cloudflare, phát tán nội dung tải về). Rủi ro pháp lý đã ghi ở `ARCHITECTURE.md` §18 — nhắc thì được, đẩy tới thì không.
- Cấm danh sách 30 gạch đầu dòng chung chung. Ít mà chắc, có file thật, có chi phí thật.

**Trả lời bằng tiếng Việt.** Kết thúc bằng đúng 3 dòng: nên làm ngay cái gì, vì sao, và cái gì nên bỏ dù nghe hay.
