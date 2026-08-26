# GOAL 2 — 10 nguồn truyện mới vào app (mở 2026-08-25)

> Goal song song với goal tối ưu code. Nhịp: **chia tick theo engine** (chốt với chủ repo).
> Chính sách probe: **cho phép probe read-only** (curl GET) để lấy DOM thật — selector phải có
> bằng chứng, cấm bịa. Ghi bằng chứng vào sổ như `research-loop-nguon-2026-08-24.md` đã làm.

## Bằng chứng nền (điều phối tự probe 2026-08-25)

- Quét **61 host** trong `source_catalog.dart`: **41 sống (HTTP 200)**, 20 chết/chặn
  (`cuutruyen`, `truyendex`, `webtoons`, `mangak`, `truyenvn`, `bluelake`… = 000; `comix`/`otakusic`/`mangafire`/`batcave`/`kingofshojo` = 403).
- **Mỏ vàng:** commit `a84aaf8` (bản Electron cũ) chứa **73 file scraper đã chạy thật** ở
  `electron/lib/services/*Service.js`. Đây là **spec đã kiểm chứng để port**, không phải đoán.
- Vân tay engine trên HTML thật:
  - `manhwatv`, `foxtruyen` = **clone engine TruyenQQ** (`list_grid`/`book_avatar`/`book_name`).
  - `nettruyenar` = **engine NetTruyen kinh điển** (`item` + `chapter clearfix` + `image-thumb`).
  - `otruyen` → **API JSON công khai thật**: `https://otruyenapi.com/v1/api/home` trả 200,
    `data.items[]` có `slug`/`name`/`thumb_url`/`chaptersLatest[].chapter_api_data`,
    CDN ảnh `data.APP_DOMAIN_CDN_IMAGE = https://img.otruyenapi.com`.

## 10 nguồn đã chốt

| # | id (giữ nguyên, không đổi) | Engine / kiểu | Bằng chứng sống | Legacy service |
|---|---------------------------|---------------|-----------------|----------------|
| 1 | `otruyen` | **API JSON** ⭐ | `otruyenapi.com/v1/api/home` 200, 19KB | `oTruyenService.js` (api=10) |
| 2 | `nettruyenar` | NetTruyen HTML | 200, 247KB | `netTruyenArService.js` 619 dòng |
| 3 | `nettruyengg` | NetTruyen HTML | 200, 42KB | `netTruyenGgService.js` 202 dòng |
| 4 | `toptruyentranh` | HTML riêng | 200, 103KB | `topTruyenTranhService.js` 145 dòng |
| 5 | `foxtruyen` | **clone TruyenQQ** | 200, 126KB | `foxTruyenService.js` 354 dòng |
| 6 | `truyengihot` | API-ish | 200, 177KB | `truyenGiHotService.js` (api=10) |
| 7 | `vnnextstory` | API-ish | 200, 304KB | `vnnextStoryService.js` (api=8) |
| 8 | `suicaodex` | API client | 200, 134KB | `suicaodexService.js` + apiClient |
| 9 | `yurineko` | API-ish | 200, 224KB | `yurinekoService.js` (api=9) |
| 10 | `hangtruyen` | HTML gọn | 200, 476KB | `hangTruyenService.js` 89 dòng |

**Loại có lý do (cờ đăng nhập/VIP trong service cũ):** `manhwatv`(login=14 — "site yêu cầu đăng nhập
để đọc chapter"), `comicvn`(21), `vietmessenger`(20), `goctruyentranh`(13), `luottruyen`(12),
`cmangax`(login=5,vip=3), `nettruyenviet`(4 — trang chủ là landing marketing, không phải listing),
`truyenqqvn`(3). Không phá tường trả phí/đăng nhập.

## Chia tick theo engine

| Tick | Hạng mục | Phủ nguồn |
|------|----------|-----------|
| **N0** | **Tiền đề:** T1 tách live test (`@Tags(['live'])` + `dart_test.yaml`) | 0 — nhưng bắt buộc: thêm 10 nguồn mạng mà không tách tag thì suite mặc định thành bãi mìn |
| **N1** | Hạ tầng đăng ký đa-backend (bỏ hardcode `{mangadex, truyenqq}` trong `MangaApi`) + nguồn `otruyen` (API) | 1 |
| **N2** | Engine NetTruyen (config-driven theo domain) | 3 (`nettruyenar`, `nettruyengg`, `toptruyentranh`) |
| **N3** | Engine TruyenQQ tham số hoá selector | 1 (`foxtruyen`) + giữ `truyenqq` |
| **N4** | Nhóm API (`truyengihot`, `vnnextstory`, `suicaodex`, `yurineko`) | 4 |
| **N5** | `hangtruyen` + dọn catalog `hasBackend` + đánh dấu nguồn chết | 1 |

## Ràng buộc thi công
- **KHÔNG đổi `id` nguồn** trong `source_catalog.dart` — người dùng lưu lựa chọn theo id.
- Mỗi nguồn mới: 1 test **offline** (MockClient, HTML/JSON mẫu cắt từ probe thật) + 1 test `@Tags(['live'])`.
- Không thêm dependency mới (`http` + `html` đã đủ; JSON dùng `dart:convert`).
- Nguồn nào probe ra tường đăng nhập/VIP → **loại, ghi sổ**, không lách.

---

## Kết quả xác minh trọn chuỗi (đến tận tải được ảnh trang thật)

> Tiêu chí ĐẠT: listing → slug thật → chi tiết → chương thật → **tải được URL ảnh trang thật**
> (`http_code` 2xx + `content_type: image/*`). Không tải nổi ảnh trang = LOẠI, dù HTML còn sống.

### Nhóm 2 — HTML (đã xong)

| Nguồn | Verdict | Bằng chứng ảnh trang | Ghi chú port |
|-------|---------|----------------------|--------------|
| `foxtruyen` | ✅ **DÙNG ĐƯỢC** | `i46.hinhgg.com/54494/1/0.jpg` → **200 image/jpeg 389580** | **Referer BẮT BUỘC** (thiếu → 403 text/html). UA không quan trọng. Listing `/truyen-moi-cap-nhat`, trang n → `/trang-{n}.html`, 42 item/trang. Chương `ul.fx-chap-list li a.fx-chap-item__name`, mới-trước. Ảnh `div.content_detail.content_detail_manga img.lazy` (HTML dùng **nháy đơn** ở `src`). POST search cần token từ `input#csrf-token`. |
| `vivicomic` | ✅ **DÙNG ĐƯỢC** | `cdn.vivicomic.com/img2/{slug}/1.2/page_0.jpg` → **200 image/jpeg 670812** | **Không cần Referer** — dễ port nhất. Listing `/danh-sach-truyen?page={n}`, item `div.comic-card`. Bẫy: href chương **không** nằm dưới `/truyen-tranh/` mà là `/{slug}-chap-{n}`; id chương **có thập phân** (`chap-1.2`) → phải giữ String. Ảnh `div.reader-content img.reader-img`. |
| `sakamotodays` | ✅ dùng được (hạn chế) | `.../word-image-515-1.jpeg` → **200 image/jpeg 381218** | Site **1 truyện duy nhất**, KHÔNG có listing. Ảnh lấy `data-src` (WP lazy, `src` là base64 SVG). Tên file WP không suy ra được theo index → **phải parse HTML, cấm đoán URL**. Để cuối. |
| `hangtruyen` | ❌ **LOẠI** | CDN `prvhtr.mgbucket.xyz` → **NXDOMAIN** | Chết ở đúng khâu quan trọng nhất. Xác nhận qua `dig` hệ thống + `@8.8.8.8` + `@1.1.1.1` + DoH Cloudflare/Google: cả apex `mgbucket.xyz` cũng NXDOMAIN (hết hạn/xoá, không phải chặn cục bộ). Kiểm chéo 3 truyện đều trỏ đúng host chết đó. Ảnh **bìa** trên domain chính vẫn sống → chỉ ảnh nội dung chết. |

### ⚠️ Spec Electron KHÔNG được port mù — đã bắt được sai lệch thật
- `viviComicService.js`: `.comic-info h1` và `.comic-description, .summary` là **sai/chết**.
  Thực tế `h1.comic-title`, và trang **không có mô tả** (khối Description rỗng trên cả 2 truyện probe).
- `sakamotodaysService.js`: fallback `$('img')` toàn trang — nguy hiểm, sẽ hốt cả logo. Bỏ hẳn fallback.
- `hangTruyenService.js`: selector đúng hết nhưng vô dụng vì CDN chết.
- `foxTruyenService.js`: khớp 100% thực tế, nhưng **spec không ghi** chuyện ảnh 403 khi thiếu Referer.

### Đã LOẠI vì CDN chết (không phải HTML chết)
- `otruyen` — API `otruyenapi.com` 200 OK, bìa OK, nhưng `chapter_api_data` → `sv1.otruyencdn.com`
  http=000, TLS treo (3 IP + port 80). Duyệt được, **đọc không được**.
- `hangtruyen` — như bảng trên.

### Nhóm 1 — engine NetTruyen (đã xong)

| Nguồn | Verdict | Bằng chứng ảnh trang | Ghi chú port |
|-------|---------|----------------------|--------------|
| `nettruyengg` | ✅ **DÙNG ĐƯỢC** (code trước) | `image4.kcgsbok.com/nettruyen/bach-luyen-thanh-than/1295/0.jpg` → **200 image/jpeg 253494** (JPEG 800x2121) | ⚠️ listPath là **`/trang-chu`**, KHÔNG phải `/` (root đã thành landing SEO + farm link cá cược, 0 link truyện). API chương `/Comic/Services/ComicService.asmx/ChapterList?slug={slug}` — **chỉ cần slug**, không cần comicId/Referer. URL chương dựng từ `chuong-{chapter_num}`, **đừng dùng `chapter_slug`** (API trả không nhất quán `chapter-1295` vs `chuong-1`). |
| `nettruyenar` | ✅ **DÙNG ĐƯỢC** | `cdn4.cloud-zzz.com/nettruyen/bach-luyen-thanh-than/1295/0.jpg` → **200 image/jpeg 253494** | Markup **giống hệt** GG → tái dùng ~90% qua `NetTruyenBaseSource` chung. Khác: detailPath có hậu tố `-{comicId}`; API chương **bắt buộc `comicId`** (thiếu → 302, không phải JSON) — rút từ `gOpts.comicId` trong HTML. |
| `toptruyentranh` | ❌ **LOẠI** | **không có URL ảnh nào để tải** | Mọi trang chương render lỗi server-side `"Có lỗi xảy ra vui lòng tải lại trang!"`, 0 thẻ `img`. Thử 5 trang chương ở 4 truyện khác nhau, thêm cookie jar + full browser headers → vẫn 0 ảnh. Không SPA/AJAX (script duy nhất là `lozad()`). Nguyên nhân gốc: backend proxy từ **`sv1.otruyencdn.com` — đúng CDN đã giết `otruyen`**. |

### 🚨 Spec Electron sai ÂM THẦM — bẫy nguy hiểm nhất tìm được
`parseChapterImagesFromHtmlNetTruyenStyle` ưu tiên `div.page-chapter img` — selector này
**không còn tồn tại** (0 match trên HTML hiện tại). Nó rơi xuống fallback JSON-LD `"image":[...]`
vốn chỉ chứa **3 URL** → **tải được 3/19 trang mà KHÔNG báo lỗi**. Toàn bộ danh sách fallback DOM
(`#chapter-content`, `.reading-content`, `.chapter-content`, `#content`, `.vung_doc`, `article`) cũng không match.
**Bản Dart bắt buộc dùng `.reading-detail.box_doc img.lozad[data-src]`** (`data-sv1`/`data-sv2` là CDN dự phòng).

### Luật chống hotlink — phải mang sang Dart
- `nettruyenar`: ảnh **403** nếu thiếu Referer; Referer phải **đúng origin** —
  `google.com` → 403, và **`nettruyen.gg` → 403** (chéo nguồn cũng bị chặn).
  **UA cũng bị lọc**: `User-Agent: Java/1.8` → 403. Phải dùng UA Chrome desktop.
- `nettruyengg`: ảnh 403 nếu thiếu Referer; HTML + API thì không cần.
- `foxtruyen`: ảnh 403 nếu thiếu Referer.
- `vivicomic`, `sakamotodays`: không cần Referer.
⇒ `ImageHeaders`/`downloadImageHeaders()` phải set Referer **theo từng nguồn**, không dùng chung một giá trị.

### Phát hiện hệ thống: một CDN chết kéo theo nhiều nguồn
`sv1.otruyencdn.com` (DNS OK → `vip1.fffcdn.com`, nhưng TLS/kết nối = 000) làm chết **cả `otruyen` lẫn
`toptruyentranh`**. Khi kiểm nguồn dự bị, **probe CDN trước** — rẻ hơn nhiều so với dò selector rồi mới phát hiện chết.

### Nhóm 3 — API/JSON (đã xong)

| Nguồn | Verdict | Bằng chứng ảnh trang | Ghi chú port |
|-------|---------|----------------------|--------------|
| `suicaodex` | ✅ **DÙNG ĐƯỢC** (code trước tiên) | `i.suicaodex.com/data/amejc1zkg9/1-2fbe...webp` → **200 image/webp 189454** | API sạch nhất, **không cần header nào**. base `https://wd.suicaodex.com`; list `/manga?limit=20&page=N`; search param thật là **`title`**; chương `/manga/{id}/chapters?tlang=vi&order=desc`; ảnh `/chapter/{id}` → **URL = `{node}/data/{chapter.id}/{page.name}`**, prefix CDN lấy từ chính field `node` — **không hardcode**. |
| `yurineko` | ✅ **DÙNG ĐƯỢC** (khó) | sau giải mã: `52494646...57454250` = **RIFF/WEBP VP8 1000x2874** | ⚠️ **Ảnh mã hoá XOR.** Quy trình: scrape HTML trang chương → regex `imgKey` (32 hex) từ RSC payload → regex mảng `images` (chọn mảng có `[0].url` bắt đầu `/api/img`) → tải kèm header **`X-Ik: {imgKey}`** (thiếu → **403**) → **XOR `out[i] = raw[i] ^ key[i%16]`**. API list/detail tốt hơn spec cũ (`/api/v1/mangas?page=N`, chú ý số nhiều). `thumbnailUrl` **lẫn 2 dạng** tuyệt đối/tương đối, phải xử cả hai. |
| `truyengihot` | ❌ **LOẠI** | — | Chỉ là **frontend wrapper của OTruyen**. Không có API riêng (`/api/chapters`, `/proxy-image`, `/api/proxy` đều 404 SPA-fallback). Ảnh render client-side từ CDN chết. |
| `vnnextstory` | ❌ **LOẠI** | proxy trả **302 → placeholder** | Nguồn duy nhất có API chương riêng (`/api/chapters/{otruyenChapterId}` → 200, `images[]` đầy đủ) nhưng mọi URL đều trỏ `sv1.otruyencdn.com`. Proxy ảnh của chính họ cũng lấy không nổi ⇒ xác nhận độc lập rằng origin chết. |
| `otruyen` | ❌ **LOẠI** (xác nhận) | edge trả **502 "Failed to read origin site"** | **Chẩn đoán ban đầu của điều phối SAI**: không phải TLS treo. TLSv1.3 bắt tay **thành công**, cert Let's Encrypt hợp lệ, ALPN h2, `verify ok`. Đường `/v1/api/chapter/*` server im lặng (000); đường `/uploads/*` edge trả **502**. **Không phải chặn theo IP** — edge fffcdn sống và tự khai origin chết; server vnnext-story (IP khác hẳn) cũng fail. Sampling **5 truyện đủ mọi mốc thời gian → 0/5** tải được. Không có mirror: `sv1/sv2/sv3/cdn/img.otruyencdn.com` + apex đều không có bản ghi A. |

### 🚩 Một CDN chết kéo sập BỐN nguồn
`sv1.otruyencdn.com` (origin chết, edge 502) làm chết `otruyen`, `toptruyentranh`, `truyengihot`, `vnnextstory`.
Thêm dấu hiệu backend OTruyen **đã chết từ ~tháng 6/2026**: truyện "mới nhất" có `updatedAt=2026-06-11`,
đứng yên ~2.5 tháng tính tới 2026-08-25. Không phải sự cố tạm thời.
⇒ **Bài học vận hành: probe CDN ảnh TRƯỚC, selector sau.** Rẻ hơn nhiều.

### `suicaodex` có trùng nguồn `mangadex` sẵn có không? → KHÔNG
Không phải mirror. ID riêng 10 ký tự (không phải UUID MangaDex). Phần mềm kiểu WeebDex **tương thích
schema** MangaDex, metadata import từ MangaDex nhưng **chương là upload riêng của cộng đồng VN**.
Quy mô: suicaodex **1006** truyện vs MangaDex **6569** truyện có bản vi; Hinamatsuri: **31** chương vi vs **108**.
⇒ Giá trị gia tăng là **bản dịch riêng**, không phải độ phủ.

---

## TỔNG KẾT XÁC MINH — 7 đạt / 5 loại

✅ **Dùng được (7):** `nettruyengg`, `nettruyenar`, `foxtruyen`, `vivicomic`, `suicaodex`, `yurineko`, `sakamotodays`(1 truyện)
❌ **Loại (5):** `otruyen`, `toptruyentranh`, `truyengihot`, `vnnextstory` (chung CDN chết) · `hangtruyen` (NXDOMAIN)

**Còn thiếu 3 nguồn** để đủ 10 → mở vòng probe dự bị từ 41 site sống, ưu tiên CDN-first.

## Vòng DỰ BỊ — nhóm quốc tế (đã xong): 4 đạt

| Nguồn | Verdict | Bằng chứng ảnh trang | Ngôn ngữ | Ghi chú port |
|-------|---------|----------------------|----------|--------------|
| `comick` | ✅ (mạnh nhất) | `cdn1.comicknew.pictures/00-solo-leveling/2_148.0/vi/caee121c/0.webp` → **200 image/webp 67304** (WebP VP8 720x1834) | 🇻🇳 **CÓ tiếng Việt thật** | Bắt buộc `Referer: https://comick.live/` (thiếu → 403 Cloudflare). ⚠️ **Rate-limit thật**: ảnh thứ 2 đã dính `429 too_many_requests`, phải chờ ~75s → **cần throttle ở tầng downloader**. Chương: `/api/comics/{slug}/chapter-list?lang=vi&page=N`. Ảnh: `<script id="sv-data">` → `chapter.images[]`. ⚠️ **Search bị Cloudflare chặn** (`/api/search`, `/search` đều 403) ⇒ chưa có đường discovery. |
| `mangapill` | ✅ (rẻ nhất) | `cdn.readdetectiveconan.com/file/mangap/1/10001000/1.jpg` → **200 image/jpeg 164210** | EN | Bắt buộc `Referer: https://mangapill.com/`. Không rate-limit. HTML tĩnh, dễ parse nhất. ⚠️ Bẫy: `/mangas?page=N` → 404; `/chapters?page=N` trả 200 nhưng **không phân trang thật**. Chỉ `/search?q=&type=manga&page=N` mới phân trang. **Spec cũ đúng 100%.** |
| `baozimh` | ✅ | `s1.bzcdn.net/scomic/19tian-oldxian/0/0-frjc/1.jpg` → **200 image/jpeg 170431** | CN phồn thể | **Không cần Referer.** Có JSON API list `/api/bzmhq/amp_comic_list?...&page=N&limit=36`. ⚠️ URL chương là `/user/page_direct?...` → **302** sang `twmanga.com`, phải follow redirect. Search phải **url-encode** (chữ Hán thô → 400). |
| `rawkuma` | ✅ | `kuma.kyut.dev/wp-content/scr/b/begin-raw/43/1.jpg` → **200 image/jpeg 338213** | RAW 🇯🇵 | **Không cần Referer**, CDN nhanh nhất. ⚠️ Bẫy phân trang: `?page=N` và `?title=` bị **bỏ qua hoàn toàn** (md5 trang giống hệt nhau) — chỉ `/manga/page/N/` mới thật. Search dùng `wp-json/wp/v2/search`. **Spec cũ lạc hậu 3 chỗ** (chapter list đã render sẵn HTML không cần AJAX; CDN thật là `kuma.kyut.dev`; thiếu format URL chương). |

**Chưa probe:** `xbato` (`xbato.co.uk` chỉ là landing marketing, site thật có thể ở `/home`), `manhuagui`. Dừng vì đã đủ.

### Ràng buộc kỹ thuật mới phát sinh cho tầng tải ảnh
- Referer **theo từng nguồn**: `comick`, `mangapill`, `nettruyenar`, `nettruyengg`, `foxtruyen` **bắt buộc**;
  `rawkuma`, `baozimh`, `vivicomic`, `sakamotodays`, `suicaodex` **không cần**.
- `comick` cần **throttle/backoff 429** — `DownloadManager` hiện chạy pool 4 trang song song,
  áp thẳng vào comick sẽ dính rate-limit. TODO(BE) cho tick tải xuống.
- `yurineko` cần header `X-Ik` + **giải mã XOR** sau khi tải.
⇒ `ImageHeaders` một-giá-trị-toàn-cục hiện tại **không đủ**; phải theo nguồn.

## Vòng DỰ BỊ — nhóm VN (đã xong): 3 chốt + 1 dự bị + 1 loại

| Nguồn | Verdict | Bằng chứng ảnh trang | Ghi chú port |
|-------|---------|----------------------|--------------|
| `mangaball` | ✅ ⭐ **dữ liệu tốt nhất** | `bulbasaur.poke-black-and-white.net/storage/.../001.jpg` → **200 image/jpeg 188522** | **Không cần Referer.** **91.481 truyện**, phân trang chuẩn (`last_page: 7624`). Spec cũ **lạc hậu** (dùng Electron BrowserWindow render JS — không cần nữa). HTML tĩnh **rỗng hoàn toàn** ⇒ bắt buộc đi API: bootstrap `GET /` lấy cookie + `meta[name=csrf-token]` → `POST /api/v1/title/search/` (`search_type=getRecentlyUpdatedChapter&page=N`) → `POST /api/v1/chapter/chapter-listing-by-title-id/` → `GET /chapter-detail/{translationId}/` đọc biến `chapterImages`. **Phải lọc `language=='vi'`.** Thiếu CSRF → 403. |
| `truyenqqvn` | ✅ **rẻ nhất** | `s53.cc3t.net/chapters/b18332/chapter-33/bac-thay-ung-khau-0.jpg` → **200 image/jpeg 734526** | ⚠️ **KHÔNG tái dùng được `mirrors` của `TruyenQQBackend`** — engine **khác hẳn** (URL `/{slug}` + `/{slug}/chapter-{N}`, CDN `cc3t.net`, selector khác toàn bộ). Phải viết source riêng. Referer bắt buộc. Ảnh đọc `data-src` (`src` là placeholder). ⚠️ Trang chủ **không phân trang** (cứng 20 truyện; `?page=2` trả trùng 100%) — duyệt sâu phải qua `/the-loai/{genre}?page=N`; `/truyen-moi-cap-nhat` và `/search?q=` đều **500**. |
| `toptruyenzone2` | ✅ | `s12.anhvip.xyz/image_comics/18649/3583953/img_001_*.webp?data=vipx` → **200 image/webp 353122** | Xác nhận `research-loop-nguon-2026-08-24.md` **vẫn đúng**: CDN `sNN.anhvip.xyz` bắt buộc Referer. Chương lấy id từ `data-id`, số từ `data-chapter`. ⚠️ **Spam link còn nguyên**: `li.row[style="display:none"]` chứa `a.chapter` trỏ manga khác → **phải lọc theo slug gốc**. URL ảnh protocol-relative `//sNN...` → phải prefix `https:`. |
| `chapvn` | ⚠️ dự bị (yếu) | `cdn.onepiecechapters.com/.../op_1191_loki001.png` → 200 image/png 1213783 | Chỉ **hotlink** sang host bên thứ ba, mỗi thread một nơi — thread Shokugeki 2018 → **404**. Chỉ 7 forum truyện. Mô hình XenForo forum=truyện/thread=chương không map sạch. Site chạy **http://**. |
| `moetruyen` | ❌ **LOẠI** | **0 ảnh trang trong HTML** | Ảnh mã hoá **IMGX (AES-256-GCM/HKDF)**; trang chỉ có placeholder `data-imgx-page-index`. Endpoint cấp key `POST .../page-access` → **403** khi thiếu JS proof. Port cần dựng lại SHA-256 reader-proof + unwrap key + Fisher-Yates seeded + AES-GCM với AAD ghép chuỗi ⇒ quá đắt và **vỡ ngay khi site đổi proof**. |

**Chưa probe:** `mangavn` (forumotion — nhiều khả năng cùng bệnh hotlink chết như `chapvn`), `xbato`, `manhuagui`.

---

# ✅ CHỐT DANH SÁCH 10 NGUỒN (14 đạt → chọn 10, ưu tiên tiếng Việt)

| # | id | Kiểu | Referer? | Độ khó | Vì sao chọn |
|---|----|------|----------|--------|-------------|
| 1 | `mangaball` | JSON API (cookie+CSRF) | không | M | **91.481 truyện**, phân trang chuẩn, JSON sạch, không lệ thuộc selector dễ vỡ |
| 2 | `nettruyengg` | HTML NetTruyen | **có** | S | API chương chỉ cần slug |
| 3 | `nettruyenar` | HTML NetTruyen | **có** | S | dùng chung `NetTruyenBase` với #2 (~90%) |
| 4 | `truyenqqvn` | HTML | **có** | S | rẻ nhất, HTML tĩnh thuần |
| 5 | `toptruyenzone2` | HTML | **có** | S | HTML tĩnh, đã có sổ theo dõi domain |
| 6 | `vivicomic` | HTML | không | S | không cần header nào |
| 7 | `foxtruyen` | HTML (họ TruyenQQ) | **có** | S | selector `fx-*` riêng |
| 8 | `suicaodex` | JSON API | không | S | API sạch nhất, bản dịch riêng cộng đồng VN |
| 9 | `comick` | JSON API | **có** | M | có bản dịch VN + 18 ngôn ngữ. ⚠️ throttle 429, search bị CF chặn |
| 10 | `yurineko` | JSON API + XOR | không (cần `X-Ik`) | L | ảnh **mã hoá XOR**, để cuối |

**Ghế dự bị:** `mangapill`(EN) · `baozimh`(CN) · `rawkuma`(RAW JP) · `sakamotodays`(1 truyện) · `chapvn`(yếu).

## Chia tick theo engine (cập nhật)
| Tick | Hạng mục | Phủ |
|------|----------|-----|
| **N1** ✅ | Hạ tầng đăng ký đa-backend | 0 (tiền đề) |
| **N1.5** | **CHẶN:** Referer/header **theo nguồn** + cờ `requiresReferer` trong catalog | tiền đề cho 6 nguồn cần Referer |
| **N2** | `NetTruyenBase` | `nettruyengg`, `nettruyenar` |
| **N3** | HTML tĩnh đơn giản | `truyenqqvn`, `toptruyenzone2`, `vivicomic`, `foxtruyen` |
| **N4** | JSON API | `suicaodex`, `mangaball` |
| **N5** | Khó | `comick` (throttle 429), `yurineko` (XOR) |
