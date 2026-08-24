# LOOP — Tìm nguồn truyện tranh mới (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Loop** / `/loop`. Mỗi tick là một mẻ độc lập, phải tự đọc lại state.

---

**NHIỆM VỤ MỖI TICK:** tìm thêm site truyện tranh tiếng Việt (hoặc raw EN/CN/JP) dùng được cho app, **kết luận dứt điểm** từng tên miền, và nếu rẻ thì viết connector luôn.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` (backend ở `electron/`, renderer ở `src/`).

## Bước 1 — Nạp lại trí nhớ (bắt buộc, trước mọi request mạng)

Đọc để biết cái gì ĐÃ có kết luận, tránh probe lại:
- `electron/lib/connectors/index.js` — `REGISTRY` với **61 site đã tích hợp**. Domain nào khớp `domain` / `extraDomains` / `hostIncludes` của một entry là **xong, bỏ qua**. Nhớ cả `HIDDEN_CONNECTOR_IDS` (`kenhsinhvien`, `latebooker`, `truyendex` — có connector nhưng ẩn khỏi dropdown). `ARCHITECTURE.md` §8.1 nhắc `connectors/disabled/weebdex` — **thư mục đó đã bị xoá khỏi repo**, coi `weebdex` là site đã bỏ, đừng "phát hiện lại".
- `electron/lib/connectors/defaultTestUrls.js` — URL test mặc định của từng site, cũng là danh sách domain đang coi là sống.
- `ARCHITECTURE.md` §8 (hợp đồng connector, 3 lớp base) và §16 (công thức thêm site) — **đọc trước khi định tích hợp**.
- `docs/nguon-moi-de-xuat.md` — bảng "đã loại dứt khoát" + bảng khả thi (chưa có thì tick đầu tạo ra).
- `docs/loop-state-<hôm-nay>.txt` — cột 3: `alive` / `trying` / `blocked`. **`blocked` = thôi, không probe nữa.**
- `docs/research-loop-nguon-<hôm-nay>.md` — kết luận đã ghi hôm nay.

## Bước 2 — Chọn tối đa **3** tên miền chưa có kết luận

Ưu tiên: (a) đang `alive`/`trying` mà chưa nằm trong `REGISTRY` → probe sâu; (b) **domain thay thế của site đã có nhưng đã chết** — đây là nợ bảo trì thường trực của app (`goctruyentranhvui31`, `nettruyenviet10`, `cmangax17`, `luottruyen12`… số đuôi đổi liên tục), tìm được domain mới thì chỉ cần thêm vào `extraDomains`, **rẻ nhất trong mọi việc ở tick này**; (c) tên mới từ tìm kiếm web nếu có tool.

## Bước 3 — Probe theo checklist này, mỗi bước phải in bằng chứng

1. `curl -sIL` lấy HTTP code + `curl -s | wc -c` lấy độ dài body. **< 3KB = park domain → LOẠI.**
2. Grep body: `/lander`, `FingerprintJS`, `window.location.replace` → **cổng quảng cáo, LOẠI**.
3. Grep `woocommerce`, `wc/store`, "đặt hàng", "giỏ hàng" → **bán hàng, không phải đọc truyện, LOẠI**.
4. **Bẫy soft-404:** gọi một URL bịa (`/truyen-tranh/khong-ton-tai-abc123`) — nếu vẫn 200 y hệt trang thật thì mọi kết quả 200 ở site này vô nghĩa, ghi rõ.
5. **Chứng minh có ẢNH THẬT** (app này tải ảnh, không tải chữ): lấy **1 truyện + 1 chương thật**, đếm số thẻ `<img>` trong khung đọc và in **3 URL ảnh đầu**. Rồi `curl -sI` một URL ảnh đó **kèm `Referer` của site** — phải trả `200` + `Content-Type: image/*`. Không có Referer mà `403` → ghi rõ **cần Referer** (mapping đặt ở `electron/lib/utils/connector/connectorReferer.js`).
6. Nếu ảnh nằm trong JS/JSON thay vì HTML: ghi lại **chính xác** tên biến/endpoint chứa danh sách trang, **đừng đoán**. Nếu bị mã hoá (kiểu `comixService`) thì ghi rõ thuộc tính chứa key/data.
7. Cloudflare / CAPTCHA: **không phá**. App có `FlareSolverr` nhưng đó là chuyện tích hợp sau — ở bước probe chỉ ghi `CHỜ`.
8. Nếu duyệt được cả kho: tìm URL danh sách có phân trang (`?page=`) và cho biết tới trang bao nhiêu còn dữ liệu (dùng cho `fetchLatestUpdates` / `fetchBulkScan`).

**Lịch sự với site:** tối đa **1 request/giây/domain**, tổng **≤ 40 request/tick**, User-Agent trình duyệt thật. **Không đăng nhập, không vượt paywall, không phá CAPTCHA/Cloudflare** — gặp challenge thì ghi `CHỜ` và đi tiếp.

## Bước 4 — Kết luận mỗi domain đúng MỘT trong ba nhãn

- **LOẠI** — kèm lý do một dòng (bằng chứng ở bước 3).
- **CHỜ** — kèm lý do cụ thể (CF-challenge / timeout / rate-limit / ảnh cần token) **và** tick sau sẽ thử khác ở chỗ nào. Cấm ghi chung chung kiểu "cần fingerprint sâu".
- **KHẢ THI** — bảng: engine (WordPress-Madara / NetTruyen-clone / Next.js / REST API / khác) · URL truyện · URL chương · selector `chapterLinks` / `title` / `cover` · nguồn danh sách ảnh (selector HTML hay endpoint JSON) · có cần Referer/Cookie không · có mã hoá không · có trang "mới cập nhật" không · độ khó S/M/L.

## Bước 5 — Ghi log, KHÔNG ghi trùng

Append vào `docs/research-loop-nguon-<YYYY-MM-DD>.md`. **Trước khi append, `grep` domain đó trong file** — nếu đã có cùng kết luận thì bỏ qua. Cập nhật luôn cột trạng thái trong `docs/loop-state-<YYYY-MM-DD>.txt`.

## Bước 6 — Rẻ thì làm luôn

**Rẻ nhất — domain mới của site cũ:** thêm vào `extraDomains` của connector tương ứng + sửa `defaultTestUrls.js`, chạy `npx jest electron/lib/__tests__/services/<site>/`. Xong.

**Site mới, engine HTML chuẩn:** app đã có `HtmlConnectorService` — thường chỉ cần khai `selectors: { chapterLinks, title, cover }`. Theo đúng 6 bước ở `ARCHITECTURE.md` §16:
1. `electron/lib/services/<site>Service.js` (extends `HtmlConnectorService` hoặc `ApiConnectorService`) — chỉ cần `load()` + `fetchChapterImages()`.
2. `electron/lib/connectors/<site>.js` — khai `{ id, label, domain, icon, imageReferer, … }` + uỷ quyền.
3. Thêm một dòng vào `REGISTRY` trong `connectors/index.js`.
4. Icon `public/data/site-icons/<id>.png` + URL test trong `defaultTestUrls.js`.
5. CDN chặn hotlink → mapping trong `utils/connector/connectorReferer.js`.
6. Test trong `electron/lib/__tests__/services/<site>/` theo mẫu một site cùng engine.

Rồi `pnpm typecheck` + `npx jest electron/lib/__tests__/services/<site>/` + `npx jest electron/lib/__tests__/utils/responseContract.test.js`. **`id` không được đổi sau khi phát hành** (settings và `download_db.json` của người dùng khoá theo `id`).

Không muốn build lại app → cân nhắc viết **plugin JS** (`ARCHITECTURE.md` §9) thay vì connector.

Commit trên nhánh `nguon/<ten-mien>`, **không push, không merge `main`**.

## Kết thúc tick

Trả về **≤ 10 dòng**: mỗi domain một dòng `domain → NHÃN → lý do`, cộng một dòng "tick sau làm gì".
Không có gì mới thì nói thẳng **"tick này không có gì mới"** — cấm bịa cho có việc, cấm ghi lại y nguyên kết quả tick trước.
