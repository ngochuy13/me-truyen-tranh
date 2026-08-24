# GOAL — Tối ưu code + UI + UX (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Goal** (chạy nhiều phiên tới khi đạt gate). Sửa `<>` nếu đổi máy.

---

**MỤC TIÊU:** đưa app Mê Truyện Tranh (Manga Crawler) về chuẩn "senior" đo được — test xanh thật, file không phình, màn hình không im lặng — mà **không đổi hành vi tải/parse của bất kỳ connector nào**.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh`
**Stack:** Electron 33 + React 19 + TypeScript + Vite 6 + Zustand 5, **pnpm ≥ 10**.
**Quy mô (đo 2026-08-24):** `src/` 54 file `.ts/.tsx` (~4.4k dòng) · `electron/` 415 file `.js` (~94k dòng, gồm test) · 189 file test Jest · **61 connector** trong `REGISTRY` · 71 service · **110** `ipcMain.handle`.

**Đọc trước khi làm bất cứ gì (bắt buộc):**
- `AGENTS.md` / `CLAUDE.md` — luật GitNexus: **chạy `impact({target, direction:"upstream"})` trước khi sửa một symbol**, `detect_changes()` trước khi commit, cảnh báo nếu HIGH/CRITICAL.
- `ARCHITECTURE.md` — 18 mục, đọc kỹ **§8 tầng connector** (hợp đồng connector, 3 lớp base, 14 bước `downloadChapter`), **§16 công thức thêm site**, **§18 rủi ro khi tiếp quản**.
- `README.md` — cách chạy, cách đóng gói, danh sách **màn hình đã dựng** và **phần backend chưa nối UI**.
- `src/styles/tokens.css` — token màu/độ mờ/bo góc là nguồn sự thật. **Không hardcode màu**, CSS Modules (`.module.css`), không inline style.

**⚠️ Bẫy môi trường:** biến `ELECTRON_RUN_AS_NODE=1` có sẵn trong terminal VS Code/Claude Code khiến `electron .` chạy như Node và crash tại `app.whenReady()` mà **không log gì**. Muốn chạy app: `env -u ELECTRON_RUN_AS_NODE pnpm dev`.

## Định nghĩa HOÀN THÀNH (gate, phải đo, không được tự nhận)

1. `pnpm typecheck` → **0 lỗi**. *(Đo 2026-08-24: sạch — gate này là **giữ**, không phải **đạt**; mọi lần chẻ file phải đo lại.)*
2. `npx jest` → xanh. **Hiện đang ĐỎ: 38 suite / 114 test fail, 3487 pass** (đo 2026-08-24). Mỗi test đỏ phải được xếp đúng **một** nhãn, kèm output làm bằng chứng:
   - **LỖI CODE** — sửa. Ví dụ đã xác định: 7 suite trong `electron/lib/__tests__/base/` chết ở dòng `require('./BaseConnectorService')` — file thật nằm ở `electron/lib/base/BaseConnectorService.js`, đường dẫn tương đối gãy sau khi tách test ra `__tests__/`. Đây là **fix đường dẫn, không phải viết lại test**. `cmangaxBasic.test.js` cũng fail 3 case **không** dính mạng.
   - **CẦN MẠNG** — suite có chữ `(network)` / `Functional` / `Integration` gọi site thật (`comixCrypto`, `dtveBookFunctional`, `luottruyenFunctional`, `gocTruyenTranhFunctional`, `connectorErrorHandling.integration`…). Chạy tách, in output chứng minh fail vì mạng/domain chết, **không được lờ đi và không được tính là xanh**.
   - **DOMAIN CHẾT** — site đã đổi tên miền → cập nhật `extraDomains` trong connector + `connectors/defaultTestUrls.js`, hoặc ghi rõ site đã sập.
3. `pnpm build` chạy được (typecheck + vite build).
4. **Không file nào trong `electron/lib/services/` > 900 dòng và `electron/main.js` phải nhỏ lại.** Hiện: `main.js` **2716**, `batcaveService.js` 1233, `dtveBookService.js` 1189, `minotruyenService.js` 1144, `mangaballService.js` 1125, `comixService.js` 1056, `diliberService.js` 980, `connectors/index.js` 968, `JsPluginManager.js` 840.
   `main.js` chứa **110 IPC handler** trong một file — tách theo nhóm (core / offline library / ebook / plugin / auth) thành `electron/lib/ipc/<nhóm>.js`, mỗi module xuất một hàm `register(ipcMain, deps)`. **Tách là dời code, không viết lại logic.**
5. **Không file nào trong `src/` > 200 dòng.** Hiện: `types/electron-api.ts` 313, `types/domain.ts` 275, `store/useQueueStore.ts` 207. (File `types/*` được miễn nếu chỉ là khai báo kiểu thuần — nói rõ khi miễn.)
6. Backlog dưới đây đóng hết, mỗi mục một commit riêng **hoặc** một dòng lý do bỏ trong `docs/TONG-HOP.md` (chưa có file này → tạo ở phiên đầu, đây là sổ trạng thái để phiên sau không làm lại):
   - **T1** sửa 7 suite `__tests__/base/` gãy `require` (xem gate 2) — **rẻ nhất, làm trước**.
   - **T2** phân loại + ghi bảng toàn bộ 38 suite đỏ theo 3 nhãn ở gate 2.
   - **M1** chẻ `electron/main.js` (2716 dòng) theo nhóm IPC.
   - **M2** hàng đợi tải chạy **tuần tự** vì cờ abort và kênh progress trong `main.js` đều là **global** (`ARCHITECTURE.md` §8.4, `README.md`). Muốn tải song song nhiều chương thì phải cho abort/progress mang `requestId` — **việc L, có rủi ro, khảo sát trước khi sửa**.
   - **U1** rà mọi thao tác dài trong `src/screens/` (tải, quét trùng, đóng gói, load online) — **không được im lặng**: phải có trạng thái đang chạy, có thông báo lỗi đọc được, có nút huỷ nếu backend hỗ trợ. Liệt kê chỗ nào thiếu trước khi sửa.
   - **U2** accessibility: nút chỉ có icon phải có `aria-label`, vùng bấm đọc truyện phải bấm được bằng bàn phím, không dùng `div onClick` thay `button`.
   - **U3** màu/spacing hardcode trong `.module.css` → thay bằng biến trong `src/styles/tokens.css`. Grep hex màu trong `src/**/*.module.css` để lấy danh sách.
   - **D1** doc lệch số, sửa cho khớp thực tế: `ARCHITECTURE.md` ghi "106 IPC / 191 test" (thực tế **110** / **189**), `electron/lib/README.md` ghi "49 test / 27 site" (thực tế **189** / **61**), bảng "Màn hình đã dựng" trong `README.md` **thiếu màn Đọc online** (`src/screens/read/`) mới thêm; `ARCHITECTURE.md` §8.1 + §18 còn nhắc `connectors/disabled/weebdex` nhưng **thư mục đó đã bị xoá**.

## Cách làm mỗi phiên

- Mỗi phiên chọn **1–2 mục**, không ôm cả backlog. Thứ tự: **test đỏ (T1, T2)** → **doc sai (D1)** → **UX im lặng (U1)** → **accessibility (U2, U3)** → **refactor (M1, M2)**.
- Trước khi sửa một hàm/lớp: `impact` upstream, báo blast radius trong câu trả lời.
- Sau mỗi mục: `pnpm typecheck` + `npx jest <file liên quan>`, rồi commit trên nhánh `opt/<slug>` (branch từ `main`). **KHÔNG push, KHÔNG merge vào `main`** — chờ tao bảo.
- Cập nhật trạng thái mục đó trong `docs/TONG-HOP.md` (✅/⏳ + số dòng thật + số test thật).

## Cấm

- **Cấm đụng logic parse/tải của connector khi đang làm việc UI.** 61 site có test riêng và `responseContract.test.js` ràng buộc hình dạng response — nếu buộc phải đụng, nói trước.
- Cấm thêm dependency mới (Redux/RTK/React Query/component library…) — app dùng **Zustand + CSS Modules** và **thế là đủ ở quy mô này**.
- Cấm gọi IPC bằng `window.electronAPI` rải rác trong component — mọi lời gọi đi qua `src/api/client.ts` (`getApi` / `isOk` / `errorOf` / `safeCall`).
- Cấm tuyên bố "nhanh hơn / mượt hơn X%" nếu chưa đo. Chưa đo thì viết thẳng "chưa đo, kỳ vọng…".
- **Cấm xoá test hoặc thêm `.skip` để cho xanh.** Test đỏ = phân loại theo gate 2, sửa hoặc chứng minh là mạng.
- Cấm chạy `pnpm dist` / `pnpm dist:mac` để "kiểm tra" — đóng gói mất vài phút và không phải gate.
- Cấm sửa code chỉ vì "cho đẹp" mà không nằm trong gate ở trên.

## Báo cáo cuối mỗi phiên (bằng tiếng Việt, ngắn)

| Mục | file:line | Đã làm gì | Bằng chứng (typecheck/jest/số dòng) |
|-----|-----------|-----------|--------------------------------------|

Kết thúc bằng: còn lại bao nhiêu mục trong gate, số suite đỏ còn lại, và mục kế tiếp nên làm là gì.
