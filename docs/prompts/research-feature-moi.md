# RESEARCH — Feature mới nên làm (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Research** / một phiên deep-research. Chỉ đọc + viết doc, **không sửa code**.

---

**CÂU HỎI:** app Mê Truyện Tranh (Flutter) nên có thêm tính năng gì, và cái nào đáng làm trước?

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · **nhánh `main`** · code ở `lib/` ngay tại root (37 file `.dart`, ~5.1k dòng).
**Sản phẩm phải nộp:** một file mới `docs/research-feature-flutter-<YYYY-MM-DD>.md`. Không đụng file code nào.

## ⚠️ Đọc trước, kẻo nghiên cứu nhầm app

Repo này **từng là app Electron** (Manga Crawler 3.0.14: 61 connector, 110 IPC handler, React 19). Bản đó **đã bị thay hẳn bằng Flutter**; code Electron chỉ còn trong lịch sử git (`a84aaf8` trở về trước).

- **`ARCHITECTURE.md` vẫn là tài liệu app Electron.** Cực kỳ hữu ích — nó là **danh sách tính năng bản gốc đã chạy được**, tức kho ý tưởng đã kiểm chứng, và là spec để port. Nhưng **đừng nhầm nó là mô tả code hiện tại**: mọi câu "app đã có X" phải dẫn file `.dart` thật.
- **`docs/research-feature-2026-08-24.md` và `docs/TONG-HOP.md` là tài liệu thời Electron** — đọc để khỏi lặp phân tích, nhưng kết luận (kênh IPC, store Zustand, màn React) **không áp dụng**.
- **`docs/TONG-HOP-flutter.md`** là sổ trạng thái thật của bản Flutter — đọc để biết vừa làm xong những gì.
- Khoảng cách Electron → Flutter là mỏ đề xuất lớn nhất, nhưng phải nói thật về chi phí: Flutter **không có** Node native (`sharp`, `node-unrar-js`, `pdfkit`, `epub2`), nhiều tính năng bản gốc **không port thẳng được** — phải tìm package Dart tương đương hoặc bỏ.

## Bước 1 — Chốt hiện trạng bằng cách ĐỌC CODE (không đoán)

Liệt kê tính năng app **đã có**, mỗi cái kèm file thật. **Với mỗi màn phải nói rõ: chạy thật, hay mới là vỏ.** Vùng cần đọc:

- `lib/main.dart` — shell **8 tab**: Tải truyện · Mới cập nhật · Đọc online · Thư viện · Đóng gói · Ảnh trùng · Plugin · Cài đặt.
- `lib/pages/` — 10 màn: `home`, `catalog`, `detail`, `reader`, `library`, `downloads`, `package`, `duplicates`, `plugins`, `settings`.
  **Cẩn thận, sổ hiện có ghi sai chỗ này:** `package_page.dart` **xuất CBZ thật** (`archive` + `ZipEncoder`, dòng 38-52), không phải vỏ; còn `duplicates_page.dart` mang tên "Ảnh trùng" nhưng thực tế chỉ **so tiêu đề truyện đã chuẩn hoá**, không hề so ảnh (bản Electron quét theo hash ảnh). Tự đọc code mà kết luận, đừng tin sổ.
- `lib/services/manga_api.dart` — facade + `TtlCache` (detail 60s / chapters 60s / stats 120s); `lib/services/ttl_cache.dart`.
- `lib/services/source/source_catalog.dart` — **62 nguồn**, nhưng `hasBackend: true` **chỉ 2** (`mangadex`, `truyenqq`; xem `manga_api.dart:17-19`). **Con số này là bối cảnh quan trọng nhất của mọi đề xuất** — đề xuất tính năng dựa trên "nhiều nguồn" mà quên 60 nguồn kia chưa chạy là hỏng.
- `lib/services/download/download_manager.dart` (307 dòng) — hàng đợi tuần tự theo chương, **pool 4 luồng cho các trang trong một chương**. Chưa có huỷ, chưa có retry.
- `lib/services/storage/` — `history_store`, `library_store`, `persist`; `lib/services/theme_store.dart`; `lib/services/offline_catalog.dart` (nạp `assets/data/manga_full_list.json`, 1.4MB / ~4.100 truyện).
- `lib/widgets/` — `manga_card`, `manga_tile`, `manga_cover`, `glass_card`, `load_more_footer`, `status_views`; `lib/theme/tokens.dart`; `lib/utils/responsive.dart`.
- `pubspec.yaml` — dependency hiện có: `http`, `cached_network_image`, `shared_preferences`, `path_provider`, `archive`, `html`. **Không có** state-management lib, không DB, không Firebase.
- `test/` — **3 file, 10 test**. Độ phủ gần như bằng không: `DownloadManager`, `HistoryStore`, `LibraryStore` **không có test nào**. Nếu đề xuất nào làm tăng rủi ro ở mấy chỗ đó, phải nói ra.

**Một đề xuất trùng thứ app đã có = hỏng cả báo cáo.** Mỗi đề xuất bắt buộc có dòng "app đã có phần nào chưa?" dẫn file `.dart` thật.

## Bước 2 — Nhìn ra ngoài

So với app đọc/tải truyện tranh khác (Tachiyomi/Mihon, Kotatsu, Komga/Kavita, HakuNeko, YACReader) **và với chính bản Electron trong `ARCHITECTURE.md`** — cái gì người đọc quen có mà bản Flutter này thiếu. Nếu có tool tìm kiếm web thì dùng và **ghi nguồn + ngày** cho mỗi tuyên bố; không có tool thì nói rõ "theo trí nhớ, chưa verify" thay vì trình bày như sự thật.

## Bước 3 — Đề xuất 8–12 tính năng, mỗi cái đủ 6 ô

| Ô | Yêu cầu |
|---|---------|
| Người đọc được gì | 1 câu, tiếng người thường, không jargon |
| App đã có phần nào chưa | dẫn file `.dart` thật |
| Sẽ sửa ở đâu | file/thư mục cụ thể trong `lib/` |
| Chi phí | S (<1 buổi) / M (1–3 ngày) / L (>3 ngày) |
| Phụ thuộc | package nào trên **pub.dev**, **có chạy trên iOS/Android/macOS/Windows/Web không** — repo có đủ 5 thư mục nền tảng nên phải kiểm tra thật, nhất là plugin cần native. Cấm bịa tên package hoặc API. |
| Rủi ro | pin/RAM/dung lượng đĩa, site chặn, cần Referer, bản quyền, cần backend, **và: có đụng vùng 0 test không** |

**App không có backend riêng** — không Firebase, không Supabase, không tài khoản; mọi thứ lưu bằng `shared_preferences` + `path_provider` trên máy. Tính năng cần server (đồng bộ đa thiết bị, đẩy thông báo chương mới) phải nói thẳng là **cần dựng BE**, đừng vẽ như làm được ngay.

Vùng để nghĩ (không giới hạn ở đây, và **không phải cái nào cũng đáng**):
- **Port nốt từ bản Electron** (`ARCHITECTURE.md` là spec): quét ảnh trùng **thật** (theo hash ảnh, không phải theo tên), đổi tên hàng loạt, xuất PDF, đọc file CBZ/PDF có sẵn trên máy, plugin JS tự thêm nguồn.
- Theo dõi truyện + báo có chương mới · huỷ/tạm dừng download · tự nhảy mirror khi domain chết · sao lưu/khôi phục thư viện + lịch sử · đọc liên tục (webtoon strip) vs từng trang · tải trước chương kế · lọc/ẩn truyện đã đọc xong · tìm kiếm gộp nhiều nguồn (**chỉ có nghĩa khi đã có >2 backend**).

## Bước 4 — Xếp hạng và chốt

Xếp theo **giá trị / chi phí**, chọn **top 3**, và với mỗi cái viết một *spike*: làm gì trong <1 buổi để biết chắc nó khả thi (gọi thử package, dựng prototype một màn, đo thời gian/RAM khi tải một chương) và **tín hiệu nào coi là thất bại** để bỏ sớm.

Trả lời thẳng một câu trong báo cáo, **có lý do, đừng né**: giữa **port thêm nguồn** (60/62 đang là placeholder), **vá chỗ đang hỏng** (tải xuống chưa gửi Referer, chưa huỷ được, chưa retry, gần như không có test) và **thêm tính năng mới** — cái nào đáng trước?

## Cấm

- Cấm sửa code, cấm commit.
- Cấm bịa: package không tồn tại, API không tồn tại, con số không đo. Không chắc thì ghi "chưa verify".
- Cấm đề xuất kiểu "thêm Riverpod/Bloc" hay "viết lại kiến trúc" — kiến trúc hiện tại (`setState` + `ValueNotifier` + `ChangeNotifier`) phù hợp quy mô 5.1k dòng, đó không phải feature.
- Cấm đề xuất thứ làm app dễ ăn kiện hơn (vượt Cloudflare, phát tán nội dung tải về).
- Cấm danh sách 30 gạch đầu dòng chung chung. Ít mà chắc, có file thật, có chi phí thật.

**Trả lời bằng tiếng Việt.** Kết thúc bằng đúng 3 dòng: nên làm ngay cái gì, vì sao, và cái gì nên bỏ dù nghe hay.
