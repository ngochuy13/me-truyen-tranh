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
