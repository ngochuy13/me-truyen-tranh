# PHA A tick N3 — spec port `foxtruyen` (Engine TruyenQQ tham số hoá) — 2026-08-26

> Ghi sổ từ 3 thợ dò read-only (legacy spec + bản đồ code hiện tại + trạng thái gate).
> Tick N3 = "Engine TruyenQQ tham số hoá selector" → `foxtruyen` (+ giữ `truyenqq`).
> CHƯA thi công — tick đang treo vì cây N2 tranh chấp 2 session (xem team-loop-state).

## Verdict probe
- `foxtruyen2.com` SỐNG (HTTP 200). Ảnh thật `i46.hinhgg.com/...` → **200 image/jpeg 389580**.
- **Referer BẮT BUỘC** `https://foxtruyen2.com/` (thiếu → 403 text/html). Nhánh 7 `DÙNG ĐƯỢC`.
- Listing `/truyen-moi-cap-nhat`; trang n → `/trang-{n}.html` (có `.html`); **42 item/trang**.
- Chương `ul.fx-chap-list li a.fx-chap-item__name`, **mới-trước** (phải `oldestFirst`).
- Ảnh chương: `div.content_detail.content_detail_manga img.lazy` (HTML dùng **src nháy đơn**).
- Search: `POST /frontend/search/search` body `search={q}&type=0&token={csrf}`; token từ `input#csrf-token` (GET homepage); headers `X-Requested-With: XMLHttpRequest` + `Origin` + `Referer`.
- Search-result parse dùng chung với truyenqq: `ul#...root > li` (bỏ `.no_result`), `a[href*="truyen-tranh"]`, `p.name`, `div.search_avatar img`.

## Config khác `truyenqq` hiện tại (source_catalog host `foxtruyen2.com`, id `foxtruyen`, hasBackend=false)
| Mặt | truyenqq (hiện tại) | foxtruyen (legacy+probe) |
|---|---|---|
| origin | mirrors `truyenqqko/no` | `https://foxtruyen2.com/` |
| Listing container | `ul.list_grid.grid > li` | `div.item_home` |
| listing title | `div.book_name h3 a` | `a.book_name` (attr title) |
| listing cover | `div.book_avatar img` | `img[data-src]` |
| latest chapter | `div.last_chapter a` | `a.fs14.cl99` |
| page pattern | `/trang-{p}` | `/trang-{n}.html` (chèn `.html`) |
| detail title | `h1[itemprop=name]` | `h1[itemprop=name], .fx-info__title` |
| detail cover | `div.book_avatar img` | `div.fx-cover img[.fx-cover__img]`, fallback `data-src` |
| detail desc | `div.detail-content p` | `#fx-syn-text p` / `.fx-synopsis__text p` (strip `Title:`) |
| chapter link | `div.works-chapter-item a[href]` | `ul.fx-chap-list li a.fx-chap-item__name, li a` |
| chapter img | `div.chapter_content div.page-chapter img` | `div.content_detail.content_detail_manga img.lazy` |
| search | POST `search={kw}` (không token) | POST + `type=0&token={csrf}` (BẮT BUỘC token) |
| referer | `${mirror}/` | `https://foxtruyen2.com/` |

## Cờ bắt buộc khi port (đừng làm sai)
- `hasBackend: true` cho `foxtruyen` **và** đăng ký backend trong `MangaApi.defaultBackends()` — cùng lúc, kẻo `source_registry_test` (set-equality + referer-host) đỏ.
- `referer` = `https://foxtruyen2.com/` và phải khớp catalog host `foxtruyen2.com`.
- KHÔNG đổi id `truyenqq`/`foxtruyen`; fallback vẫn `truyenqq`; `manga_api_fixture` không cần đổi.
- Cấm quét toàn trang lấy ảnh chương (legacy `collectChapterImages` rộng) — phải scope vào `div.content_detail.content_detail_manga img.lazy`.
- ⚠️ Fingerprint legacy `item_home/book_name` mâu thuẫn probe "clone TruyenQQ `list_grid/book_avatar`" — **chưa verify** thật; phải tham số hoá selector theo domain, không hardcode theo truyenqq.

## Cách làm đề xuất (giống pattern NetTruyen)
- Tạo `lib/services/truyenqq/truyenqq_base.dart` (`TruyenQQBase extends SourceBackend`): chứa engine chung (constructor `{client, mirrors}`, `_fetch` mirror-loop, fetchManga/search/detail/chapters/pages, helpers `_elDoc/_el/_attr/_text/src/chapterNumber/_resolve/idFromHref`), expose config override (mirrors, listPath+pageSuffix, selectors item/detail/chapter/page, searchPath/searchNeedsToken).
- `truyenqq_source.dart` → `class TruyenQQBackend extends TruyenQQBase` override mirrors+selectors truyenqq (giữ id).
- `lib/services/foxtruyen/foxtruyen_source.dart` → `FoxTruyenBackend extends TruyenQQBase`, override origin + todo selector theo bảng trên + searchNeedsToken=true.
- Test: `test/support/foxtruyen_fixture.dart` (HTML mẫu + `foxtruyenClient` MockClient), `test/foxtruyen_source_test.dart` (offline, clone idiom `nettruyen_source_test` ưu tiên), `test/foxtruyen_live_test.dart` (`tags: ['live']`, đi qua MangaApi, GET ảnh thật bằng `downloadImageHeaders()`).
- Giữ file < 400 dòng; không thêm dependency.

## Trạng thái gate lúc ghi sổ (đã chạy)
- analyze **0** · test **114 pass / 4 live skip** · format **0 changed**.
- Backlog: B2 ✅ B4 ✅ · T2 ⏳ (HistoryStore/LibraryStore 0 test) · R1 ⏳ (download không retry) · S1 ⏳ (detail_page 444 / download_manager 409 / source_catalog 405).
