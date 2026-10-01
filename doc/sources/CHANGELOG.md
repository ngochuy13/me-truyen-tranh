# Sources Registry — CHANGELOG

## 2026-09-04
- Khởi tạo registry: 12 backend thật (hasBackend:true) khớp defaultBackends() — đủ ≥10, không cần tìm thêm.
- CHÚ Ý: `sakamotodays` KHÔNG có hasBackend:true dù gần vùng flagged trong catalog — cần xác minh có backend không.
- Chưa health-check từng nguồn — chờ lượt sau.

## 2026-09-04 (lượt 4)
- **yurineko**, **vivicomic** healthy (200).
- **truyenqqvn** — CẢNH BÁO: domain parking/for-sale → degraded, nghi backend chết/đổi domain. Kiểm tra in-app.
- Còn 10 nguồn tranh chưa verify.

## 2026-09-04 (lượt 4, tiếp)
- healthy (200): mangadex (api), foxtruyen, mangaball, comick, yurineko, truyenqq(truyenqqko), nettruyengg, nettruyenar, suicaodex, vivicomic → **10 healthy, đạt mục tiêu**.
- **truyenqqvn** — ĐÍNH CHÍNH: domain thật là truyenqq.com.vn (403 Cloudflare bot-check = còn sống), trước đó test nhầm domain rác. đã sửa healthy.
- **toptruyenzone2** — degraded (domain flaky: 200↔000, title lạ).

## 2026-09-04 (lượt 5)
- **toptruyenzone2** — 200 (TopTruyen) trên retry → healthy. Trước flaky tạm thời.

## 2026-09-04 (lượt 5, xác nhận)
- **sakamotodays** — xác nhận KHÔNG có `hasBackend: true` (chỉ là entry catalog, host sakamotodaystruyen.com). Không đếm vào nguồn thật — đúng theo thiết kế, không phải bug.

## 2026-09-04 (lượt 6)
- Log lại: truyenhot, metruyenchu ổn định 200. toptruyenzone2 intermittent (200↔000) — có nội dung khi 200, không dead, theo dõi.
## 2026-09-10 — health-check tuần hoàn
Kết quả: không có thay đổi. Cả 4 repo ≥10 nguồn healthy.
## 2026-09-10 (lượt lặp :07) — health-check: không có thay đổi. ≥10 healthy ở cả 4 repo; truyen-tranh đã re-check mangadex/truyenqq/comick, podcast re-check vnexpress/pinecast/vietnamnet — tất cả 200.
## 2026-09-10 (lượt lặp) — health-check xoay vòng: jikan, kitsu, mangadex, vnexpress-rss, pinecast đều 200. Không có thay đổi.
## 2026-09-11 10:17 — discover · hướng: keiyoushi src/vi + WebSearch site truyện VN
### ĐẠT
- **thegioitruyen** (thegioitruyen.vn) — WordPress engine tgt riêng, ~3900 truyện, slug sạch, đủ list+detail+search+chapter. Ảnh qua proxy tgt-comic-sync (referer cần khi implement). Kho khác hẳn NetTruyen/TruyenQQ/otruyen.
- **nhattruyen** (nhattruyen.me) — WordPress slugs riêng, đủ list+detail+search+chapter. NGHI mirror otruyen (ảnh sv1.otruyencdn.com chung pipeline) — ghi nghi vấn, chưa tự gộp.
### TRƯỢT / LOẠI
- **doctruyen3q.me** — WP blog trống (default posts). .net 400.
- **damconuong.com** — redirect spam torroclk.
- **luottruyen17.com** — mirror NetTruyen engine (trùng kho luottruyen16 có sẵn).
- **thienthaitruyen.com** — timeout, chưa verify (untested).
### Hướng lượt sau
- Verify thienthaitruyen khi network ổn; dò thêm src/vi còn lại (mimi, vinahentai nsfw bỏ, truyenvn) + kho khác loại (manhwa màu, truyện chữ ngắn). Chưa đạt TARGET=3 (mới 2).
### Health-check
- foxtruyen, nettruyenar, suicaodex — 200 (09-11). Không nguồn nào tụt.

## 2026-09-11 10:55 — discover · hướng: keiyoushi src/vi còn lại + WebSearch manhwa màu/webtoon khác kho
me-truyen-tranh catalog đã rất dày (~37 host truyện VN + 12 backend in-app). Nhắm kho khác loại (đam mỹ, manhwa màu, webtoon).

**ẨN/loại trong lượt này (4 rejected):**
- `dualeotruyen` — Dưa Leo (đam mỹ/boylove + full màu, kho khác loại thật) nhưng dualeotruyen.com nằm sau parklogic/ad-redirect (router.parklogic.com, ad-block detect, JS redirect); host live đổi tên liên tục (dualeotruyenhx.com→dualeotruyengl.com cũng timeout). Loại, pattern damconuong.
- `truyenvn` — truyenvn.net shell rỗng 114 bytes (không wp-content/link). Keiyoushi khai Madara nhưng host không phục vụ nội dung. (Catalog app đã có truyenvn.sbs.)
- `manhuarock` — manhuarock4.site là parked domain: root <title> rỗng + meta referrer parking, detail .html 404, "chapter list" trong search là SEO content-gen. Không phải kho thật.
- `dtruyenn` — TruyenChu (dtruyenn.com) chỉ là promo truyenchu.app, không có catalog đứng lập; NetTruyen-clone.

**Các nguồn "0 mới" vì rào cản nội dung từ env:** mangak.site, minotruyen, mimi, tuitruyen, truyenvn.vip — 000 from env (không phải chết, nghi geo/env block). valvrareteam/zingtruyennew đã loại lượt ngày 10. thienthaitruyen retry 3 domain đều 000 — giữ `untested`.

**Health-check đúng host code (5 nguồn in-app cũ nhất 09-04):**
- vivicomic.com 200, nettruyen.gg 200, yurinekoz.com 200, suicaodex.com 200 — healthy.
- toptruyenzone2 (`www.toptruyenzone10.com`) — 000 ×3 lượt này. Giữ nguyên (đã biết intermittent 200↔000, có nội dung khi 200, không dead — cần 3 fail cách ≥24h mới dead). Theo dõi.

**Hướng lượt sau:** catalog VN truyện tranh đã gần kín; chuyển hướng: (1) verify các host 000 bằng timeout dài/xoay geo để lọc mirror vs kho thật; (2) dò kho manhwa màu/chuyên loại qua vBook-extensions (8ternal, 123truyen, khotruyentranh) thay vì keiyoushi — có thể lộ kho khác loại chưa trong catalog.

## 2026-09-11 14:05 — discover · hướng: keiyoushi src/vi còn lại (loppytoon, meosua, truyentranhdammy) + WebSearch manhwa màu/webtoon
### ĐẠT (3/3 TARGET)
- **loppytoonn** (loppytoonn.com) — kho Trung/josei/manhwa full màu + vài truyện hình "novel", khác hẳn thể loại truyện VN app đang có. SSR đầy đủ list + detail + chapter (ảnh thật trên `sv2.loppytoonn.com`). Có API JSON tìm kiếm sạch `/api/search-story?keyword=`. Sample trang mới cập nhật không trùng slug với NetTruyen/TruyenQQ/otruyen → kho riêng.
- **truyentranhdammyy** (truyentranhdammyy.site — Meomeoteam) — kho đam mỹ/boylove/nam-gia-nữ chuyên sâu. Madara WP: detail đủ, chapter ảnh lazy `data-src` dạng `WP-manga/data/manga_<id>/...`, tìm `?s=` được. Thể loại niche app chưa cover.
- **meosua** (meosua.org — Mèo Sữa) — kho girl-love/yuri chuyên sâu. SSR `<img src>` ảnh thật trên `sv-1/uploads`, browse `/truyen-moi/` + detail + chapter đều ổn định.

### TRƯỢT / LOẠI
- **vitruyen1** (vitruyen1.com) — Next.js RSC + **paywall** (`isVip:true`, `coinPrice:500`, cần mua chap) → trượt cửa 5, không đọc được nội dung cơ bản.
- **vitruyen.com** — parked "for sale" (Spaceship). Không phải kho.
- **soaicacomic2** (soaicacomic2.top) — ảnh chương chèn qua JS (`memeImgs`) → cửa 1 (không lấy được ảnh SSR), cửa 5.
- **lanhlungteam3** (lanhlungteam3.top — Team Lạnh Lùng) — SPA, mọi link dựng bằng JS (`'+response.data[i].link+'`) → cửa 5. 
- **truyenggvn** (truyenggvn.com) — NetTruyen-clone (slug `/truyen-tranh/<slug>-<id>` + chapter `-chap-N.html`) → mirror NetTruyen family, không tính.
- **cmangax18** — thông báo **dừng hoạt động**. teletruyen — 000/intermittent. umetruyenz — nginx mặc định (không phải kho). minotruyenv5.xyz — 000. nettryuenco — 000. mangak — 000.
- **khomanhwa** — 000 từ env (chưa verify, không đếm).
### Health-check (không dài)
- loppytoonn 200 (436ms), truyentranhdammyy 200 (345ms), meosua 200 (655ms, browse/chapter SSR; `?s=` bị Cloudflare).
### Hướng lượt sau
- Các nguồn 000 lặp lại từ env (umetruyen, minotruyen, mangak, khomanhwa, nettruyenco) nghi geo/env block — dò lại bằng timeout dài/xoay geo khi mạng ổn.
- Đã hết hướng keiyoushi src/vi đáng thử cho kho khác loại (dam-my, GL đều có). Next: dò kho manhwa màu Trung/JP riêng (baozimh-style, wkcomic, bika) hoặc kho webtoon nhóm dịch tự host qua vBook-extensions.

## 2026-09-30 — discover me-truyen-tranh · hướng: lọc host thật từ keiyoushi build.gradle.kts (các kho src/vi còn lại)
Lượt này đổi cách lấy host: không đoán từ tên extension, mà đọc `build.gradle.kts` của từng extension trong `keiyoushi/extensions-source/src/vi/` → ra host THẬT, rồi probe. Vì catalog VN đã cực dày (61 host, hầu hết keiyoushi src/vi), ưu tiên các id src/vi chưa có trong catalog và không phải adult/hentai.

### ĐẠT (2 healthy, khác kho)
- **fastscan** (fastscan.org) — kho manhwa/manhua vietsub, engine WordPress riêng, không mirror NetTruyen/OTruyen. Danh-sach đủ tiêu chí (`/danh-sach/truyen-con-gai/trai/full/moi-cap-nhat/ngau-nhien`). Detail `/<slug>-<id>` (vd `/30-nam-da-troi-qua-ke-tu-phan-mo-dau-8911`), chapter `/<slug>/chuong-<n>` (vd `/moi-tuan-ta-co-mot-nghe-nghiep-moi/chuong-935`). Ảnh thật trên CDN riêng `imgvip.site`. SSR đầy đủ.
- **thohamngu** (thohamngu.xyz — Thỏ Ham Ngủ) — reader riêng, mỗi URL là 1 chương (`/ac-nu-muon-che-giau-su-giau-sang-chuong-72/`), có prev/next + theo dõi. Ảnh chap thật trên `wp-content/uploads/*.webp` (~95 ảnh/chương). Khác kho (truyện chữ + tranh). Không login.

### TRƯỢT / BLOCKED (chưa đạt TARGET=3 — dừng ở 2/3)
- **webtruyentranh.com** — home SPA (`build/assets/app-*.js`) nhưng detail `/truyen-tranh/<slug>` + chapter `/doc-truyen/<slug>/<n>` SSR; ảnh chương từ `img.otruyenapi.com` → **mirror OTruyen** (catalog đã có `otruyen`) → reject cửa 2, `mirrorOf: "otruyen"`.
- **thienthaitruyen.com** → 301 → **thienthaitruyen15.com** = "Manhwa18 | Hentai Adult" → adult/hentai, không phù hợp catalog general → reject.
- **daomeoden.net** (Đảo Mèo) — có chương thật nhưng trang chủ + truyện mới đều nhét [19+]/adult (18-ban-doi, 18-quan-tai-san...) và trộn tiểu thuyết; ảnh chapter lazy/không SSR ổn định (chỉ bắt được icon) → không đạt cửa 1 sạch, ghi `untested`.
- **truyenkira.net** (Kirakira) — SPA Vite (`/assets/index-*.js`), content load qua API, `/trending-comics` chỉ là trang SPA → cửa 5, không SSR.
- **truyentini.net** (BL/GL/Yuri) — intermittent (200→000 từ env), chưa verify được detail/chapter → `untested`.
- **soaicacomic2.top / lanhlungteam3.top** — SPA (link dựng JS `'+response.data[i].link+'`) → cửa 5 (đã loại lượt trước, xác nhận lại).
- **sinhsieusao.com** — home `<title>` rỗng, không trích được story link (SPA/không nội dung).
- **meosss.com / umetruyenz.org / cuutruyen.moe** — umetruyenz là nginx mặc định (không phải kho); meosss/cuutruyen.moe SPA/không nội dung SSR. Không đếm.
- **hv2tcomics.net / truyentvn.net / luvevalands2.co** — 403 từ env (bot-block), chưa verify được → `untested`.
- **panomic.online / teletruyen.com / lxmanga.org / zettruyen1.com** — 000 từ env (nghi geo/env block), chưa kết luận → `untested`.

### Health-check (5 nguồn healthy có lastCheckedAt cũ nhất, host từ code)
- nettruyen.gg → 200 (0.23s). mangaball.net → 200 (1.71s, redirect mangaball.com). vivicomic.com → 200 (1.29s). yurinekoz.com → 200 (1.20s). www.toptruyenzone10.com → 000 (8s timeout, intermittent 200↔000 như các lượt — không dead).
### Kết quả
- me-truyen-tranh: 17 → **19 healthy** (thêm fastscan, thohamngu). Không repo nào < 10.
### Hướng lượt sau
- Catalog VN gần như kín (đa số src/vi đã có hoặc mirror). Nguồn còn thiếu là kho **manhwa màu Trung/JP riêng** (baozimh, wkcomic, bika) và **webtoon nhóm dịch tự host** — dò qua vBook-extensions (có sẵn `qmanga`, `readmanga`, `weebcentral`) và `kotatsu-parsers` (site Trung/JP màu). Retry các host 000 (panomic, teletruyen, zettruyen, hv2tcomics) khi network ổn.

## 2026-09-30 (lượt lặp) — discover me-truyen-tranh · hướng: dò lại theo keiyoushi src/vi + kotatsu (host từ build.gradle.kts) cho kho manhwa-màu/nhóm dịch tự host
Đổi cách lấy host: từ `build.gradle.kts` của từng extension keiyoushi `src/vi/` (không đoán domain) + `configKeyDomain` của kotatsu vi parsers. Env test chặn gần hết host VN (000/503/522) nên chỉ đạt 1/3 TARGET.

### ĐẠT (1 healthy, khác kho)
- **gantzvn** (gantzvn.com) — nhóm scanlation tự host (GANTZ VN), WordPress wp-manga/Madara. Home 200 (194KB) list `/truyen/<slug>`; detail SSR đủ; chapter `/truyen/<slug>/chap-<n>` có ~27 ảnh thật trên CDN riêng `i.imgur.com` (engine + CDN khác hẳn NetTruyen/OTruyen/truyenfull). Search `/?s=<q>&post_type=wp-manga` trả truyện thật. Kho 'truyện nhóm dịch gốc' — thể loại app chưa cover.

### TRƯỢT / LOẠI
- **moetruyen** (moetruyen.net / truyen.moe) — kho riêng (numeric-id `/manga/<id>-<slug>/chapters/<n>`, home+detail SSR đầy đủ) NHƯNG chapter reader dùng **IMGX protection** (`data-reader-imgx-access-url`, cần imgx-v4-reader.js giải mã ảnh client-side) → cửa 5 (JS challenge chống scrape). Ghi nhận kho riêng đáng chú ý nếu sau có reader giải IMGX.
- **cuutruyen** (cuutruyen.moe) — root 'Kuro Neko Gatekeeper' (gate/JS challenge) → không lấy được content SSR, cửa 5.
- **kamicomi** (kamicomi.com) — root 200 nhưng body 114B `window.location.href="/lander"` → ad-stub (pattern mtrey/thichtruyen), cửa 4/5.
- **nettruyenviet** (nettruyenviet10.com) — title 'NetTruyen Mới - NetTruyenViet' → mirror họ NetTruyen (đã có nettruyengg/nettruyenar), `mirrorOf: nettruyengg`, cửa 2.
- **truyengg** (truyengg.com) — 301 → foxtruyen2.com = mirror `foxtruyen` đã có trong code, `mirrorOf: foxtruyen`, cửa 2.
- **seikowo** (seikowo-app.blogspot.com) — baseUrl là blogspot landing cho app đọc (1.5MB SPA, không trích được link truyện) → cửa 5.
- **kuronoko / truyenmm** (vi-hentai.moe, truyenmmhayr.com) — adult/hentai → loại cửa 4.
- **kuro / truyentranhlh / cmanga / hotruyen / truyentranh.net / 8ternal / gocvui / truyentuoitho / baotang / kho-truyentranh / saytruyen / truyen88 / dilib / khotruyentranh / damco…** — 000/522/503 từ env (geo/network block, không phải dead). Không đếm, ghi nhận retry khi mạng ổn. Trong số đó `goctruyentranhvui17.com`, `langgeek.net` (503), `yurigarden.com` (404 root) chưa verify được nội dung thật → cần lượt sau.

### Health-check (5 nguồn healthy có lastCheckedAt cũ nhất, host từ code)
- nettruyen.gg → 200 (0.36s). yurinekoz.com → 200 (0.66s). vivicomic.com → 200 (0.89s). wd.suicaodex.com → 200 (0.38s, redirect /docs). www.toptruyenzone10.com → 000 (8s timeout, intermittent 200↔000 như các lượt — giữ degraded, không dead).
### Kết quả
- me-truyen-tranh: 19 → **20 healthy** (thêm gantzvn). Registry giờ 34 entries (20 healthy, 13 rejected, 1 untested). Không repo nào < 10.
### Hướng lượt sau
- Env vẫn block gần hết host VN. Muốn ra nguồn mới: (1) retry goctruyentranhvui + langgeek + yurigarden khi mạng/geo ổn (cùng họ kotatsu vi, chưa verify được nội dung); (2) xem kho manhwa màu Trung/JP qua kotatsu site ngoài vi (wkcomic, baozimh) — nhưng không phải tiếng Việt, cân nhắc cửa 4; (3) nếu có reader giải IMGX thì moetruyen là kho riêng rất đáng thêm.

## 2026-09-30 (lượt lặp) — discover me-truyen-tranh · hướng: kho manhwa màu/webtoon VN + lọc host thật ngoài otruyen-cdn + truyendex
Lượt này nhắm bổ sung kho **manhwa màu / webtoon** (ngoài cụm NetTruyen/OTruyen đã bão hòa) và xác minh vài host đang untested. Env vẫn chặn gần hết host VN nên chỉ đạt 0/3 TARGET (không nguồn mới healthy).

### ĐẠT mới
- Không có nguồn nào vượt đủ 5 cửa lượt này. Hầu hết host mới hoặc là mirror (cửa 2) hoặc bị env block 000/redirect ad.

### TRƯỢT / LOẠI (mirror cửa 2 / ad-stub cửa 4-5 / 18+ cửa 4 / MangaDex-frontend cửa 2)
- **truyentranhtuan** (truyentranhtuan.me) — WordPress Madara. MIRROR **nhattruyen** (cửa 2): cùng slug `/yeu-than-ky/`, ảnh chương cùng URL `sv1.otruyencdn.com/uploads/20260607/d566.../chapter_683/page_N.jpg`, detail + chapter giống hệt → `rejected`, `mirrorOf: nhattruyen`.
- **truyendex** (truyendex.cc) — frontend đọc VN proxy API MangaDex (`api.truyendex.cc` → `mangadex.org`). Mirror `mangadex` (cửa 2), kho = MangaDex đã có in-app. Giao diện VN nhưng không phải kho riêng → `rejected`.
- **vietmanhwa** (vietmanhwa.com) — Manhwa 18+ (NTR/rape/mind-control) → không phù hợp catalog general, cửa 4.
- **cmangavn** (cmangavn.com) — root redirect 200 → `educanada.com.mx` (domain nước ngoài, parked) → không phải site truyện VN, cửa 4.
- **truyentranhlh** (truyentranhlh.com) — redirect 200 → `click-v4.junclikrmedi.com` (ad click network) → cửa 4.
- **hamtruyen** (hamtruyen.com) — body 114B `window.location.href="/lander"` → ad-stub (pattern mtrey/thichtruyen/kamicomi), cửa 4/5.
- **goctruyentranhvui17.com** — root redirect 200 → `example.com` (parked/dead) → không phải kho.

### UNTESTED (thêm registry, chờ retry khi mạng/geo ổn — 000 từ env, không phải dead)
- **manhwa.vn**, **goctruyen.com.vn**, **mi2manga.net** — 000 từ env (geo/net block), chưa verify được nội dung.
- **langgeek.net** (503 server), **yurigarden.com** (404 root) — đã cập nhật notes, chưa verify được nội dung thật.

### Health-check (5 nguồn in-app cũ nhất, host từ code)
- nettruyen.gg 200 (0.44s), nettruyenar.com 200 (0.38s), yurinekoz.com 200 (0.56s), vivicomic.com 200 (1.52s), truyenqqko.com 200 (0.54s). → **đủ 20 healthy, không repo nào tụt.**

### Kết quả
- Vẫn **20 healthy**. Registry 34 → **43 entries** (thêm 7 rejected + 3 untested).

### Hướng lượt sau
- Catalog VN truyện tranh giờ **rất kín**: gần như mọi host reachable đều mirror NetTruyen/OTruyen/foxtruyen hoặc frontend MangaDex, còn lại bị env block. Muốn ra nguồn mới cần: (1) retry manhwa.vn/goctruyen/mi2manga khi mạng/geo ổn; (2) dò kho **manhwa màu Trung/JP** qua kotatsu site ngoài vi (wkcomic, baozimh) — nhưng không tiếng Việt, cân nhắc cửa 4; (3) kho webtoon nhóm dịch tự host (ngoài loppytoonn/meosua/thohamngu đã có) — cần host mới không trùng otruyen-cdn.

## 2026-10-01 (lượt lặp) — discover me-truyen-tranh · hướng: retry host chặn + kho manhwa màu Trung/JP + webtoon tự host (otruyen-cdn đã bão hòa)
Đây là lượt **me-truyen-tranh** (discover cũ nhất — CHANGELOG mtime 2026-09-30 23:17). Kết quả: **0 nguồn mới healthy** (TARGET=3). Catalog VN gần như đóng.

### ĐẠT mới
- Không có nguồn nào vượt đủ 5 cửa lượt này.

### TRƯỢT / LOẠI (cửa 2 mirror NetTruyen / cửa 5 JS+API / parked dead / env block)
- **mangatoon** (mangatooncom.vn — MangaToon VN) — webtoon platform thật (canonical/hreflang vi, CDN `cn-e-pic.itoon.org`), list `/vi/book/list` + detail `/vi/<slug>?content_id=<id>` SSR đủ (poster ảnh thật). NHƯNG reader `/vi/watch/<content_id>/<chapter>` và `/vi/<slug>/<id>` chỉ trả poster — ảnh trang truyện load qua `api.itoon.org` (JS + Cloudflare) → **cửa 5**. Kho riêng thật nhưng không scrape được nội dung đọc cơ bản.
- **vlogtruyen66.com** — root trả SPA parking (`lander.parity.domains` + `window.plau...`) → domain parked/dead, **cửa 4**.
- **webtruyen.cc** — home mini thể loại "Nettruyennew" + chapter `.html` → mirror họ **NetTruyen**, `mirrorOf: nettruyengg`, **cửa 2**.
- **nettruyennew.com** — title "Nettruyen - Nettruyennew 2026", thể loại NetTruyen (Echi/Smut/Hentai...) → mirror họ NetTruyen, `mirrorOf: nettruyengg`, **cửa 2**.

### UNTESTED retry (vẫn chặn, giữ nguyên)
- **manhwa.vn**, **goctruyen.com.vn**, **yurigarden.com** — 000 (env/geo block). **mi2manga.net** — 403 (bot-block). **langgeek.net** — 503. → đều giữ `untested`, chưa verify được content.
- **Manhwa màu Trung/JP (kotatsu)**: copymanga 000, wkcomic 000, bika.li 000, baozimh 403, mangago 403 → env chặn hết, chưa có host nào verify được.

### Health-check (5 nguồn in-app cũ nhất, host từ code — source_catalog.dart/_site.dart)
- nettruyen.gg 200 (0.33s), nettruyenar.com 200 (0.43s), yurinekoz.com 200 (0.91s), vivicomic.com 200 (1.01s), truyenqqko.com 200 (0.53s). → **đủ 20 healthy, không repo nào tụt.**

### Kết quả
- Vẫn **20 healthy**. Registry 43 → **47 entries** (thêm 4 rejected: mangatoon, vlogtruyen, webtruyen, nettruyennew).

### Hướng lượt sau
- Lượt này tái xác nhận: mỌi host VN reachable mới đều hoặc **mirror NetTruyen/OTruyen/foxtruyen** (cửa 2), hoặc **MangaDex frontend** (cửa 2), hoặc **JS+API reader** như MangaToon (cửa 5), hoặc bị **env block** 000/403/503. Kho "webtoon VN màu" còn lại (MangaToon) không scrape được nội dung đọc qua SSR.
- Muốn ra nguồn thật từ đây cần một trong: (1) **mạng/geo ổn** để verify manhwa.vn/goctruyen/mi2manga/langgeek/yurigarden hoặc kho manhwa màu Trung/JP; (2) reader giải được **IMGX** (để mở `moetruyen` — kho riêng rất đáng) hoặc giải mã JS+API của MangaToon; (3) khai thác hướng **nhóm scanlation tự host** (ngoài gantzvn/thohamngu/loppytoonn) — cần host không trùng otruyen-cdn.
- Catalog discover vẫn đóng; **ưu tiên chuyển hướng implement** (mangadex/các nguồn healthy đã đủ) hơn là tìm nguồn mới.

## 2026-10-01 06:40 — discover me-truyen-tranh · hướng: kho manhwa/manhua full màu tự host (thoát cụm NetTruyen/OTruyen đã bão hòa)
Lượt này là **me-truyen-tranh** (discover cũ nhất). Hướng: catalogue VN đã kín — mọi host reachable mới đều mirror NetTruyen/OTruyen/foxtruyen hoặc MangaDex-frontend. Chuyển hướng sang **kho manhwa/manhua full màu tự host** + **nhóm dịch tự host** (lỗ thật catalog còn thiếu). Kết quả: **0 nguồn mới healthy** (TARGET=3) — 1 candidate là JS-decrypt reader (cửa 5), 1 còn lại bị env chặn chưa verify được.

### ĐẠT mới
- Không có nguồn nào vượt đủ 5 cửa lượt này.

### TRƯỢT / LOẠI
- **manhuavn** (manhuavn2.com — nhóm dịch manhua full màu VN) — list + detail + chapter đều SSR 200 (detail 66KB, chapter 378KB, đủ breadcrumb + prev/next + select chapter). Nhưng trang chương **KHÔNG** có URL ảnh trang trong HTML tĩnh: reader dùng **AES-CBC + PBKDF2 decrypt client-side** (`CryptoJS.AES.decrypt`, password/IV từ base64 trong `/scripts/reading.js?v=16`, kèm `aes.js`/`sha256.js`/`pbkdf2.js`). Ảnh thật trên `admin.manhuavn2.com/Pictures/...` chỉ là thumbnail gợi ý → **cửa 5** (JS-decrypt reader), reject. Kho manhua full màu tự host đáng chú ý nếu sau có reader giải AES.
- **truyentranhmau** (truyentranhmau.com) — kho chuyên biệt truyện tranh FULL MÀU (manhwa/manhua/webtoon, 7000+ truyện). Home 200 qua web_fetch (thấy list truyện màu hot + truyện mới cập nhật: Toàn Dân Chuyển Chức Ngự Long Sư, Hướng Dẫn Sinh Tồn Dành Cho Ranker, Hiệp Sĩ Sống Vì Ngày Hôm Nay...). Distinct với cụm NetTruyen/OTruyen/VN hiện có. NHƯNG curl từ env này **000 toàn bộ** (home + detail) và web_fetch detail trả `CRAWL_UNKNOWN_ERROR` → chưa verify được detail + chapter content SSR → giữ **untested**, chưa đếm healthy.

### Health-check (5 nguồn in-app cũ nhất, host từ code backend)
- mangaball 200 (1.7s, redirect mangaball.com), vivicomic 200 (1.15s), nettruyen.gg 200 (0.44s), yurinekoz.com 200 (1.03s). **toptruyenzone2** — `www.toptruyenzone10.com` giờ **301 → `www.toptruyenzonee.com`** (domain đổi), nhưng domain mới **000** từ env (8s timeout) → giữ degraded note, không dead (flaky 200↔000 như các lượt). → **20 healthy, không repo nào < 10.**

### Kết quả
- Vẫn **20 healthy**. Registry 47 → **49 entries** (thêm manhuavn rejected + truyentranhmau untested).

### Hướng lượt sau
- Tái xác nhận: các kho manhwa/manhua màu tự host của VN phần lớn dùng **reader AES/JS-decrypt** (manhuavn) hoặc bị env chặn (truyentranhmau). Muốn mở kho full-màu cần reader giải AES — đây là pattern chung, không phải 1 site.
- Danh sách host chẵn chưa verify được do env chặn: truyentranhmau, manhwa.vn, goctruyen, mi2manga (403), langgeek, yurigarden, thienthaitruyen.
- **Ưu tiên hành động implement** (không phải discover): toptruyenzone2 đổi domain sang `www.toptruyenzonee.com` — cần cập nhật host backend khi implement.
