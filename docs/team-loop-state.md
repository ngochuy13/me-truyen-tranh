# TEAM LOOP — sổ tick

> Sổ vận hành vòng lặp Goal/loop (điều phối bên ngoài, agent con thi công).
> Mỗi tick: một hạng mục trọn vẹn, đủ PHA A→C. Chỉ `THỢ-CODE` ghi file `lib/`/`test/`.

## 🏁 GOAL 2 ĐẠT — 10/10 nguồn (2026-08-26)

Main đạt **12 `hasBackend:true`** = 2 nền (mangadex, truyenqq) + **10 nguồn mới của goal**:
foxtruyen (N3) · nettruyengg / nettruyenar (N2) · suicaodex / mangaball (N4) · truyenqqvn /
toptruyenzone2 / vivicomic (N3-bổ sung) · yurineko / comick (N5). **Gates xanh**: analyze 0 ·
test 191 pass / 15 live skip · format 0. Stop hook hết gác. Chi tiết từng tick trong bảng dưới.

## Tick log

| Tick | Hạng mục | Nhánh/SHA | SOI-CODE | SOI-UIUX | TRƯỞNG-TEST | Kết cục |
|------|----------|-----------|----------|----------|-------------|---------|
| N1 | GOAL2 · hạ tầng đăng ký đa-backend | feat/nguon-registry `254bb37`+`8b248a1` | 0 chặn | ngoài phạm vi → ghi sổ | **ĐẠT** (vòng 2) | merged vào main |
| N1.5 | GOAL2 · bịt lỗ chặn trước khi thêm nguồn | feat/nguon-registry `07ad71b` | — | — | tự kiểm 3 cổng | merged vào main |
| 1 | T1 — tách live test bằng `tags` | test/t1-tag-live (HEAD `d931e68` *ô nhiễm*) | chặn trong phạm vi = đúng 2 file T1 | ngoài phạm vi → ghi sổ | ĐẠT | kỹ thuật xong; **chưa merge** (cây bị session ngoài ghi đè) |
| N2 | GOAL2 · engine NetTruyen (`nettruyengg`, `nettruyenar`) | feat/nguon-nettruyen `4e93a04`+`3ae94ca` | **0 chặn** (vòng 2: sửa `_chaptersFromApi` nuốt lỗi → ném + N12, gates xanh) | 0 ngoài phạm vi (ghi nợ F5/F6) | ĐẠT (8/8 bug-case guard offline N1–N13 + 2 live thật) | **merged vào main** — cây `83d1a0d` chứa engine (session chủ cây commit thẳng lên main sau ghi chú cũ) |
| N3 | GOAL2 · tách TruyenQQBase tham số hoá + nguồn `foxtruyen` | main `b369692` | 0 chặn (selector theo domain, tách base giữ id) | 0 ngoài phạm vi | (do session chủ cây) | **merged vào main** — `b369692`; main đạt **5 nguồn `hasBackend: true`** + T2(`8fc5ede`)+R1(`cfa17d1`) cùng cây |
| N4 | GOAL2 · nguồn JSON API `suicaodex` + `mangaball` | tick/n4-suimanga → main `45c2a0c` | 0 chặn (impact `defaultBackends` LOW) | 0 ngoài phạm vi | ĐẠT (analyze 0 · 152 pass/9 live skip · format 0) | **merged vào main** — `45c2a0c`; +`source_catalog_entries.dart` (mangaball) + `source_catalog.dart` (suicaodex) |
| N3-bổ sung | GOAL2 · 3 nguồn HTML tĩnh `truyenqqvn`+`toptruyenzone2`+`vivicomic` | tick/n3b-html → main `f271f62` | 0 chặn (`MangaApi`+`sourceCatalog`; `detect_changes` LOW) | 0 ngoài phạm vi | ĐẠT (analyze 0 · 170 pass/12 live skip · format 0) | **merged vào main** — `f271f62`; main **8/10 goal** |
| N5 | GOAL2 · nguồn `comick`+`yurineko` (chốt 10/10) | worktree (2 agent) → main `87fe6db`+`1a51178` | 0 chặn (impact `defaultBackends` LOW) | ngoài phạm vi (XOR header pipeline) → ghi sổ | ĐẠT (analyze 0 · 191 pass/15 live skip · format 0) | **merged vào main** — `87fe6db` (yurineko) + `1a51178` (comick); main **10/10 goal 🏁** |

## Ghi chú tick N4 (điều phối độc lập, 2026-08-26)

- THỢ-CODE của điều phối này hoàn tất `suicaodex` + `mangaball` trong worktree cách ly (base `b369692`): 0 issues · 139 pass/9 live skip · format 0. Impact `defaultBackends` **LOW**. TODO(BE): endpoint search MangaBall (`search_type=search&keyword`) chưa verify thật.
- **Merge bằng port thủ công** (worktree base lệch trước S1): copy 2 backend mới (`suicaodex`+`mangaball`) + test + fixture, rồi tự wiring trên main hiện tại — thêm import + `defaultBackends` trong `manga_api.dart`, set `hasBackend:true` **đúng chỗ id đang sống** sau S1 (`suicaodex` đã sẵn trong `source_catalog.dart`; `mangaball` thêm vào `source_catalog_entries.dart`). **Bài học:** sau S1 chia đôi registry, phải kiểm id nằm file nào rồi mới set `hasBackend`, tránh trùng id (đã dính bug 62→61).
- 🚩 **Mâu thuẫn mục tiêu (đã hoá giải):** session chủ cây từng tuyên bố "ĐẠT GATE 5/5 — chế độ bảo trì", nhưng goal active vẫn là **10 nguồn** nghĩa là tick N4+N3-bổ sung+N5 vẫn phải chạy tiếp (Stop hook vẫn gác). Giờ main đã **8/10**; còn `comick`+`yurineko` (N5).
- N4 đã merged vào main (`45c2a0c`), so với worktree cũ `agent-a061…` đã gỡ.

## Ghi chú tick N3-bổ sung (điều phối độc lập, 2026-08-26) — merged `f271f62`

- THỌ-CODE trong worktree cách ly làm 3 nguồn HTML tĩnh: `truyenqqvn` (engine khác hẳn TruyenQQ — URL `/{slug}`+`/{slug}/chapter-{N}`, CDN `cc3t.net`, referer bắt buộc, ảnh `data-src`, home không phân trang → dùng `/truyen-hot`), `toptruyenzone2` (CDN `sNN.anhvip.xyz` referer bắt buộc, chapterId `data-chapter`+`data-id`, URL ảnh `//sNN` prefix `https:`), `vivicomic` (không referer, `/danh-sach-truyen?page=N` div.card, chương `/{slug}-chap-{n}`).
- **Port lên main** (worktree base lệch): copy 3 backend + test + fixture, wiring `manga_api.dart` (import + `defaultBackends`), set `hasBackend:true` đúng file sau S1 (`truyenqqvn` → `source_catalog_entries.dart`; `toptruyenzone2` + `vivicomic` → `source_catalog.dart`). detect_changes: chỉ `MangaApi`+`sourceCatalog` → **LOW**.
- Gates trên main sau merge: **analyze 0 · test 170 pass / 12 live skip · format 0**. main đạt **10 `hasBackend:true` = 8 nguồn mới của goal (8/10)** — còn `comick`+`yurineko` (N5).

## Ghi chú tick N5 (điều phối độc lập, 2026-08-26) — merged `87fe6db`+`1a51178` → 10/10 🏁

- 2 THỌ-CODE chạy song song, mỗi con worktree cách ly: `yurineko` (JSON API list/detail `/api/v1/mangas` số nhiều + **ảnh mã hoá XOR** — `fetchDecodedImage` gửi header `X-Ik` + `xorDecode` `out[i]=raw[i]^key[i%16]`, key hex 32 của `imgKey`; thumbnail tuyệt đối/tương đối xử cả hai) và `comick` (JSON API feed `/api/chapters/latest?lang=vi&page=N`, chương `/api/comics/{slug}/chapter-list` chuẩn hoá `oldestFirst`, pages `chapter.images[].url` tuyệt đối, referer `https://comick.live/` bắt buộc — hotlink 403 thiếu).
- **Port lên main** (worktree base lệch): copy 2 backend + test + fixture, wiring `manga_api.dart` (import + `defaultBackends`, chốt **12 keys**), set `hasBackend:true` đúng file sau S1 (`comick` → `source_catalog_entries.dart`; `yurineko` → `source_catalog.dart`). detect_changes: chỉ `MangaApi` + catalog → **LOW**.
- **TODO(BE) nổi bật:** (1) comick search bị Cloudflare chặn → `[]` + TODO; (2) comick **rate-limit 429** — cần throttle ở downloader; (3) yurineko **XOR + header X-Ik chưa có đường qua pipeline ảnh hiện tại** (reader/download chỉ có Referer toàn cục) — `fetchDecodedImage`/`xorDecode` đã public sẵn để tick sau nối.
- Gates trên main sau merge: **analyze 0 · test 191 pass / 15 live skip · format 0**. main đạt **12 `hasBackend:true` = 10 nguồn mới của goal → 10/10 🏁**; Stop hook hết gác.

## Ghi chú tick N3 (điều phối độc lập, 2026-08-26)

- Research N3 (`docs/research-n3-foxtruyen-2026-08-26.md`) đã chốt bản đồ port `foxtruyen`.
- Trong lúc THỢ-CODE của điều phối này làm worktree (HEAD cũ `83d1a0d`, chưa commit), **session chủ cây đã commit thẳng lên main**: `b369692` tách `TruyenQQBase` + `foxtruyen` đúng spec (selector theo domain, referer `https://foxtruyen2.com/`, search CSRF, ảnh scope `img.lazy`; `truyenqq` giữ id) — rồi `8fc5ede` (T2: test HistoryStore/LibraryStore) và `cfa17d1` (R1: retry download).
- **KHÔNG merge** — main HEAD `cfa17d1` đã vượt, diff worktree trùng nội dung. Điều phối gỡ worktree thừa, không tạo commit trùng.
- Main giờ: **5 nguồn `hasBackend: true`** (mangadex :38, truyenqq :45, **foxtruyen :70**, nettruyenar :155, nettruyengg :360) → **3/10 goal**. Còn lại: N3 còn `truyenqqvn`/`toptruyenzone2`/`vivicomic` (engine riêng), N4 `suicaodex`/`mangaball`, N5 `comick`/`yurineko`.
- **Gates trên main (điều phối chạy):** analyze **0** · test **137 pass / 6 live skip** · format **0 changed**. Xanh.

## Ghi chú tick 1 (T1)

- **Mục tiêu:** `truyenqq_live_test.dart` (và mọi test đụng mạng thật) gắn `@Tags(['live'])`; thêm `dart_test.yaml` loại `live` khỏi suite mặc định → `flutter test` offline xanh, không nhầm lỗi code với lỗi mạng.
- **Bối cảnh:** TONG-HOP gate mục 2 nhắc `screens_smoke_test.dart` đỏ 2 case (Home/Detail) do dựng với MockClient — kiểm trong PHA A xem có dính mạng thật không.
- **Thứ tự:** B2/B4 đóng (e4e87db) → không còn B mở. Ưu tiên kế tiếp = hạ tầng test → T1 trước T2 (đúng thứ tự backlog + là tiền đề gate).

## Kết quả tick 1 (T1)
- **Phạm vi:** `test/truyenqq_live_test.dart` (named-arg `tags: ['live']` vào đúng 2 test live — annotation `@Tags` bị test_api 0.7.11 chặn ở cấp library) + `dart_test.yaml` mới (skip tag live). Test registry `:9-12` không tag.
- **3 cổng (điều phối tự chạy):** analyze **1 info** `curly_braces` @ screens_smoke_test.dart:74 (ngoài T1, do ô nhiễm) · test **+86 ~2 pass** (2 live skip; smoke Home/Detail **đều pass** — không còn đỏ như note cũ) · format **0 changed**.
- **TRƯỞNG-TEST: ĐẠT.** Chạy `--tags live --run-skipped` qua mạng thật +2 xanh.
- **⚠️ Chưa merge:** cây bị **agent/session ngoài** ghi đè — HEAD `d931e68` cuốn T1 lẫn nhiều file ngoài phạm vi (lib/ format, screens_smoke, docs...) do bên khác commit gộp. `git status` sạch (đã bị họ commit). Điều phối **cấm** viết lại lịch sử / merge non-ff → giữ nguyên trạng, surface cho người dùng quyết xử lý cây trước khi merge nhánh.
- **Ghi chú TRƯỞNG-TEST (không chặn):** message skip trong `dart_test.yaml` nên viết `flutter test --tags live --run-skipped` (config skip không bị `--tags` ghi đè). Để tick sau sửa nếu còn chạm file.

## ⏸ Loop DỪNG — chờ người dùng xử lý cây (tick 1)

- Người dùng chọn xử lý cây ô nhiễm (gỡ T1 khỏi `d931e68` / merge riêng) **trước khi** đi tick 2.
- `main` **không đụng** (vẫn `dbb1f90`). Nhánh `test/t1-tag-live` bị session ngoài gộp đè, HEAD `d931e68`.
- Nội dung T1 = đúng 2 file: `test/truyenqq_live_test.dart` + `dart_test.yaml` (đã xác minh, đạt 3 cổng trong phạm vi).
- Sau khi người dùng xác nhận cây sạch → đi tiếp **T2** (`HistoryStore`/`LibraryStore` chưa có test).

## GOAL 2 mở 2026-08-25 — 10 nguồn truyện mới

Chủ repo giao goal thứ hai: **kiếm 10 nguồn mới + code vào app**. Chốt chính sách:
**cho probe read-only** · **ưu tiên VN engine-family** · **chia tick theo engine**.
Chi tiết + bằng chứng: `docs/goal-10-nguon-moi.md`.

### Bằng chứng điều phối tự probe (2026-08-25)
- Quét 61 host catalog: **41 sống**, 20 chết/chặn.
- Commit `a84aaf8` có **73 scraper Electron đã chạy thật** → dùng làm spec port, không đoán selector.
- `manhwatv`+`foxtruyen` = clone engine TruyenQQ; `nettruyenar` = engine NetTruyen kinh điển.
- ⚠️ **OTruyen: duyệt được, ĐỌC KHÔNG được.** API `otruyenapi.com` 200 OK, bìa
  `img.otruyenapi.com` 200 image/jpeg, nhưng `chapter_api_data` → `sv1.otruyencdn.com`
  http=000, TLS treo, đã thử 3 IP + port 80. ⇒ chưa ship được làm nguồn thật.
- Loại vì tường đăng nhập/VIP trong service cũ: `manhwatv`(14), `comicvn`(21),
  `vietmessenger`(20), `goctruyentranh`(13), `luottruyen`(12), `cmangax`(login5+vip3).

### Nền của nhánh `feat/nguon-registry` (điều phối tự chạy trước khi giao)
- Cắt từ `d931e68` (nhánh `test/t1-tag-live`) vì cần `dart_test.yaml` của T1. **`main` không đụng.**
- analyze **1 info** (`curly_braces` @ screens_smoke_test.dart:74) · test **86 pass / 2 skip live** · format **0 changed**.

### Tick N1 — PHA C: TRƯỞNG-TEST phán **KHÔNG ĐẠT** (vòng 1)

3 cổng xanh (analyze 0 · 88 pass/2 skip · format 0) và `source_registry_test.dart` gác **thật**
(hai nguồn sự thật độc lập, không tautology) — nhưng nó gác *drift id catalog↔backend*, **không gác
hành vi nào commit này đổi**: `imageReferer`, `setLang` fan-out, constructor/fallback đều 0 test.

**Rủi ro lớn nhất:** `implements`→`extends` gỡ mất chốt compile-time. Trước đây `implements` ép mọi
backend khai `referer`; giờ có mặc định `=> null` ⇒ **nguồn mới quên `@override referer` = compile sạch,
test xanh, ảnh 403 im lặng** — tái sinh bug `3510b2a`, đúng lúc sắp thêm 10 nguồn mà nettruyenar/
nettruyengg/foxtruyen đều BẮT BUỘC Referer.

**Bằng chứng phụ:** test Referer duy nhất (`download_manager_test.dart:16-24`) tự set
`ImageHeaders...value` rồi mới kiểm → test đầu tiêu thụ, không phải đầu sản xuất.
`_backends['mangadex']!` từ "không bao giờ nổ" thành đường crash thật do chữ ký mới mở ra.
`imageReferer` dùng `?.` còn `_backend` có fallback → bất đối xứng, hôm nay đúng nhờ may.

Danh sách phải sửa (gộp với SOI-CODE) → trả THỢ-CODE vòng 2.

### Tick N1 — PHA C vòng 2: **ĐẠT**

Con nghiệm thu không đọc suông mà dựng **ma trận 13 phép đột biến** trên bản sao scratchpad.
**9/13 bị bắt đúng tên test.** Duyệt cả 2 chỗ thợ tự lệch (bỏ hẳn nhánh lùi ngầm là ĐÚNG — giữ nó thì
C1 không thể xanh; và nó truy đủ 3 lối ghi `_source.value` để chứng minh `StateError` không tới được ở prod).

**3 lỗ nó tìm ra mà thợ KHÔNG khai:**
- **M9** — nguồn mới `hasBackend:true` quên `@override referer` ⇒ **12/12 test vẫn xanh**, ảnh 403 trắng màn.
- **M10** — bỏ `..setLang(_lang)` lúc dựng lười ⇒ xanh. Kịch bản thật: đổi ngôn ngữ EN → chuyển nguồn → nhận chương tiếng Việt.
- **M11** — gỡ `assert` ⇒ xanh.
- (M7 — bỏ memo-hit ⇒ D1 vẫn xanh, chỉ B1 cắn *tình cờ*.)

### Tick N1.5 — bịt lỗ (`07ad71b`)
Lấy phương án **rẻ hơn** đề xuất của thợ: trả `SourceBackend.referer` về **abstract** (xoá `=> null`)
⇒ quên khai là **lỗi BIÊN DỊCH**, không cần đụng `source_catalog.dart`.
Bằng chứng: `non_abstract_class_inherits_abstract_member — Missing concrete implementation of 'getter SourceBackend.referer'`.
Thêm seam `MangaApi.withFactories` (tick sau cần để tiêm fake cho 9 nguồn) + B4/D2/C3, B2 nới ra cả 3 cache,
`switchSource` kiểm tra sớm (hết trạng thái nửa vời: đổi `_source.value` + bắn listener rồi mới ném).
**3 cổng (điều phối tự chạy):** analyze **0** · test **101 pass / 2 skip** · format **0 changed**.

### Nợ mang sang tick N2 (thêm nguồn)
- `HistoryStore`/`LibraryStore` vẫn **0 test** (nợ cũ T2).
- `SourceBackend` chưa có `close()` — `http.Client` vẫn không ai đóng (lười chỉ giảm *số* client).
- `manga_source.dart:9-12` còn lời chú thích sai y hệt 2 chỗ đã sửa ("chọn chúng thì dữ liệu vẫn quay về MangaDex").
- Mỗi scraper mới nên có 1 case tag `live`: GET ảnh thật kèm `downloadImageHeaders()` → `expect(status, 200)`.
  A6 chỉ bắt referer *sai host*, không bắt được 403 thật.
- **GitNexus index stale** (`98f3ea3`): `detect_changes` trả `changed_count: 0` cho cả 6 file — **không** phải bằng chứng an toàn.

### Tick N2 — engine NetTruyen (`nettruyengg`+`nettruyenar`) — PHA A + PHA C do điều phối (bản bên ngoài)

**Trạng thái mid-tick:** WIP đang được **session ngoài ghi song song** vào cùng working tree
(nhánh `feat/nguon-nettruyen` = main). Trong lúc điều phối chạy PHA A→C, engine + test cứ
lớn dần: `lib/services/nettruyen/` (base + gg + ar + parse tách riêng), `test/nettruyen_source_test.dart`
(N1–N11 offline), `test/nettruyen_live_test.dart` (2 live), fixture, `dart_test.yaml` tag live.
Gate giữa lúc kiểm: **analyze 0 · test 112 pass / 4 skip (2 live) · format 0 changed**.

**PHA A (3 con read-only):**
- SOI-CODE: cấu trúc base+subclass+wiring (`defaultBackends`/`hasBackend`) OK; `oldestFirst` dùng helper.
  Không có lỗi **chặn** parse; chỉ nên sửa (DRY `_ua`/timeout/`chapterNumber`/`_resolve`, unwrap `.asmx`,
  over-claim `data-sv1/sv2`).
- SOI-UIUX: F1 — referer tải ảnh **không chốt theo task** (đọc globals ở từng ảnh, đổi nguồn giữa chừng
  ⇒ ảnh cũ tải bằng referer mới, dễ 403 hơn với 2 nguồn mới). F2 — smoke test Plugin chỉ dựng 1 nguồn.
  Cả hai **ngoài phạm vi N2** → ghi nợ, không sửa trong tick.
- SĂN-TÍNH-NĂNG: 3 đề xuất (đọc-offline trọn vẹn / lọc+sort offline / trạng thái đọc chương) → research file.

**PHA C (2 con nghiệm thu, đọc lại diff final):**
- SOI-CODE (lần cuối): base đã tách parse (`nettruyen_parse.dart`), 166 dòng. **CHẶN duy nhất** =
  `nettruyen_live_test.dart` chỉ assert `isNotEmpty` ⇒ API hỏng rơi 20 chương DOM vẫn xanh. Nên sửa:
  bỏ nuốt lỗi im lặng `catch (_) => []`; đọc `data-sv1/sv2` cho khớp comment. Gợi ý: DRY, guard chapter_id, selector bìa.
- TRƯỞNG-TEST: **KHÔNG ĐẠT**. Nhánh failure của bug trọng tâm "1325→20" không có test nào chặn
  (N4/N5 chỉ pin happy-path JSON sạch; live `isNotEmpty` = xanh giả). Bắt buộc sửa trước khi merge:
  1) test offline API trả SOAP/`<string>`/CDATA/`data`≠List → phải NÉM/báo rõ, không im lặng rơi 20;
  2) live assert số chương ≥ vài trăm; 3) khớp code với comment sv1/sv2 (implement hoặc bỏ).

**Chốt điều phối:** KHÔNG merge. KHÔNG tự sửa `lib/`/`test/` vì tree đang bị session ngoài ghi song song
(vi phạm luật 1-writer). List phải sửa (tối đa 2 vòng) đã ghi rõ trong mục TRƯỞNG-TEST ở trên.
**Chờ user quyết định** giữa: (a) giao list này cho session thi công đang sở hữu tree, (b) chờ cây ổn định
rồi điều phối tự vào vòng 1. Gate chung: analyze 0, test offline xanh, format 0 — đạt; N2 chỉ còn thiếu
test failure-path.

## Ghi chú tick N2 (điều phối độc lập bổ sung, 2026-08-26)

- Tick N2 **thi công xong + 3 cổng xanh offline**: engine NetTruyen `4e93a04`
  (`nettruyengg` + `nettruyenar`, tách `nettruyen_parse.dart`), vòng-2 fix
  `3ae94ca` (bỏ `catch` nuốt lỗi trong `_chaptersFromApi` → lỗi API chương NÉM
  thay vì im lặng rơi xuống DOM-20; fallback DOM chỉ còn khi API trả data rỗng).
  Run lại: analyze **0** · test **+114 ~4** (N1–N13 offline + 2 live thật) · format **0 changed**.
- `nettruyengg` + `nettruyenar` đã đăng ký backend thật (`hasBackend: true`).
  `toptruyentranh` **KHÔNG** wire (probe: CDN ảnh `sv1.otruyencdn.com` chết — ghi sổ loại).
- **Cập nhật trạng thái merge:** cây main HEAD `83d1a0d` **chứa trọn engine N2**
  (`4e93a04` → `d3052db` → `83d1a0d`, commit thẳng lên main bởi session chủ cây
  sau khi ghi chú cũ). ⇒ **N2 đã vào main**, tổng **4 nguồn `hasBackend: true`**
  (mangadex :38, truyenqq :45, nettruyenar :154, nettruyengg :359) = **2/10 goal**. Mục tiêu 10 nguồn chưa đạt.
- Nợ còn treo cho N3: live test chưa assert số chương ≥ ngưỡng; nhánh
  `_chaptersFromApi` khi API 2xx mà `data` ≠ List vẫn rơi DOM (chưa có test SOAP/`<string>`/CDATA);
  comment `data-sv1`/`sv2` chưa khớp code (đọc hay bỏ); `AGENTS.md`/`CLAUDE.md` đang bị re-index
  ghi đè ngoài phạm vi.

## ⏸ Tick N3 — chờ session song song (điều phối bên ngoài đã ghi research)

- Research N3 `docs/research-n3-foxtruyen-2026-08-26.md` đã có (session song song
  *đang sở hữu cây*): engine TruyenQQ tham số hoá → `foxtruyen` (+ giữ `truyenqq`).
- Điều phối này tôn trọng luật 1-writer: **không thi công N3 song song** trong lúc
  session khác đang ghi cùng working tree. Chờ user chốt quyền sở hữu cây trước khi
  điều phối vòng N3 riêng.

## Tick N2+N3 — merged (điều phối, 2026-08-26)

- **N2 đã MERGE**: nhánh `feat/nguon-nettruyen` được session ngoài fast-forward vào `main`
  (`83d1a0d`). Xác minh lại trên main: analyze **0** · test **114/~4** · format **0 changed**. Blocker cây 2-session hết.
- **N3 đã MERGE**: nhánh `feat/n3-foxtruyen` (`b369692`) — tách engine `TruyenQQBase`
  (`lib/services/truyenqq/truyenqq_base.dart`, 291 dòng, tham số hoá config qua getters)
  + `TruyenQQBackend` con (13 dòng, giữ hành vi y hệt) + `FoxTruyenBackend`
  (`lib/services/foxtruyen/foxtruyen_source.dart`, selector theo domain, search bắt buộc token CSRF).
  Catalog `foxtruyen` → `hasBackend:true`; `MangaApi.defaultBackends` + import. Test offline
  `foxtruyen_source_test` (+ regression truyenqq không gửi token) + `foxtruyen_live_test` (tag live).
  3 cổng (điều phối tự chạy lại): analyze **0** · test **124/~6** · format **0 changed**. ff-only vào main, xoá nhánh.
- **Đóng GATE còn lại**: T2 ⏳ (HistoryStore/LibraryStore 0 test) · R1 ⏳ (download_manager không retry) ·
  S1 ⏳ (detail_page 444 / download_manager 409 / source_catalog 406 > 400).

## Tick N3+T2+R1+S1 — merged → ĐẠT GATE (2026-08-26)
- N3 `feat/n3-foxtruyen` `b369692` merged: engine `TruyenQQBase` tham số hoá + `FoxTruyenBackend` (`foxtruyen` hasBackend:true), search token CSRF, offline+live test. Gates xanh.
- T2 `test/t2-store-tests` `8fc5ede` merged: `resetForTest()` seam + `history_store_test` + `library_store_test`.
- R1 `fix/r1-download-retry` `cfa17d1` merged: `downloadToFile` retry 3 lần/lỗi thoáng qua; tách `download_network.dart` → `download_manager.dart` 376 dòng.
- S1 `uiux/s1-split-large-files` `b86c725` merged: detail_page 444→233 (+detail_header/description/chapter_tile), source_catalog 406→193 (+source_catalog_entries). Không file lib >400 (max home_page 399).
- GATE 5/5: analyze 0 · format 0 · test 137/~6 · B2/B4 đóng · T1/T2 đóng · không file >400 · uiux-findings 0 mục L (F1–F3, F5–F6, U1–U4, UI1–UI6 đều S/M, không nặng mới). **BÁO ĐẠT GATE → sang chế độ bảo trì (tick F từ SĂN-TÍNH-NĂNG).**

## 🏁 ĐẠT GATE — 2026-08-26 (điều phối)

Toàn bộ điều kiện dừng loop đã thoả trên `main` (tip `b86c725`):
1. `flutter analyze` **0** · `dart format .` **0 changed** · `flutter test` **137 pass / 6 skip (live)** xanh.
2. Mọi mục B còn mở đóng hết: **B2** ✅ **B4** ✅.
3. **T1** ✅ (live test tag riêng) · **T2** ✅ (`HistoryStore`+`LibraryStore` có test, commit `8fc5ede`).
4. Không file nào trong `lib/` > 400 dòng (S1 ✅ — `detail_page`→233, `source_catalog`→193; home_page 399).
5. `docs/uiux-findings.md` không còn mục MỚI mức nặng.

Nguồn backend thật hiện có: **mangadex · truyenqq · foxtruyen · nettruyengg · nettruyenar** (5) — N2+N3 đã merge.
Backlog mở còn lại (F, không chặn GATE): N4 (truyengihot/vnnextstory/suicaodex/yurineko), N5 (hangtruyen + dọn catalog).
Chuyển sang **chế độ bảo trì**: mỗi tick lấy một đề xuất `SĂN-TÍNH-NĂNG` (mục F).
