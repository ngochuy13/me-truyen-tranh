# LOOP — Thêm nguồn truyện mới (dán nguyên khối)

> Chế độ **Loop**: mỗi tick = **một nguồn** đi từ probe → backend → test → merge. Tick nào không xong trọn vẹn thì **không commit dở**.
> Sổ: `docs/goal-10-nguon-moi.md` (bằng chứng probe + bảng nguồn) · research từng nguồn `docs/research-n*-<id>-<ngày>.md` · tick log `docs/team-loop-state.md`.

---

**MỤC TIÊU MỖI TICK:** chọn 1 nguồn trong `lib/services/source/source_catalog*.dart` đang `hasBackend: false`, host còn sống, **không** tường đăng nhập/VIP → làm nó **đọc được tới ảnh trang thật** trong app, có test offline + live, merge `main`.

## Bối cảnh
- Repo `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · `main` · Flutter `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`.
- Hiện **12/62 nguồn có backend**: mangadex, truyenqq, foxtruyen, nettruyengg, nettruyenar, suicaodex, mangaball, truyenqqvn, toptruyenzone2, vivicomic, yurineko, comick.
- Hợp đồng: `SourceBackend` (`services/source/source_backend.dart`) — list / search / detail / chapters / pages. Đăng ký trong `defaultBackends` ở `services/manga_api.dart` + set `hasBackend: true` **đúng file** đang chứa id (`source_catalog.dart` hoặc `source_catalog_entries.dart`).
- Engine tái dùng được: `TruyenQQBase` (clone TruyenQQ: `list_grid`/`book_avatar`/`book_name`), engine NetTruyen (`item` + `chapter clearfix` + `image-thumb`), mẫu JSON API (`suicaodex`, `mangaball`, `comick`, `yurineko`).
- Bản Electron cũ ở commit `a84aaf8` có 73 scraper `electron/lib/services/*Service.js` — **spec đã chạy thật để port**, chỉ đọc qua `git show a84aaf8:<path>`, không checkout.
- Danh sách đã probe (sống/chết/login) nằm ở `docs/goal-10-nguon-moi.md` — đọc trước, đừng probe lại thứ đã có kết luận.

## Chính sách probe
- **Cho phép** `curl` GET read-only để lấy DOM/JSON thật. Selector/endpoint **phải có bằng chứng** dán vào research — cấm bịa.
- Probe đủ chuỗi: listing → detail → chapter list → **1 ảnh trang thật trả 200 + content-type image** (kèm Referer nếu cần). Thiếu bước nào ⇒ nguồn chưa xong.
- Gặp tường đăng nhập/VIP/Cloudflare không qua được bằng header thường ⇒ **loại, ghi sổ lý do**, chọn nguồn khác. Không lách.

## Các bước một tick
1. **Chọn nguồn** → ghi ⏳ vào bảng ở `goal-10-nguon-moi.md`. Ưu tiên: dùng lại engine sẵn có > JSON API > HTML riêng.
2. **Research** `docs/research-n<k>-<id>-<ngày>.md`: bảng selector/endpoint + bằng chứng curl + khác biệt so với engine gốc + referer/header ảnh + thứ tự chương (mới-trước hay cũ-trước).
3. **Nhánh** `feat/nguon-<id>` từ `main`. `impact` cho `defaultBackends`, `sourceCatalog` và engine nếu sửa engine chung.
4. **Backend** `lib/services/<id>/<id>_source.dart` (< 400 dòng; engine chung ⇒ tham số hoá, **không copy-paste**). Lỗi parse ⇒ **ném `ApiException`**, không nuốt thành `[]`.
5. **Test**: `test/<id>_source_test.dart` offline với `MockClient` + fixture cắt từ probe thật (`test/support/<id>_fixture.dart`); `test/<id>_live_test.dart` với `tags: ['live']` gọi mạng thật tới ảnh trang.
6. **Wiring**: `defaultBackends` + `hasBackend: true`. **Không đổi `id`** (người dùng lưu lựa chọn theo id).
7. **Gate**: `flutter analyze` 0 · `flutter test` xanh · `flutter test --tags live` xanh cho nguồn mới · `dart format .` 0. `detect_changes()` chỉ được chạm `MangaApi` + catalog + file mới.
8. Commit `feat(nguon): thêm <id> (<engine>)` → `merge --ff-only main` → ghi ✅ + SHA + số test vào sổ + dòng tick vào `team-loop-state.md`.

## Ghi nợ thay vì sửa lan man
- Header ảnh đặc biệt (XOR, token) chưa có đường qua reader/download ⇒ để hàm public + `TODO(BE)` + ghi sổ, không đục pipeline trong tick nguồn.
- Rate-limit 429 ⇒ ghi sổ cho throttle ở downloader.
- Search bị chặn ⇒ trả `[]` + `TODO(BE)` có lý do, các luồng khác vẫn phải chạy.

## Cấm
- Thêm dependency (đã có `http`, `html`, `dart:convert`).
- Commit fixture ghi cả trang HTML hàng trăm KB — cắt đúng phần cần.
- Đổi hành vi nguồn đang chạy khi tham số hoá engine (test cũ phải xanh nguyên).

## Kết thúc tick
Dán: nguồn, engine, SHA, output gate (offline + live), số nguồn có backend sau tick, nguồn đề xuất cho tick sau.
