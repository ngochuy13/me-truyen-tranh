# RESEARCH — Feature mới nên làm (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Research** / một phiên deep-research. Chỉ đọc + viết doc, **không sửa code**.

---

**CÂU HỎI:** app Mê Truyện Tranh bản **Flutter** nên có thêm tính năng gì, và cái nào đáng làm trước?

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh`
**Nhánh code:** `nguon/domain-maintenance` — **bản Flutter**, code ở `lib/` ngay tại root (35 file `.dart`, ~4.8k dòng).
**Sản phẩm phải nộp:** một file mới `docs/research-feature-flutter-<YYYY-MM-DD>.md`. Không đụng file code nào.

## ⚠️ Đọc trước, kẻo nghiên cứu nhầm app

Repo có **hai app ở hai nhánh**: `main` là **Electron + React** (Manga Crawler 3.0.14, 61 connector, 110 IPC handler), còn nhánh này là **bản Flutter viết lại**. Chúng khác nhau hoàn toàn về code.

- **`ARCHITECTURE.md` trên nhánh này vẫn là tài liệu app Electron.** Cực kỳ hữu ích — nó là **danh sách tính năng bản gốc đã có**, tức là kho ý tưởng đã được kiểm chứng — nhưng **đừng nhầm nó là mô tả code hiện tại**. Mọi câu kiểu "app đã có X" phải dẫn file `.dart` thật.
- **`docs/research-feature-2026-08-24.md` là báo cáo cho bản Electron.** Đọc để khỏi lặp lại phân tích, nhưng kết luận của nó (kênh IPC, store Zustand, màn hình React) **không áp dụng cho bản Flutter**.
- Khoảng cách Electron → Flutter chính là mỏ đề xuất lớn nhất, nhưng phải nói thật về chi phí: Flutter **không có** Node native (`sharp`, `node-unrar-js`, `pdfkit`, `epub2`), nên nhiều tính năng của bản gốc **không port thẳng được**, phải tìm package Dart tương đương hoặc bỏ.

## Bước 1 — Chốt hiện trạng bằng cách ĐỌC CODE (không đoán)

Liệt kê tính năng app **đã có**, mỗi cái kèm file thật. Vùng cần đọc:

- `lib/main.dart` — shell **8 tab**: Tải truyện · Mới cập nhật · Đọc online · Thư viện · Đóng gói · Ảnh trùng · Plugin · Cài đặt. **Bảng tab trong `README.md` đã lạc hậu (ghi 4 tab) — tin `main.dart`, không tin README.**
- `lib/pages/` — 10 màn: `home`, `catalog`, `detail`, `reader`, `library`, `downloads`, `package`, `duplicates`, `plugins`, `settings`. **Với mỗi màn phải nói rõ: chạy thật hay mới là vỏ.** (Ví dụ `plugins_page.dart` hiện chỉ liệt kê nguồn + đổi nguồn, không có plugin JS nào như bản Electron.)
- `lib/services/manga_api.dart` — facade nguồn; `lib/services/source/source_backend.dart` — hợp đồng 6 hàm; `lib/services/source/manga_source.dart` — **registry 62 nguồn nhưng chỉ 2 có `hasBackend: true`** (`mangadex`, `truyenqq`). **Con số này là bối cảnh quan trọng nhất của mọi đề xuất**: đề xuất tính năng phụ thuộc "nhiều nguồn" mà quên 60 nguồn kia chưa chạy là hỏng.
- `lib/services/download/download_manager.dart` — hàng đợi tải, **tuần tự hoàn toàn** (1 task/lượt, các trang tải bằng `for` tuần tự).
- `lib/services/storage/` — `history_store.dart`, `library_store.dart`, `persist.dart`; `lib/services/theme_store.dart`; `lib/services/offline_catalog.dart` (nạp `assets/data/manga_full_list.json`, 1.4MB / ~4.100 truyện).
- `lib/widgets/` — `manga_card`, `manga_tile`, `manga_cover`, `glass_card`, `load_more_footer`, `status_views`; `lib/theme/tokens.dart`; `lib/utils/responsive.dart`.
- `pubspec.yaml` — dependency hiện có: `http`, `cached_network_image`, `shared_preferences`, `path_provider`, `archive`, `html`. **Không có** state-management lib, không có DB, không có Firebase.

**Một đề xuất trùng thứ app đã có = hỏng cả báo cáo.** Mỗi đề xuất bắt buộc có dòng "app đã có phần nào chưa?" dẫn file `.dart` thật.

## Bước 2 — Nhìn ra ngoài

So với app đọc/tải truyện tranh khác (Tachiyomi/Mihon, Kotatsu, Komga/Kavita, HakuNeko, YACReader) **và với chính bản Electron ở nhánh `main`** — cái gì người đọc quen có mà bản Flutter này thiếu. Nếu có tool tìm kiếm web thì dùng và **ghi nguồn + ngày** cho mỗi tuyên bố; không có tool thì nói rõ "theo trí nhớ, chưa verify" thay vì trình bày như sự thật.

## Bước 3 — Đề xuất 8–12 tính năng, mỗi cái đủ 6 ô

| Ô | Yêu cầu |
|---|---------|
| Người đọc được gì | 1 câu, tiếng người thường, không jargon |
| App đã có phần nào chưa | dẫn file `.dart` thật |
| Sẽ sửa ở đâu | file/thư mục cụ thể trong `lib/` |
| Chi phí | S (<1 buổi) / M (1–3 ngày) / L (>3 ngày) |
| Phụ thuộc | package nào trên **pub.dev**, **có chạy trên iOS/Android/macOS/Windows/Web không** — repo có đủ 5 thư mục nền tảng, nên phải kiểm tra thật (nhất là plugin cần native). Cấm bịa tên package hoặc API. |
| Rủi ro | pin/RAM/dung lượng đĩa, site chặn, cần Referer, bản quyền, cần backend |

**App không có backend riêng** — không Firebase, không Supabase, không tài khoản; mọi thứ lưu bằng `shared_preferences` + `path_provider` trên máy. Mọi tính năng cần server (đồng bộ đa thiết bị, đẩy thông báo chương mới) phải nói thẳng là **cần dựng BE**, đừng vẽ như làm được ngay.

Vùng để nghĩ (không giới hạn ở đây, và **không phải cái nào cũng đáng**):
- **Port nốt từ bản Electron** (`ARCHITECTURE.md` là spec): đóng gói CBZ/PDF thật (`package_page` hiện là gì? kiểm tra — `archive` đã có sẵn trong pubspec), quét ảnh trùng thật, đổi tên hàng loạt, đọc file CBZ/PDF có sẵn trên máy, plugin JS tự thêm nguồn.
- Theo dõi truyện + báo có chương mới · tải nhiều trang song song có giới hạn luồng · tự nhảy mirror khi domain chết · sao lưu/khôi phục thư viện + lịch sử · đọc liên tục (webtoon strip) vs từng trang · tải trước chương kế · lọc/ẩn truyện đã đọc xong · tìm kiếm gộp nhiều nguồn (**chỉ có nghĩa khi đã có >2 backend**).

## Bước 4 — Xếp hạng và chốt

Xếp theo **giá trị / chi phí**, chọn **top 3**, và với mỗi cái viết một *spike*: làm gì trong <1 buổi để biết chắc nó khả thi (gọi thử package, dựng prototype một màn, đo thời gian/RAM khi tải một chương) và **tín hiệu nào coi là thất bại** để bỏ sớm.

Cân nhắc thẳng thắn một câu trong báo cáo: **port thêm nguồn (60 nguồn đang là placeholder) so với thêm tính năng mới — cái nào đáng trước?** Trả lời có lý do, đừng né.

## Cấm

- Cấm sửa code, cấm commit. Cấm đụng nhánh `main` (app Electron).
- Cấm bịa: package không tồn tại, API không tồn tại, con số không đo. Không chắc thì ghi "chưa verify".
- Cấm đề xuất kiểu "thêm Riverpod/Bloc" hay "viết lại kiến trúc" — kiến trúc hiện tại (`setState` + `ValueNotifier` + `ChangeNotifier`) phù hợp quy mô 4.8k dòng, đó không phải feature.
- Cấm đề xuất thứ làm app dễ ăn kiện hơn (vượt Cloudflare, phát tán nội dung tải về).
- Cấm danh sách 30 gạch đầu dòng chung chung. Ít mà chắc, có file thật, có chi phí thật.

**Trả lời bằng tiếng Việt.** Kết thúc bằng đúng 3 dòng: nên làm ngay cái gì, vì sao, và cái gì nên bỏ dù nghe hay.
