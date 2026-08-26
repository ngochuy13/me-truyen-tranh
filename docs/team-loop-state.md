# TEAM LOOP — sổ tick

> Sổ vận hành vòng lặp Goal/loop (điều phối bên ngoài, agent con thi công).
> Mỗi tick: một hạng mục trọn vẹn, đủ PHA A→C. Chỉ `THỢ-CODE` ghi file `lib/`/`test/`.

## Tick log

| Tick | Hạng mục | Nhánh/SHA | SOI-CODE | SOI-UIUX | TRƯỞNG-TEST | Kết cục |
|------|----------|-----------|----------|----------|-------------|---------|
| N1 | GOAL2 · hạ tầng đăng ký đa-backend | feat/nguon-registry `254bb37`+`8b248a1` | 0 chặn | ngoài phạm vi → ghi sổ | **ĐẠT** (vòng 2) | merged vào main |
| N1.5 | GOAL2 · bịt lỗ chặn trước khi thêm nguồn | feat/nguon-registry `07ad71b` | — | — | tự kiểm 3 cổng | merged vào main |
| 1 | T1 — tách live test bằng `tags` | test/t1-tag-live (HEAD `d931e68` *ô nhiễm*) | chặn trong phạm vi = đúng 2 file T1 | ngoài phạm vi → ghi sổ | ĐẠT | kỹ thuật xong; **chưa merge** (cây bị session ngoài ghi đè) |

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
