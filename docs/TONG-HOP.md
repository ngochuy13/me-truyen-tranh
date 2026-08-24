# TỔNG HỢP — Sổ trạng thái tối ưu code + UI + UX

> Sổ trạng thái cho chuỗi phiên tối ưu. Mỗi mục backlog một dòng trạng thái để phiên sau không làm lại.
> Cập nhật sau mỗi mục: ✅/⏳ + số dòng thật + số test thật.

## Số liệu gốc (đo 2026-08-24)

- `src/`: 54 file `.ts/.tsx` (~4.4k dòng)
- `electron/`: 415 file `.js` (~94k dòng, gồm test)
- Test Jest: **189 file**, **38 suite đỏ / 114 test fail, 3487 pass**
- Connector: **61** trong `REGISTRY`, 71 service, **110** `ipcMain.handle`

## Gate (định nghĩa HOÀN THÀNH)

1. `pnpm typecheck` → 0 lỗi (đo 2026-08-24: sạch — là gate **giữ**)
2. `npx jest` → xanh. Test đỏ xếp đúng 1 nhãn: LỖI CODE / CẦN MẠNG / DOMAIN CHẾT.
3. `pnpm build` chạy được.
4. Không file `electron/lib/services/` > 900 dòng; `electron/main.js` nhỏ lại (tách IPC).
5. Không file `src/` > 200 dòng (trừ `types/*` nếu chỉ khai báo kiểu thuần).
6. Backlog đóng hết, mỗi mục một commit riêng hoặc một dòng lý do bỏ.

---

## BẢNG PHÂN LOẠI TEST ĐỎ (gate 2)

> Cập nhật sau mỗi phiên. Nhãn: **LỖI CODE** / **CẦN MẠNG** / **DOMAIN CHẾT**.

### Phiên 1 (T1 — fix suite `__tests__/base/` gãy require)

8 suite `electron/lib/__tests__/base/*` chết vì `require('./BaseConnectorService')` — file thật ở `electron/lib/base/`, test bị tách ra `__tests__/base/` nhưng đường dẫn tương đối gãy. **Đã fix path** (sang `../../base/...`, `../../utils/...`).

| Suite | Kết quả | Nhãn | Ghi chú |
|-------|---------|------|---------|
| ApiConnectorService.test | ✅ 11/11 | — | fix path |
| BaseConnectorService.test | ✅ 11/11 | — | fix path (placeholder) |
| HtmlConnectorService.test | ✅ 11/11 | — | path đã đúng sẵn |
| HtmlConnectorService.errorHandling | ✅ 34/34 | — | fix path |
| BaseConnectorService.errorHandling | ✅ 23/23 | — | fix path + **LỖI CODE** trong test (mock nhầm util `connectorDownloadUtils.downloadImageWithRetry` thay vì class method `this.downloadImageWithRetry`; thêm override tạo file thật trên disk cho ảnh; fail persistent theo index qua helper `stubWithFailures` vì production retry 3 lần/trang + verify file tồn tại; sửa spec 6 args). **Không đụng connector.** |
| BaseConnectorService.fileExistence.property | ✅ 5/5 | — | fix path |
| BaseConnectorService.idempotency.property | ✅ 5/5 | — | fix path; chậm do fast-check (~348s) |
| BaseConnectorService.progress (+ progress.property) | ✅ 19/19 | — | fix path |
| BaseConnectorService.retry.property | ⏳ cần xác nhận | — | fix path, property chậm |

**T1 hoàn thành về mặt fix đường dẫn.** `errorHandling` lộ ra lỗi code test tồn tại sẵn từ trước (không phải do tách file) — đã xử lý hết, giờ xanh.

### Phiên 2 (T2 — khảo sát + phân loại toàn bộ suite đỏ)

Full run thời điểm làm T2: **26 suite fail / 163 pass, 108 test fail / 3562 pass** (số giảm so với gốc 38 suite/114 test nhờ T1 + fix nhanh ở phiên 2). Số suite fail đã giảm từ 28 → 26 sau khi fix `cmangaxService` + `responseContract`.

| Suite | Kết quả | Nhãn | Ghi chú / bằng chứng |
|-------|---------|------|----------------------|
| `cmangaxService.test` | ✅ 25/25 | LỖI CODE | **đã fix phiên 2**: test lạc hậu kỳ vọng `cmangax16`, production + connector + defaultTestUrls đều `cmangax18` |
| `cmangaxBasic.test` | ✅ | — | cùng batch, pass sau fix domain |
| `responseContract.test` | ✅ 12/12 | LỖI CODE | **đã fix phiên 2**: `require('./loadZip/Pdf/RarForOfflineRead')` gãy path → `../../loaders/...` (file thật ở `loaders/`) |
| `connectorDownloadUtils.test` | ⏳ 20/22 | LỖI CODE | **đã fix parse**: `const { jest } = require('@jest/globals')` đụng global gây `Identifier 'jest' declared`; bỏ import. Còn 2 case fail (download cover/image) — mock fetch trả data lạ, cần điều tra |
| `cmangaxIntegration` | fail | CẦN MẠNG | integration gọi site thật (timeout/domain) |
| `comixFunctional` | fail | CẦN MẠNG | gọi site thật `comixCrypto` |
| `comixIntegration` | fail | CẦN MẠNG | gọi site thật |
| `gocTruyenTranhFunctional` | fail (5.6s) | CẦN MẠNG | gọi site thật |
| `luottruyenFunctional` | fail | CẦN MẠNG | gọi site thật |
| `luottruyenIntegration` | fail (9s) | CẦN MẠNG | gọi site thật |
| `specialApiConnectorsIntegration` | fail | CẦN MẠNG | gọi site thật |
| `toptruyentranhFunctional` | fail (33s) | CẦN MẠNG | gọi site thật, timeout |
| `truyendexFunctional` | fail (330s!) | CẦN MẠNG | gọi site thật, timeout 30s/case |
| `truyendexIntegration` | fail (5s) | CẦN MẠNG | gọi site thật |
| `truyentranhphapbiIntegration` | fail (15.8s) | CẦN MẠNG | gọi site thật |
| `connectorErrorHandling.integration` | fail (51s) | CẦN MẠNG | tên có "integration", gọi mạng thật |
| `otruyenBasic` | fail 3 case | CẦN MẠNG | 3 case timeout 20s khi gọi `downloadChapter` thật |
| `vietMessengerService` | fail 2 case | CẦN MẠNG / LỖI CODE | "reject empty URL" 8s (gọi mạng); "include cookie" 1ms (logic) — cần tách |
| `luottruyenService` | fail | LỖI CODE? | cần xem (service unit) |
| `truyendexBasic` | fail 1 case | LỖI CODE | "should be registered in connector list": `listConnectors()` không trả `truyendex` (có thể nằm trong `HIDDEN_CONNECTOR_IDS` hoặc id khác) — REGISTRY có truyendex (index.js:78,85) |
| `comixBasic` | fail 2 case | LỖI CODE | "Cloudflare bypass functionality/support" — test kỳ vọng method/flag Cloudflare |
| `comixService` | fail 1 case | LỖI CODE | "should handle Cloudflare protection" — test kỳ vọng xử lý CF |
| `comixCrypto` | fail 1 case | LỖI CODE *đụng connector* | "decrypts Ch.58 page list" — đụng logic decrypt connector, cần cân nhắc kỹ trước khi sửa |
| `connectors/index` | fail 2 case | LỖI CODE | "VPN error suggestion on timeout/network" — logic suggestion |
| `connectorPathUtils` | fail 4 case | LỖI CODE | test lạc hậu: production `formatFolderName` giữ khoảng trắng (`Title With...`), test kỳ vọng bỏ hết khoảng trắng. **Sửa theo production, không đổi hành vi tên file.** |
| `formatDetector` | ✅ 27/27 | LỖI CODE | **đã fix**: `SUPPORTED_EXTENSIONS` giờ 9 mục (thêm `.mobi/.azw/.azw3`), test cũ kỳ vọng 6; regex `/a-z/`→`/a-z0-9/` đón `.azw3` |
| `connectorPathUtils` | ✅ 29/29 | LỖI CODE | **đã fix**: test lạc hậu — production `formatFolderName` **giữ khoảng trắng** (`':'`→space rồi collapse nhiều space thành 1); sửa 4 assertion theo production, **không đổi hành vi tên file** |
| `truyendexBasic` | ✅ 29/29 | LỖI CODE | **đã fix**: `truyendex` nằm trong `HIDDEN_CONNECTOR_IDS` (index.js:78) nên `listConnectors()` cố tình không trả — sửa test cho phản ánh đúng (vẫn require được, label đúng) |
| `convertFolderImages` | fail 3 case | LỖI CODE | test gọi `encodeImageToFormat('/in.jpg')` file không tồn tại → ENOENT; cần tạo file ảnh thật trong test |
| `loadEpubForOfflineRead` | fail 3 case | LỖI CODE | logic spine/page count lệch với production |

**Kết luận T2:** phần lớn fail functional/integration = **CẦN MẠNG** (chạy tách, không tính xanh). Toàn bộ fail còn lại (không-mạng) là **LỖI CODE** chủ yếu do **test lạc hậu** (production tiến hóa, test không theo) — đa số fix thuần test, chỉ `comixCrypto` đụng logic connector cần cân nhắc. Các suite ✓ đã fix trong phiên này: base (T1), `cmangaxService`, `responseContract`, `connectorDownloadUtils` (fix parse).

---

## Backlog

- **T1** — sửa 7 suite `__tests__/base/` gãy `require` → **✅ (phiên 1, đã commit tự động bởi hook)**
- **T2** — phân loại + ghi bảng toàn bộ suite đỏ theo 3 nhãn → **✅ (phiên 2, bảng trên); sửa LỖI CODE thuần test còn lại là các mục nhỏ cho phiên sau**
- **M1** — chẻ `electron/main.js` (2716 dòng) theo nhóm IPC → **⏳**
- **M2** — hàng đợi tải song song mang `requestId` cho abort/progress → **⏳ (việc L, rủi ro, cần khảo sát)**
- **U1** — rà thao tác dài trong `src/screens/` không được im lặng → **⏳**
- **U2** — accessibility (`aria-label`, keyboard, `button` thay `div onClick`) → **⏳**
- **U3** — hex màu hardcode trong `.module.css` → biến trong `tokens.css` → **⏳**
- **D1** — doc lệch số (IPC 106→110, test 191→189, 49→189, 27→61, thiếu màn Đọc online, weebdex đã xoá) → **⏳**
