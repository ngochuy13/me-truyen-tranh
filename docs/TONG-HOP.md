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

---

## Backlog

- **T1** — sửa 7 suite `__tests__/base/` gãy `require` → **✅ (phiên 1, nhánh `opt/t1-base-tests`)**
- **T2** — phân loại + ghi bảng toàn bộ 38 suite đỏ theo 3 nhãn → **⏳ chưa làm** (mới làm phần base)
- **M1** — chẻ `electron/main.js` (2716 dòng) theo nhóm IPC → **⏳**
- **M2** — hàng đợi tải song song mang `requestId` cho abort/progress → **⏳ (việc L, rủi ro, cần khảo sát)**
- **U1** — rà thao tác dài trong `src/screens/` không được im lặng → **⏳**
- **U2** — accessibility (`aria-label`, keyboard, `button` thay `div onClick`) → **⏳**
- **U3** — hex màu hardcode trong `.module.css` → biến trong `tokens.css` → **⏳**
- **D1** — doc lệch số (IPC 106→110, test 191→189, 49→189, 27→61, thiếu màn Đọc online, weebdex đã xoá) → **⏳**
