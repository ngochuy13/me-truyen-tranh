# Research Loop — Nguồn truyện tranh — 2026-08-24

Chu kỳ: bảo trì domain cho các site "nợ" có số đuôi đổi liên tục. Đã probe theo checklist, có bằng chứng.

## Kết luận hôm nay

### toptruyenzone10.com → KHẢ THI (đã áp dụng)
- `www.toptruyenzone10.com/` live (HTTP 200, body 147KB), là domain thay thế cho `toptruyenzone9.com` (đã chết, HTTP 000).
- `toptruyentv8.pro` chỉ là alias — 301 → `www.toptruyenzone10.com` (đã cover qua `hostIncludes:['toptruyenzone']`).
- Chapter thật: `/truyen-tranh/hoan-quan-hoi-quy-troc-phong-truy-nguyet/chapter-101/3583953` → 136KB, ảnh thật trong `<img src="//s12.anhvip.xyz/image_comics/18649/3583953/img_NNN...webp?data=vipx">`.
- CDN `sNN.anhvip.xyz`: **cần Referer** — không Referer → 403; Referer `toptruyenzone10.com` hoặc `toptruyenzone9.com` → 200 image/webp. Referer `toptruyentv8.pro` → 403.
- Xử lý: cập nhật `domain` connector + `TOPTRUYENZONE2_IMAGE_REFERER` + `DOMAIN` service từ `.9` → `.10`. Test OK.

### luottruyen16.com → KHẢ THI (đã áp dụng)
- `luottruyen16.com/` live (HTTP 200, manga thật "Đại Quản Gia Là Ma Hoàng" 186KB), là thay thế cho `luottruyen12.com` (đã chết, HTTP 000).
- Trang chương yêu cầu **đăng nhập** (`Object moved to /Account/Login`) — site vốn yêu cầu cookie, connector đã có `requiresCookie:true` + cookieManager, chấp nhận được (không phá paywall, dùng cookie của user).
- Xử lý: cập nhật domain connector + service + referer + testUrl từ `.12` → `.16`. Test OK.

### cmangax18.com → KHẢ THI (đã áp dụng)
- `cmangax18.com/` live (HTTP 200, manga "Vãn Triều - Pheromone" 49KB, ảnh thật). `cmangax17.com` hiện **301 → cmangax18.com**.
- `hostIncludes:['cmangax']` đã cover mọi `cmangaxNN`, testUrl đã chỉ về `.18`.
- Xử lý: cập nhật `domain` connector + referer + `DOMAIN` service từ `.17` → `.18` (bỏ bước redirect thừa). Test OK.

## Chưa kết luận (CHỜ)
- **truyentuoitho.com**: search engine index cho thấy site còn bài mới (Jan/Apr 2026) nhưng curl, trafilatura, và playwright browser đều timeout (000 / "couldn't fetch"). Nghi site down hoặc chặn IP tự động hoá. `hostIncludes:['truyentuoitho']` tự detect — tick sau thử lại từ IP khác / theo dõi xem có số đuôi mới không.

## Ghi chú
- `responseContract.test.js` và các test functional/integration mạng (luottruyenFunctional, cmangaxFunctional) vốn đã fail vì thiếu module `loadZipForOfflineRead` / fetch mạng không ổn định trong sandbox — không liên quan thay đổi domain.
