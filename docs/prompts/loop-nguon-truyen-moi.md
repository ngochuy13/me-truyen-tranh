# LOOP — Nguồn truyện tranh: bảo trì domain + port backend (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Loop** / `/loop`. Mỗi tick là một mẻ độc lập, phải tự đọc lại state.

---

**NHIỆM VỤ MỖI TICK:** làm cho app Flutter đọc được **thêm một nguồn thật**, bằng một trong hai việc: (a) **cứu domain chết** của nguồn đã có backend, (b) **port một nguồn từ placeholder thành backend chạy được**. Kèm theo: kết luận dứt điểm từng tên miền đã probe.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh`
**Nhánh code:** `nguon/domain-maintenance` — **bản Flutter**, code ở `lib/` ngay tại root.

## ⚠️ Bối cảnh bắt buộc đọc — đây KHÔNG còn là app Electron

| Nhánh | Codebase |
|---|---|
| `main` | Electron + React, `electron/lib/connectors/` với **61 connector chạy thật** |
| `nguon/domain-maintenance` ← **đang ở đây** | **Flutter**, registry **62 nguồn nhưng chỉ 2 nguồn có backend thật** |

Việc của loop này **đã đổi bản chất**: bản Electron cần *tìm site mới*; bản Flutter thì **danh sách site đã có sẵn 62 mục rồi, cái thiếu là backend Dart**. Vì vậy **săn tên miền hoàn toàn mới là ưu tiên THẤP NHẤT** — trước đó còn 60 nguồn đã biết tên đang nằm chờ port.

`ARCHITECTURE.md` trên nhánh này vẫn tả app Electron (`BaseConnectorService`, `HtmlConnectorService`, `imageReferer`…). Dùng nó làm **spec để port** — nó cho biết bản gốc lấy ảnh ở đâu, cần Referer gì — nhưng **những file đó không tồn tại ở nhánh này**, đừng đi sửa chúng.

## Bước 1 — Nạp lại trí nhớ (bắt buộc, trước mọi request mạng)

- `lib/services/source/manga_source.dart` — `SourceRegistry.all`: **62 `MangaSource`**. Cột quyết định là **`hasBackend`**:
  - `hasBackend: true` (**hiện chỉ `mangadex`, `truyenqq`**) → nguồn chạy thật, người dùng chọn được (`SourceRegistry.supported`).
  - `hasBackend: false` (60 nguồn còn lại) → **chỉ là metadata**, đây chính là hàng đợi việc của loop này.
- `lib/services/source/source_backend.dart` — hợp đồng **6 hàm** mà một backend phải triển khai. Đọc thuộc trước khi hứa "port được".
- `lib/services/truyenqq/truyenqq_source.dart` — **mẫu tham chiếu cho nguồn HTML scrape** (có sẵn cơ chế **mirror**: `truyenqqko.com` → `truyenqqno.com`, đổi domain rẻ hơn sửa code).
- `lib/services/mangadex/mangadex_source.dart` — mẫu tham chiếu cho **nguồn REST API**.
- `lib/services/source/image_headers.dart` — cơ chế **Referer ảnh** (CDN chặn hotlink thì set ở đây, `MangaApi` cập nhật khi đổi nguồn).
- `docs/loop-state-<hôm-nay>.txt` — cột trạng thái: `alive` / `trying` / `dead` / `blocked` / `loại`. **`blocked` và `loại` = thôi, không probe lại.**
- `docs/research-loop-nguon-<hôm-nay>.md` — kết luận đã ghi hôm nay. **Lưu ý:** các file `2026-08-24` là kết quả thời Electron — **kết luận về domain (sống/chết/CF/paywall) vẫn dùng lại được**, nhưng phần "đã áp dụng: sửa connector/service/testUrl" là nói về code Electron ở `main`, **không phải code Flutter**. Đừng tưởng nguồn đó đã chạy ở bản Flutter.

## Bước 2 — Chọn việc cho tick này (tối đa 3 domain), theo đúng thứ tự ưu tiên

1. **Domain chết của nguồn ĐANG chạy** (`mangadex`, `truyenqq`) — app hỏng ngay với người dùng, sửa trước mọi thứ. Với `truyenqq` thường chỉ là **thêm/đổi mirror** trong danh sách `mirrors`.
2. **Port một nguồn `hasBackend: false` sang backend thật** — chọn nguồn mà `docs/research-loop-nguon-*.md` đã có kết luận **KHẢ THI** kèm selector, hoặc nguồn engine giống `truyenqq` (đỡ nhất). Một tick port **một** nguồn, làm cho xong.
3. **Xác minh lại domain** của các nguồn placeholder sắp port (số đuôi đổi liên tục: `cmangaxNN`, `luottruyenNN`, `toptruyenzoneNN`…) và cập nhật `host` trong registry.
4. Tên miền hoàn toàn mới — **chỉ khi 1–3 không còn gì để làm**.

## Bước 3 — Probe theo checklist này, mỗi bước phải in bằng chứng

1. `curl -sIL` lấy HTTP code + `curl -s | wc -c` lấy độ dài body. **< 3KB = park domain → LOẠI.**
2. Grep body: `/lander`, `FingerprintJS`, `window.location.replace` → **cổng quảng cáo, LOẠI**.
3. **Bẫy soft-404:** gọi một URL bịa (`/truyen-tranh/khong-ton-tai-abc123`) — nếu vẫn 200 y hệt trang thật thì mọi kết quả 200 ở site này vô nghĩa, ghi rõ.
4. **Chứng minh có ẢNH THẬT** (app tải ảnh, không tải chữ): lấy **1 truyện + 1 chương thật**, đếm thẻ `<img>` trong khung đọc và in **3 URL ảnh đầu**.
5. **Thử Referer** — `curl -sI` một URL ảnh đó, một lần không header, một lần có `Referer` của site. `403` khi không Referer → ghi rõ **cần Referer**, giá trị nào đúng (đây là thứ đổ vào `ImageHeaders`).
6. Ảnh nằm trong JS/JSON thay vì HTML → ghi **chính xác** tên biến/endpoint, **đừng đoán**. Có mã hoá → ghi rõ thuộc tính chứa key/data.
7. Cloudflare / CAPTCHA: **không phá**. Bản Flutter **không có FlareSolverr**, gặp challenge thì ghi `CHỜ` và đi tiếp.
8. Site đòi đăng nhập mới xem chương → **LOẠI cho bản Flutter** (chưa có tầng cookie như bản Electron), ghi rõ lý do.
9. Lấy được URL danh sách có phân trang (`?page=`) → ghi lại, đó là đầu vào của `fetchManga`.

**Lịch sự với site:** tối đa **1 request/giây/domain**, tổng **≤ 40 request/tick**, User-Agent trình duyệt thật. **Không đăng nhập, không vượt paywall, không phá CAPTCHA/Cloudflare.**

## Bước 4 — Kết luận mỗi domain đúng MỘT trong ba nhãn

- **LOẠI** — kèm lý do một dòng (bằng chứng ở bước 3).
- **CHỜ** — kèm lý do cụ thể (CF-challenge / timeout / cần cookie / ảnh cần token) **và** tick sau sẽ thử khác ở chỗ nào. Cấm ghi chung chung kiểu "cần fingerprint sâu".
- **KHẢ THI** — bảng đủ để port thẳng: URL danh sách (+ tham số trang) · URL tìm kiếm · URL chi tiết · URL chương · selector `title` / `cover` / `chapterLinks` / `pageImages` · Referer ảnh cần không · có mã hoá không · độ khó S/M/L.

## Bước 5 — Ghi log, KHÔNG ghi trùng

Append vào `docs/research-loop-nguon-<YYYY-MM-DD>.md`, cập nhật cột trạng thái trong `docs/loop-state-<YYYY-MM-DD>.txt`. **Trước khi append, `grep` domain đó trong file** — đã có cùng kết luận thì bỏ qua. Ghi rõ kết luận này áp cho **bản Flutter**, kẻo lẫn với log thời Electron.

## Bước 6 — Port thì port cho xong

**Rẻ nhất — domain mới cho nguồn đã chạy:** thêm vào danh sách `mirrors` của backend tương ứng (mẫu: `TruyenQQBackend`, `truyenqq_source.dart:15-20`) và sửa `host` trong registry. Chạy `flutter test test/truyenqq_live_test.dart`.

**Port một nguồn mới:**
1. `lib/services/<site>/<site>_source.dart` — `class <Site>Backend implements SourceBackend`, triển khai đủ **6 hàm**. Có mirror thì làm theo mẫu `truyenqq`. Parse HTML bằng `package:html` (đã có trong `pubspec.yaml`), REST thì `package:http`.
2. Đăng ký backend vào `MangaApi._backends` (`lib/services/manga_api.dart:16-19`).
3. Trong `manga_source.dart`, đổi mục nguồn đó thành **`hasBackend: true`** và cập nhật `host`. **`id` không được đổi** — người dùng lưu lựa chọn theo `id` (`SourceStore`, key `active_source`).
4. CDN chặn hotlink → khai Referer để `MangaApi` đổ vào `ImageHeaders` khi chọn nguồn.
5. Viết test theo mẫu `test/truyenqq_live_test.dart` (registry + live fetch list/detail/chapters/pages + search).
6. `flutter analyze` + `flutter test` + `dart format .` — **cả ba phải sạch**.

Commit trên nhánh `nguon/<ten-nguon>` (branch từ `nguon/domain-maintenance`, **không phải `main`**). **Không push, không merge.**

## Kết thúc tick

Trả về **≤ 10 dòng**: mỗi domain một dòng `domain → NHÃN → lý do`, cộng một dòng "tick sau làm gì".
Có port thì nói rõ **nguồn nào vừa chuyển sang `hasBackend: true`** và test chạy ra sao.
Không có gì mới thì nói thẳng **"tick này không có gì mới"** — cấm bịa cho có việc, cấm ghi lại y nguyên kết quả tick trước.
