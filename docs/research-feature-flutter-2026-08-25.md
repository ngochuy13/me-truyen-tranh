# Nghiên cứu — Tính năng mới cho app Mê Truyện Tranh (Flutter)

> Phạm vi: nhánh `main`, code `lib/` (37 file `.dart`, ~5.1k dòng). Chỉ đọc + viết doc, **không sửa code**.
> Ngày: 2026-08-25. Trạng thái: kết luận dựa trên **đọc code thật** (không tin bảng README/sổ cũ).

---

## 1. Hiện trạng — app đã có gì (verify code thật)

> Mỗi mục dẫn file `.dart` thật. Sổ `TONG-HOP-flutter.md` có một số chỗ sai (ghi "Đóng gói vỏ") — đã tự đọc để chốt.

### 1.1 Shell nhiều tab
`lib/main.dart` — 8 tab (dòng 99–141): **Tải truyện · Mới cập nhật · Đọc online · Thư viện · Đóng gói · Ảnh trùng · Plugin · Cài đặt**. Wide dùng `NavigationRail`, narrow dùng `IndexedStack`.

### 1.2 Các màn — chạy thật hay vỏ?

| Màn | Trạng thái | Bằng chứng |
|-----|-----------|-----------|
| **Home** (Mới cập nhật) | ✅ thật | `home_page.dart` — grid/list, lọc nguồn/sort/status/lang, search, infinite scroll. Fetch theo backend hiện tại (1 nguồn). |
| **Catalog** (Đọc online) | ✅ thật | `catalog_page.dart` + `offline_catalog.dart` — nạp `assets/data/manga_full_list.json` (~4.100 truyện), duyệt/tìm **offline**. |
| **Detail** | ✅ thật | `detail_page.dart` — bìa, stats, description, chapter list lazy, tải chương/tất cả, đọc từ đầu. |
| **Reader** | ✅ thật | `reader_page.dart` — PageView, phóng to, chuyển chương, **ưu tiên ảnh offline**, ghi tiến độ. |
| **Library** (Thư viện) | ✅ thật | `library_page.dart` — follow + **Tiếp tục đọc** (từ `history_store`). |
| **Downloads** (Tải truyện) | ✅ thật | `downloads_page.dart` — queue + progress + đọc offline + xoá. |
| **Package** (Đóng gói) | ✅ thật | `package_page.dart:47-53` — **xuất CBZ thật** (`archive` + `ZipEncoder`). **Sổ TONG-HOP ghi "vỏ" là SAI.** |
| **Duplicates** (Ảnh trùng) | ⚠️ **tên sai thực chất** | `duplicates_page.dart:17-18` chỉ **so tiêu đề chuẩn hoá**, không so ảnh hash (Electron quét hash ảnh). Chỉ hiện, không merge/xoá. |
| **Plugins** | ⚠️ vỏ | `plugins_page.dart` chỉ list `api.sources` = 2 nguồn có backend. Không plugin JS runtime. |
| **Settings** | ✅ thật + mỏ | `settings_page.dart` — theme, tủ truyện, dung lượng. **Không** sao lưu/xoá dữ liệu. |

### 1.3 Dịch vụ nền
- `lib/services/manga_api.dart` — facade nguồn; **`TtlCache`** detail 60s / chapters 60s / stats 120s, key theo `sourceId:id`, clear khi đổi nguồn. `lib/services/ttl_cache.dart`.
- `lib/services/source/source_catalog.dart` — **62 nguồn** đăng ký, `hasBackend: true` **chỉ 2** (`mangadex`, `truyenqq`). Đây là ràng buộc quan trọng nhất cho mọi đề xuất.
- Backend thật:
  - **MangaDex** (`lib/services/mangadex/mangadex_source.dart`, 251 dòng) — REST, có bản `vi`, stats thật.
  - **TruyenQQ** (`lib/services/truyenqq/truyenqq_source.dart`, 196 dòng) — HTML scraper; **đã có mirror list + retry cấp fetch** (dòng 36–63), referer (dòng 24).
- `lib/services/download/download_manager.dart` (307 dòng) — hàng đợi **tuần tự theo chương**, **pool 4 luồng trong chương** (D1). **Chưa huỷ, chưa retry, chưa resume.**
- Storage: `history_store.dart` (tiến độ đọc), `library_store.dart`, `persist.dart`, `offline_catalog.dart`, `theme_store.dart`.
- Widgets: `manga_card`, `manga_tile`, `manga_cover` (có `memCacheWidth` cap, có `httpHeaders`), `glass_card`, `status_views`, `load_more_footer`.
- Dependencies (`pubspec.yaml`): `http`, `cached_network_image`, `shared_preferences`, `path_provider`, `archive`, `html`. **Không** state-mgmt lib, không DB, không Firebase. `archive` chỉ zip/tar/gzip/bzip/xz/zlib — **không có PDF encoder**.

### 1.4 Điểm yếu / lỗ hổng thật phát hiện khi đọc
1. **Download không gửi Referer** — `download_manager.dart:248-254` `_downloadToFile` gọi `_client.get(url)` **không header**, trong khi reader/cover gửi Referer qua `ImageHeaders`. Hệ quả: tải ảnh **từ TruyenQQ có thể 403** vì CDN chặn hotlink. **Đây là lỗi thật, sửa là vách được điểm đang hỏng.**
2. **Không huỷ được** — `remove` (`download_manager.dart:256-267`) chỉ xoá khỏi map + disk, các worker download đang chạy vẫn tiếp tục ghi file; không dừng. Không có `cancel`.
3. **Không retry/resume** — task rơi vào `error` là hết, không tự thử lại, không ghi trạng thái từng trang (Electron có `download_db.json` getMissingPages).
4. **Đọc offline phụ thuộc mạng** — `downloads_page._open` (`downloads_page.dart:22`) gọi `widget.api.fetchChapters(...)` để lấy danh sách chương rồi mới mở reader. Nếu offline, **chương đã tải cũng không mở được**.
5. **Gần như 0 test cho vùng rủi ro** — `test/` có 6 test thật: 1 `MangaFilter`, 2 `ErrorView`, 4 `TtlCache`. **DownloadManager, HistoryStore, LibraryStore, cả 2 backend đều không có test đơn vị** (chỉ TruyenQQ có live test). Bất kỳ đề xuất chạm 3 class này đều làm tăng rủi ro và nên kèm test.
6. **`duplicates_page` đặt tên sai** — tên "Ảnh trùng" nhưng chỉ so tên chuẩn hoá, không so ảnh hash, không cho merge/xoá. Gây hiểu lầm cho người dùng.

---

## 2. Nhìn ra ngoài

So với người dùng Tachiyomi/Mihon, Kotatsu, Komga/Kavita, HakuNeko và chính app Electron (`ARCHITECTURE.md`), bản Flutter này thiếu:

| App / nguồn | Tính năng phổ biến | Bản Flutter này |
|-------------|-------------------|-----------------|
| Tachiyomi/Mihon, Kotatsu | **Theo dõi + tự quét chương mới** cho thư viện | ❌ chưa (chỉ follow + lịch sử đọc) |
| Tachiyomi/Kotatsu | Huỷ download, đánh dấu chương cũ/new | ❌ |
| HakuNeko / Komga | **Đọc file archive có sẵn** (CBZ/PDF) bên ngoài | ❌ (chỉ đọc chương đã tải của app; không mở CBZ/PDF tuỳ ý) |
| Electron gốc | Referer/UAgent theo site, download_db resume, plugin JS, PDF export, rename, quét ảnh dup hash | một phần |
| Komga/Kavita | Thống kê thư viện | ❌ |

Lưu ý: `doc nói "theo trí nhớ, chưa verify"` — tôi không verify được web (tool search lỗi trong phiên này), nên các nhận định về Tachiyomi/Kotatsu/Komga là **theo hiểu biết chung, chưa đối chiếu nguồn online**. Những gì tôi chắc chắn là từ `ARCHITECTURE.md` (spec bản Electron, có trong repo) và code hiện tại.

---

## 3. Đề xuất 8–12 tính năng (mỗi cái 6 ô)

> Ràng buộc: app **không có backend riêng**, lưu bằng `shared_preferences` + `path_provider`. Tính năng cần server → nói thẳng cần dựng BE.

### N1. Vá download: gửi Referer + User-Agent khi tải ảnh (sửa lỗi thật)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Tải về không còn "Lỗi 403" với nguồn chặn hotlink nữa. |
| App đã có phần nào | Reader/cover đã gửi header (qua `ImageHeaders`, xem `manga_cover.dart:62-66`, `reader_page.dart:192-193`). Download **chưa**: `download_manager.dart:248-254`. |
| Sẽ sửa ở đâu | `lib/services/download/download_manager.dart` — đọc `ImageHeaders.instance.referer.value` + không header khi null; thêm UA xác định. |
| Chi phí | **S** (<1 buổi) |
| Phụ thuộc | không cần package mới; `http` có sẵn |
| Rủi ro | đụng vùng **0 test** (DownloadManager). Nên thêm 1 test giả `_client` kiểm tra header. Rất thấp khác. |

### N2. Huỷ download (cancel/pause) thật sự
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Bấm nút là tải dừng, không đợi tải hết mới xoá được. |
| App đã có phần nào | `remove` chỉ xoá khỏi map+disk, worker vẫn tải (`download_manager.dart:256-267`); không có `cancel`. |
| Sẽ sửa ở đâu | `download_manager.dart` + `downloads_page.dart` — thêm cờ cancel mỗi task, worker kiểm tra trước mỗi trang; UI nút dừng/xoá. |
| Chi phí | **M** (1–2 ngày, động vào vòng đời task) |
| Phụ thuộc | không cần package |
| Rủi ro | vùng 0 test; đụng logic concurrency pool (D1). Cần test đơn vị cho cancel. |

### N3. Resume / retry download (đã tải được trang nào thì giữ)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Tải bị mất mạng giữa chừng thì bấm lại, chỉ tải phần thiếu, không chạy lại từ đầu. |
| App đã có phần nào | Không có status từng trang; file đã tồn tại thì bỏ qua (`download_manager.dart:236` `if (!await file.exists())`) — đã có một nửa. |
| Sẽ sửa ở đâu | `download_manager.dart` — lưu manifest trạng thái trang (giống `download_db.json` Electron, phần 8.6 ARCHITECTURE). |
| Chi phí | **M–L** |
| Phụ thuộc | không cần package; định dạng manifest tự thêm |
| Rủi ro | vùng 0 test; thay đổi format dữ liệu lưu → cần migration. |

### N4. Cho phép đọc offline thực sự (đừng gọi mạng khi mở chương đã tải)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Máy bay mode vẫn đọc được chương đã tải. |
| App đã có phần nào | `reader_page.dart:74-78` ưu tiên local nếu `isDownloaded`. Nhưng `downloads_page._open` (`downloads_page.dart:22`) gọi `fetchChapters` (mạng) trước. |
| Sẽ sửa ở đâu | `downloads_page.dart` — với task `done`, dùng `localPages` + metadata đã lưu thay vì gọi `fetchChapters`; bỏ dependency mạng. |
| Chi phí | **S** |
| Phụ thuộc | không cần package |
| Rủi ro | thấp; cần kiểm soát vì đụng `download_manager` (0 test). |

### N5. Theo dõi + tự quét chương mới cho thư viện (local, không cần BE)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Mở app thấy "3 truyện có chương mới" mà không cần vào từng trang. |
| App đã có phần nào | Đã có follow (`library_store.dart`) + lịch sử đọc; `MangaApi.fetchChapters` nạp chương. Chưa có cơ chế so chương cũ/new, chưa có badge. |
| Sẽ sửa ở đâu | `lib/services/` store mới (vd `updates_store.dart`) + `library_page.dart` + `detail_page.dart` (đánh dấu chương mới). Dùng `TtlCache` hiện có để không gọi mạng quá thường. |
| Chi phí | **M** (1–2 ngày) |
| Phụ thuộc | không cần package |
| Rủi ro | vùng 0 test (LibraryStore/HistoryStore không test); cần quản lý cache để không spam mạng mỗi lần mở app. |

### N6. Quét ảnh trùng thật (hash ảnh) + cho phép xoá/gộp
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Màn "Ảnh trùng" làm đúng tên: tìm truyện trùng bằng nội dung ảnh, không phải bằng tên. |
| App đã có phần nào | Hiện chỉ so tên chuẩn hoá (`duplicates_page.dart`), không hash, không merge. |
| Sẽ sửa ở đâu | `duplicates_page.dart` + util hash (băm bytes bìa/download). Trái ngược nặng với hiện trạng. |
| Chi phí | **L** (hash + so sánh + UI merge, tốn I/O) |
| Phụ thuộc | `crypto` (pub.dev) để tính hash — cần verify version/platform; chạy được mọi nền tảng (pure Dart). |
| Rủi ro | tốn I/O băm nhiều file lớn (RAM/đĩa); đụng vùng 0 test. Lợi ích thấp nếu thư viện nhỏ. |

### N7. Xuất PDF (song song CBZ đã có)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Tạo file PDF thay vì chỉ CBZ khi mang đi nơi khác / máy không mở CBZ. |
| App đã có phần nào | CBZ có (`package_page.dart:47-53`); PDF chưa, `archive` không có PDF encoder. |
| Sẽ sửa ở đâu | `package_page.dart` — thêm nút "Xuất PDF" dùng package `pdf` (dart_pdf). |
| Chi phí | **M** |
| Phụ thuộc | package **`pdf`** trên pub.dev — **tôi chưa verify online** (tool search lỗi); cần kiểm tra nó chạy iOS/Android/macOS/Windows (thường pure Dart, web có hạn chế) trước khi hứa. |
| Rủi ro | package chưa verify; render PDF tốn RAM nếu nhiều trang; đụng `package_page` (0 test). |

### N8. Đọc file CBZ/PDF/EPUB có sẵn trên máy (import thư viện ngoài)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Mở được bộ truyện bỏ sẵn trong máy (CBZ/PDF) mà không phải tải lại qua app. |
| App đã có phần nào | Không — reader chỉ đọc ảnh local của chương đã tải (`reader_page.dart:179-186`); chưa có file picker giải nén archive. |
| Sẽ sửa ở đâu | `reader_page.dart` + page/flow mới; dùng `file_picker` (chọn file) + giải nén CBZ bằng `archive` (zip đã có). |
| Chi phí | **L** (picker + archive loader + reader cho nhiều định dạng) |
| Phụ thuộc | `file_picker` (pub.dev) — cần verify nền tảng (web/macOS sandbox là điểm nghẽn native); `archive` đã có. PDF/EPUB cần thêm package riêng. |
| Rủi ro | native picker theo nền tảng (macOS sandbox, web) — dễ vấp; đụng reader (0 test). Chi phí cao. |

### N9. Đọc webtoon strip (cuộn liên tục) thay vì chỉ từng trang
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Đọc truyện dọc (webtoon) mượt, không phải lật từng trang. |
| App đã có phần nào | Reader chỉ PageView ngang (`reader_page.dart`), không cuộn dọc liên tục. |
| Sẽ sửa ở đâu | `reader_page.dart` — thêm mode cuộn dọc (`CustomScrollView`), giữ ghi tiến độ. |
| Chi phí | **M** |
| Phụ thuộc | không cần package |
| Rủi ro | đụng reader (0 test); thay đổi luồng ghi tiến độ. Giá trị phụ thuộc nguồn có ảnh dọc hay không. |

### N10. Đổi tên hàng loạt (rename bulk) — port từ Electron
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Sửa tên/number nhiều chương cùng lúc, không sửa tay từng cái. |
| App đã có phần nào | Không có ở Flutter; Electron có `manga:rename*` (`ARCHITECTURE.md:136`). |
| Sẽ sửa ở đây | `lib/services/download/` (đổi tên manifest + thư mục) + màn mới. |
| Chi phí | **M–L** |
| Phụ thuộc | không cần package thuần; nhưng đụng persistent key (id) — rủi ro tham chiếu. |
| Rủi ro | thay đổi dữ liệu download manifest (0 test); ít người dùng đổi tên hàng loạt. Ưu tiên thấp. |

### N11. Sao lưu / khôi phục thư viện + lịch sử (không đồng bộ đám mây)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Không mất tủ truyện + tiến độ đọc khi đổi máy / cài lại app. |
| App đã có phần nào | Dữ liệu nằm trong file JSON `persist.dart`; chưa có export/import. |
| Sẽ sửa ở đây | `settings_page.dart` + `persist.dart` — xuất file JSON (library + history + theme), import lại. |
| Chi phí | **S–M** |
| Phụ thuộc | không cần package (đọc/ghi file thủ công); có thể dùng `share_plus` để gửi file (cần verify nền tảng). |
| Rủi ro | thấp; đụng `persist`/`library_store`/`history_store` (0 test). File nhỏ nên an toàn. |

### N12. Tìm kiếm gộp nhiều nguồn (chỉ khi có >2 backend)
| Ô | Nội dung |
|---|----------|
| Người đọc được gì | Gõ tên một lần, thấy kết quả từ nhiều nguồn cùng lúc. |
| App đã có phần nào | Search đơn nguồn qua `MangaApi.searchManga` (`home_page.dart:83`); chỉ 2 backend thật. |
| Sẽ sửa ở đây | `lib/services/manga_api.dart` — thêm `searchAll` chạy song song các backend `hasBackend`. |
| Chi phí | **M** (khi đã có >2 backend) |
| Phụ thuộc | cần backend thật trước; hiện chỉ 2 nguồn nên lợi ích nhỏ. `Future.wait` có sẵn. |
| Rủi ro | vùng 0 test của backend; lợi ích không đáng nếu chi còn 2 nguồn. **Khuyến nghị hoãn.** |

---

## 4. Xếp hạng — Giá trị / Chi phí

Sắp theo điểm `giá trị ÷ chi phí` (cao → thấp):

| # | Tính năng | Chi phí | Giá trị | Ghi chú |
|---|-----------|---------|---------|---------|
| 1 | **N1** Vá Referer download | S | 🔥 Rất cao | **Sửa lỗi thật**; TruyenQQ có thể đang 403 khi tải. |
| 2 | **N4** Đọc offline không gọi mạng | S | 🔥 Cao | Máy bay vẫn đọc được chương tải; `done` phải local-only. |
| 3 | **N5** Theo dõi + quét chương mới | M | 🔥 Cao | Điểm quen nhất của Tachiyomi; không cần BE. |
| 4 | **N2** Huỷ download | M | 🟡 TB | UX rõ ràng; đụng concurrency pool. |
| 5 | **N3** Resume/retry | M–L | 🟡 TB | Giá trị cao nhưng động format lưu trữ. |
| 6 | **N11** Sao lưu/khôi phục | S–M | 🟡 TB | Rẻ, an toàn, hữu ích ngay. |
| 7 | **N7** Xuất PDF | M | 🟡 TB | Bổ sung cho CBZ đã có; cần verify package. |
| 8 | **N9** Webtoon strip | M | 🟡 TB | Phụ thuộc nguồn có ảnh dọc. |
| 9 | **N6** Quét ảnh trùng hash | L | ⚪ Thấp | Tốn I/O, thư viện nhỏ lợi ích ít; tên hiện tại đã gây hiểu lầm → chỉnh tên rẻ hơn. |
| 10 | **N8** Đọc CBZ/PDF ngoài | L | 🟡 TB | Chi phí cao, native picker khó; trì hoãn. |
| 11 | **N10** Đổi tên hàng loạt | M–L | ⚪ Thấp | Động dữ liệu download; ít người dùng. |
| 12 | **N12** Search gộp nguồn | M | ⚪ Thấp | Chỉ 2 backend → chưa đáng. Hoãn. |

---

## 5. Top 3 + spike

### 🥇 N1 — Vá Referer khi tải ảnh (sửa lỗi, rẻ nhất)
**Spike (<1 buổi):** thêm header vào `_downloadToFile` rồi tải thử 1 chương TruyenQQ. Tín hiệu **thất bại = vẫn 403** dù đã gửi Referer + UA đúng → khi đó vấn đề là CDN cần thứ khác (cookie/token), chuyển sang đánh giá N3.

### 🥈 N4 — Đọc offline không gọi mạng khi mở chương đã tải
**Spike (<1 buổi):** với task `done`, gọi `localPages` + metadata thay vì `fetchChapters`, tắt wifi mở thử. Tín hiệu **thất bại = reader vẫn đòi `chapters` list** để render (cần refactor nhẹ ReaderPage nhận dữ liệu local) → nếu quá động, hạ xuống.

### 🥉 N5 — Theo dõi + quét chương mới
**Spike (<1 buổi):** dựng store đếm chương mới bằng `fetchChapters` + so `chapter.id` với lần đọc gần nhất, hiện badge ở Thư viện. Tín hiệu **thất bại = gọi mạng cho từng truyện tốn quá nhiều thời gian/RAM** (thư viện lớn) mà không cache được → cắt phạm vi hoặc hoãn.

---

## 6. Câu trả lời cuối

**Nên làm trước: vá điểm đang hỏng — cụ thể là (N1) gửi Referer/UA khi tải ảnh, vì nó là lỗi thật khiến download TruyenQQ đang 403 trong khi màn hiển thị thì OK, chi phí S mà chạm đúng vùng người dùng đau nhất (tải về không chạy).**

**Vì sao: theo đúng trọng tâm, "vá chỗ hỏng" (tải xuống chưa gửi Referer, chưa huỷ/retry, 0 test) rẻ và an toàn hơn hẳn port nguồn (60/62 đang placeholder — phải dựng từng scraper, chi phí L) và hơn thêm tính năng mới (đắt, đụng vùng 0 test).**

**Nên bỏ: N12 (tìm kiếm gộp nhiều nguồn) — dù nghe hay, nhưng có 2 backend thật nên nó vô nghĩa cho tới khi port thêm nguồn; và N6 (quét ảnh trùng theo hash) — chi phí L, lợi ích thấp với thư viện nhỏ, chỉ cần đổi tên màn cho đúng thực chất là đủ.**
