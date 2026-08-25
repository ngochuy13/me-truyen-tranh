# LOOP — Nguồn truyện tranh: port backend + bảo trì domain (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Loop** / `/loop`. Mỗi tick là một mẻ độc lập, phải tự đọc lại state.

---

**NHIỆM VỤ MỖI TICK:** làm cho app đọc được **thêm một nguồn thật**, bằng một trong hai việc: (a) **cứu domain chết** của nguồn đang chạy, (b) **port một nguồn từ placeholder thành backend chạy được**. Kèm theo: kết luận dứt điểm từng tên miền đã probe.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · **nhánh `main`** · code Flutter ở `lib/` ngay tại root.

## ⚠️ Bối cảnh — đây KHÔNG còn là app Electron

`main` giờ là **app Flutter**. Bản Electron cũ (61 connector chạy thật, `electron/lib/connectors/`) đã bị thay hẳn, chỉ còn trong lịch sử git (`a84aaf8` trở về trước). `ARCHITECTURE.md` vẫn tả bản Electron — dùng làm **spec để port** (nó cho biết bản gốc lấy ảnh ở đâu, cần Referer gì), nhưng **những file đó không còn tồn tại**, đừng đi sửa chúng.

**Bản chất công việc đã đổi:** bản Electron cần *tìm site mới*; bản Flutter thì **danh sách 62 site đã có sẵn, cái thiếu là backend Dart** — hiện **chỉ 2/62 nguồn chạy thật** (`mangadex`, `truyenqq`). Vì vậy **săn tên miền hoàn toàn mới là ưu tiên THẤP NHẤT**: còn 60 nguồn đã biết tên đang nằm chờ port.

## Bước 1 — Nạp lại trí nhớ (bắt buộc, trước mọi request mạng)

- `lib/services/source/source_catalog.dart` — **`sourceCatalog`: 62 `MangaSource`** (bảng metadata; đã tách khỏi `manga_source.dart` ở refactor D2). Cột quyết định là **`hasBackend`**:
  - `hasBackend: true` → nguồn chạy thật, người dùng chọn được. **Hiện đúng 2**: `mangadex`, `truyenqq`.
  - `hasBackend: false` → **chỉ là metadata**, đây chính là hàng đợi việc của loop này.
- `lib/services/source/manga_source.dart` (49 dòng) — `SourceRegistry.supported` / `byId` / `fallback` + `SourceStore` (nhớ lựa chọn, key `active_source`).
- `lib/services/source/source_backend.dart` — hợp đồng **6 hàm** một backend phải triển khai. Đọc thuộc trước khi hứa "port được".
- `lib/services/truyenqq/truyenqq_source.dart` — **mẫu tham chiếu cho nguồn HTML scrape**, có sẵn **mirror** (`truyenqqko.com` → `truyenqqno.com`) và khai `referer` bắt buộc.
- `lib/services/mangadex/mangadex_source.dart` — mẫu cho **nguồn REST API**.
- `lib/services/source/image_headers.dart` — cơ chế **Referer ảnh**; `MangaApi` cập nhật khi đổi nguồn (`manga_api.dart:102`).
- `docs/loop-state-<hôm-nay>.txt` — cột trạng thái `alive` / `trying` / `dead` / `blocked` / `loại`. **`blocked` và `loại` = thôi, không probe lại.**
- `docs/research-loop-nguon-<hôm-nay>.md` — kết luận đã ghi hôm nay.
  **Lưu ý:** file `2026-08-24` là kết quả thời Electron. **Kết luận về domain (sống/chết/CF/paywall) vẫn dùng lại được**, nhưng phần "đã áp dụng: sửa connector/service/testUrl" nói về code Electron **không còn tồn tại** — đừng tưởng nguồn đó đã chạy ở bản Flutter.

## Bước 2 — Chọn việc cho tick này (tối đa 3 domain), đúng thứ tự ưu tiên

1. **Domain chết của nguồn ĐANG chạy** (`mangadex`, `truyenqq`) — app hỏng ngay với người dùng. Với `truyenqq` thường chỉ là **thêm/đổi mirror**.
2. **Port một nguồn `hasBackend: false` sang backend thật** — chọn nguồn đã có kết luận **KHẢ THI** kèm selector trong `docs/research-loop-nguon-*.md`, hoặc nguồn engine giống `truyenqq` (đỡ nhất). Một tick port **một** nguồn, làm cho xong.
3. **Xác minh lại domain** của nguồn placeholder sắp port (số đuôi đổi liên tục: `cmangaxNN`, `luottruyenNN`, `toptruyenzoneNN`…) và cập nhật `host` trong `source_catalog.dart`.
4. Tên miền hoàn toàn mới — **chỉ khi 1–3 không còn gì để làm**.

## Bước 3 — Probe theo checklist này, mỗi bước phải in bằng chứng

1. `curl -sIL` lấy HTTP code + `curl -s | wc -c` lấy độ dài body. **< 3KB = park domain → LOẠI.**
2. Grep body: `/lander`, `FingerprintJS`, `window.location.replace` → **cổng quảng cáo, LOẠI**.
3. **Bẫy soft-404:** gọi một URL bịa (`/truyen-tranh/khong-ton-tai-abc123`) — vẫn 200 y hệt trang thật thì mọi kết quả 200 ở site này vô nghĩa, ghi rõ.
4. **Chứng minh có ẢNH THẬT** (app tải ảnh, không tải chữ): lấy **1 truyện + 1 chương thật**, đếm thẻ `<img>` trong khung đọc và in **3 URL ảnh đầu**.
5. **Thử Referer** — `curl -sI` một URL ảnh đó, một lần không header, một lần có `Referer` của site. `403` khi không Referer → ghi rõ **cần Referer** và giá trị nào đúng. **Đây là thứ đổ vào `ImageHeaders`, và là thứ hay bị quên nhất** — đường tải xuống của app từng thiếu đúng chỗ này.
6. Ảnh nằm trong JS/JSON thay vì HTML → ghi **chính xác** tên biến/endpoint, **đừng đoán**. Có mã hoá → ghi rõ thuộc tính chứa key/data.
7. Cloudflare / CAPTCHA: **không phá**. Bản Flutter **không có FlareSolverr** — gặp challenge thì ghi `CHỜ` và đi tiếp.
8. Site đòi đăng nhập mới xem chương → **LOẠI cho bản Flutter** (chưa có tầng cookie như bản Electron), ghi rõ lý do.
9. Lấy được URL danh sách có phân trang (`?page=`) → ghi lại, đó là đầu vào của `fetchManga`.

**Lịch sự với site:** tối đa **1 request/giây/domain**, tổng **≤ 40 request/tick**, User-Agent trình duyệt thật. **Không đăng nhập, không vượt paywall, không phá CAPTCHA/Cloudflare.**

## Bước 4 — Kết luận mỗi domain đúng MỘT trong ba nhãn

- **LOẠI** — kèm lý do một dòng (bằng chứng ở bước 3).
- **CHỜ** — kèm lý do cụ thể (CF-challenge / timeout / cần cookie / ảnh cần token) **và** tick sau sẽ thử khác ở chỗ nào. Cấm ghi chung chung kiểu "cần fingerprint sâu".
- **KHẢ THI** — bảng đủ để port thẳng: URL danh sách (+ tham số trang) · URL tìm kiếm · URL chi tiết · URL chương · selector `title` / `cover` / `chapterLinks` / `pageImages` · **Referer ảnh cần không, giá trị gì** · có mã hoá không · độ khó S/M/L.

## Bước 5 — Ghi log, KHÔNG ghi trùng

Append vào `docs/research-loop-nguon-<YYYY-MM-DD>.md`, cập nhật cột trạng thái trong `docs/loop-state-<YYYY-MM-DD>.txt`. **Trước khi append, `grep` domain đó trong file** — đã có cùng kết luận thì bỏ qua. Ghi rõ kết luận này áp cho **bản Flutter**, kẻo lẫn với log thời Electron.

## Bước 6 — Port thì port cho xong

**Rẻ nhất — domain mới cho nguồn đã chạy:** thêm vào danh sách `mirrors` của backend (mẫu: `TruyenQQBackend`, `truyenqq_source.dart:15-20`) và sửa `host` trong `source_catalog.dart`. Chạy test live của nguồn đó.

**Port một nguồn mới:**
1. `lib/services/<site>/<site>_source.dart` — `class <Site>Backend implements SourceBackend`, triển khai đủ **6 hàm**. Có mirror thì làm theo mẫu `truyenqq`. Parse HTML bằng `package:html`, REST thì `package:http` (cả hai đã có trong `pubspec.yaml`).
2. **Khai `referer` nếu CDN chặn hotlink** — và kiểm tra `MangaApi` đổ được vào `ImageHeaders` khi chọn nguồn (`manga_api.dart:102`). **Kiểm luôn đường TẢI XUỐNG, không chỉ đường hiển thị**: `DownloadManager` là code riêng, hiển thị chạy không có nghĩa tải về chạy.
3. Đăng ký backend vào `MangaApi._backends` (`manga_api.dart:17-19`).
4. Trong `source_catalog.dart`, đổi mục nguồn đó thành **`hasBackend: true`** và cập nhật `host`. **`id` không được đổi** — người dùng lưu lựa chọn theo `id`.
5. Viết test theo mẫu `test/truyenqq_live_test.dart` (registry + fetch list/detail/chapters/pages + search). **Đánh dấu phần gọi mạng bằng `@Tags(['live'])`** để nó không làm đỏ suite offline của người khác.
6. `flutter analyze` + `flutter test` + `dart format .` — **cả ba phải sạch**, dán output.

Commit trên nhánh `nguon/<ten-nguon>` (branch từ `main`). **Không push, không merge.**

## Kết thúc tick

Trả về **≤ 10 dòng**: mỗi domain một dòng `domain → NHÃN → lý do`, cộng một dòng "tick sau làm gì".
Có port thì nói rõ **nguồn nào vừa chuyển sang `hasBackend: true`**, tổng giờ là bao nhiêu/62, và test chạy ra sao.
Không có gì mới thì nói thẳng **"tick này không có gì mới"** — cấm bịa cho có việc, cấm ghi lại y nguyên kết quả tick trước.
