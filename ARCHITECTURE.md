# Manga Crawler 3.0.14 — Kiến trúc & Cách hoạt động

> **Nguồn tài liệu này:** backend trong repo được giải nén từ `Manga Crawler-3.0.14-arm64.dmg`
> → `Manga Crawler.app/Contents/Resources/app.asar` (137 MB).
> - `electron/` — backend, **không minify**, còn nguyên JSDoc + comment tiếng Việt → đọc/sửa được 100%.
> - `src/` — renderer **đã được viết lại** (React 19 + TS + Vite + Zustand). Bundle đã minify của bản
>   gốc không giữ trong repo — cần đối chiếu thì extract lại từ DMG. Xem [README.md](README.md).
> - `public/data` — icon app + 61 icon site, Vite copy lại vào `dist/` khi build.
> - `docs/help-screenshots/` — ảnh chụp từng màn hình của bản gốc, dùng làm spec khi dựng nốt các
>   màn hình còn thiếu (để ngoài `public/` để không bị đóng gói vào `dist/`).
> - `node_modules/` không được copy (chạy `pnpm install` để tái tạo). Trong DMG có thêm
>   `app.asar.unpacked/` chỉ chứa native binary của `sharp` và `pdf-to-png-converter`.
>
> Tái tạo lại: `hdiutil attach <file>.dmg -nobrowse -readonly` rồi `npx asar extract app.asar ./out`.

---

## 1. Tóm tắt

Ứng dụng desktop (Electron) tên **"Sưu Tầm Ebook Truyện Tranh"**: tải truyện tranh từ **61 website**,
lưu thành thư mục ảnh, đóng gói CBZ/PDF, đọc offline trong app, và quản lý thư viện local
(đổi tên hàng loạt, quét ảnh trùng, gộp/tách CBZ).

**Không cần đăng nhập** — cổng credit và kiểm tra hạng thành viên của bản gốc đã được gỡ (xem mục 10.2).
Đăng nhập Google chỉ còn là tuỳ chọn để mở Danh sách truyện / Review. Có hệ thống **plugin JS** cho
phép người dùng tự thêm site mới mà không cần build lại app.

Muốn hiểu app làm gì trong 5 phút: xem 19 ảnh trong [docs/help-screenshots/](docs/help-screenshots/) —
tên file map đúng từng màn hình (xem [docs/help-screenshots/README.txt](docs/help-screenshots/README.txt)).

## 2. Stack

| Thành phần | Công nghệ |
|---|---|
| Shell | Electron (contextIsolation bật, nodeIntegration tắt) |
| UI | React 19 + Vite (bundle `dist/assets/index-*.js`), theme lưu ở `localStorage['manga-crawler-theme']` |
| HTTP / parse | `axios` + `cheerio` |
| Ảnh | `sharp`, `jimp`, `@napi-rs/canvas` |
| Đóng gói | `archiver` (CBZ), `pdfkit` (PDF), `extract-zip`, `node-unrar-js` |
| Ebook | `epub2`, `kindleunpack` (+ `kindleunpack_wrapper.py`), `pdf-to-png-converter` |
| Backend | `@supabase/supabase-js` (auth + edge functions), Google Sheets (CSV gviz), Google Drive (updater) |
| Khác | `p-limit` (giới hạn luồng), `protobufjs` (MangaPlus) |

Con số: **106** `ipcMain.handle` + 4 `ipcMain.on`, **61** connector, **72** service/api-client,
**191** file test (Jest).

## 3. Sơ đồ tổng thể

```
┌──────────────────────────────────────────────────────────────┐
│ RENDERER  dist/ (React 19, minified)                         │
│   gọi window.electronAPI.*                                   │
└───────────────┬──────────────────────────────────────────────┘
                │ contextBridge (electron/preload.js — 106 kênh)
┌───────────────▼──────────────────────────────────────────────┐
│ MAIN PROCESS  electron/main.js (97 KB)                       │
│  • createWindow, header Referer cho ảnh CDN, settings, abort │
│  • đăng ký IPC theo nhóm: core / offline library / ebook     │
└───┬───────────────┬───────────────┬──────────────────────────┘
    │               │               │
    ▼               ▼               ▼
┌─────────┐   ┌───────────┐   ┌──────────────┐
│connectors│──▶│ services  │──▶│ base/*       │  Template Method
│ (61 site)│   │ (72 file) │   │ Base/Html/Api│  → downloadChapter()
└─────────┘   └───────────┘   └──────────────┘
    │                                 │
    │                                 ├─▶ utils/ (archive, image, ebook,
    │                                 │          local-library, rename,
    │                                 │          storage, connector, core)
    │                                 └─▶ workers/ (DRM, PDF render)
    ├─▶ plugins/  (plugin JS chạy trong vm sandbox)
    └─▶ api-clients/ (Supabase, Google, FlareSolverr, updater)
```

## 4. Cấu trúc thư mục

```
electron/
├── main.js                 # Main process — 106 IPC handler
├── preload.js              # contextBridge → window.electronAPI (269 dòng)
└── lib/
    ├── base/               # BaseConnectorService, HtmlConnectorService, ApiConnectorService
    ├── connectors/         # 61 file khai báo site + index.js (registry) + disabled/
    ├── services/           # Logic từng site (*Service.js) + *ApiClient.js
    ├── api-clients/        # Supabase, Google OAuth/Sheets, FlareSolverr, updater
    ├── plugins/            # Hệ thống plugin JS (manager, connector, validator, generator)
    ├── loaders/            # Đọc CBZ/ZIP/RAR/PDF/EPUB/MOBI cho chế độ offline
    ├── workers/            # worker_threads: DRM descramble, render PDF
    ├── utils/
    │   ├── archive/        # exportCbz, combineCbz, splitCbz, extract...
    │   ├── connector/      # referer, download, path, HTML helper
    │   ├── local-library/  # quét thư viện local, đếm chương, tìm cover
    │   ├── ebook/          # nhận diện định dạng
    │   ├── image/          # quét trùng, xoay trang đôi, fetch ảnh cho UI
    │   ├── rename/         # scan → plan → apply → undo
    │   ├── storage/        # downloadDb, cookieManager
    │   ├── cache/          # thống kê cache
    │   └── core/           # logger, mangaUtils
    └── __tests__/          # 191 test (Jest)
```

## 5. Tầng Renderer

Bản gốc chỉ đóng gói bundle đã minify (extract lại từ DMG nếu cần đối chiếu), source `src/` không có
trong asar → **renderer đã được viết lại**. Ràng buộc kế thừa từ bản gốc phải giữ nguyên:

- Entry `index.html` ở thư mục gốc, Vite build ra `dist/` với `base: './'` — bản đóng gói nạp bằng
  `loadFile()` (protocol `file://`), đường dẫn tuyệt đối sẽ hỏng.
- Dev server phải chạy cổng **5173** vì `main.js` hard-code `loadURL('http://localhost:5173')`.
- Theme dark/light đọc `localStorage['manga-crawler-theme']` **trước khi** React mount (tránh nháy trắng).
- Font Google Fonts nạp từ CDN → **app cần mạng để hiển thị đúng font**.
- Renderer **không có quyền Node** (`contextIsolation: true`); mọi thao tác file/mạng đi qua IPC.
- Cửa sổ `frame: false` → title bar tự vẽ, vùng kéo bằng `-webkit-app-region: drag`.

Kiến trúc bản viết lại (chi tiết ở [README.md](README.md)): React 19 + TypeScript strict + Vite +
Zustand + CSS Modules. `src/types/electron-api.ts` khai báo đủ 106 kênh IPC; `src/api/client.ts` là
cổng duy nhất chạm `window.electronAPI`.

## 6. Cầu IPC — `window.electronAPI`

Định nghĩa đầy đủ ở [electron/preload.js](electron/preload.js). Đây chính là **API contract** của app.

### 6.1 Kênh request/response (`invoke`) — 106 kênh

| Nhóm | Kênh tiêu biểu |
|---|---|
| **Cửa sổ** | `window:minimize|maximize|close` (dùng `send`, không phải invoke) |
| **Cấu hình** | `app:defaultDownloadPath`, `app:get/setSavedDownloadPath`, `app:get/setChapterFolderSettings` |
| **Connector** | `app:listConnectors`, `app:detectSiteFromUrl`, `app:testConnector` |
| **Nạp truyện** | `manga:load`, `manga:fetchLatestUpdates`, `manga:fetchBulkScan`, `manga:fetchComicvnMoiNhat`, `bulkScan:get/saveSession` |
| **Tải** | `manga:downloadChapter`, `manga:abortDownload` (send), `manga:fetchMangadexCovers`, `manga:downloadMangadexCovers` |
| **Đóng gói** | `manga:exportCbz`, `manga:exportpdf`, `manga:exportPdfFromDir`, `manga:combineCbz`, `manga:splitCbz`, `manga:estimateCbzSizeSplit`, `manga:convertImages` (+ `cancelConvertImages`) |
| **Thư viện local** | `manga:listLocalMangaLibrary`, `manga:listCbzInDirectory`, `manga:listArchivesInDirectory`, `manga:countLocalChapters`, `manga:listChapterImageFiles`, `manga:filterChaptersWithLocalImages`, `manga:computeFavoriteChapterSync` |
| **Đọc offline** | `manga:loadOfflineFromDisk`, `manga:loadCbzFromAbsolutePath`, `manga:loadArchiveFromAbsolutePath`, `manga:pickAndLoadCbz`, `manga:readLocalChapterImage`, `manga:releaseCbzTempDir` |
| **Ebook text** | `ebook:detectContentType`, `ebook:loadTextEpub`, `ebook:loadTextPdf`, `ebook:readSpineItem`, `ebook:readPdfPage`, `ebook:releaseEbook` |
| **Đổi tên** | `manga:renameScan` → `renamePreview` → `renameApply` → `renameUndo` (+ `cancelRename`) |
| **Ảnh trùng** | `duplicate:selectFolders`, `duplicate:scan`, `duplicate:cancel-scan`, `duplicate:readPreview`, `duplicate:deleteFiles` |
| **Cookie** | `cookie:set|delete|getStatus|setSendEnabled`, `cookie:set/deleteAuthToken`, `cookie:extractCloudflare` |
| **Tài khoản** (tuỳ chọn) | `auth:loginGoogle`, `auth:getSession`, `auth:logout` |
| **Nội dung member** | `sheets:fetchCatalog`, `sheets:fetchCatalog2`, `sheets:fetchReviews` |
| **Plugin** | 17 kênh `plugin:*` (list/import/export/enable/disable/delete/update/generate/analyze/restore…) |
| **Cập nhật** | `update:check`, `update:download`, `update:install` |
| **Hệ thống** | `shell:openExternal|openPath|showItemInFolder|openMangaFolder|openChapterFolder`, `fs:getFileSize|getFolderSize`, `cache:getSummary|clear`, `backup:getAutoBackupPath|writeAutoBackup`, `dialog:selectDirectory|selectCbzFiles` |

### 6.2 Kênh push (main → renderer, đăng ký bằng `ipcRenderer.on`)

`manga:log` · `manga:downloadProgress` · `manga:streamingChapterEvent` · `manga:exportCbzProgress` ·
`manga:exportpdfProgress` · `manga:exportPdfFromDirProgress` · `manga:combineCbzProgress` ·
`manga:splitCbzProgress` · `manga:convertImagesProgress` · `manga:renameProgress` ·
`manga:cbzLoadProgress` · `manga:bulkScanProgress` · `manga:comicvnMoiNhatProgress` ·
`duplicate:scan-progress` · `app:testConnectorProgress` · `manga:pluginConsole` ·
`auth:sessionInvalidated` · `update:downloadProgress`

Mỗi hàm `subscribe*/on*` trong preload đều **trả về hàm unsubscribe** → React cleanup gọi thẳng được.

## 7. Main process — [electron/main.js](electron/main.js)

Các phần quan trọng:

1. **`loadProjectEnvFile()`** ([main.js:5](electron/main.js#L5)) — tự đọc `.env` cạnh thư mục `electron/`
   (không dùng dotenv). Chỉ set biến chưa tồn tại.
2. **Chống Cloudflare ngay từ User-Agent**: xoá chuỗi `Electron/x.y` và `manga-crawler/x.y` khỏi
   `app.userAgentFallback` để trông như Chrome thường.
3. **`registerConnectorImageRefererHeaders()`** ([main.js:89](electron/main.js#L89)) — hook
   `session.webRequest.onBeforeSendHeaders`, tự gắn `Referer` đúng domain connector cho request ảnh CDN.
   Đây là mấu chốt để ảnh hiện được trong UI (nhiều CDN chặn hotlink).
4. **`createWindow()`** ([main.js:430](electron/main.js#L430)) — `contextIsolation: true`,
   `nodeIntegration: false`; sự kiện `focus` (debounce 1.5 s) → `runMembershipValidationAndNotify()`
   kiểm tra lại hạng thành viên, hết hạn thì bắn `auth:sessionInvalidated`.
5. **Cờ huỷ tải**: biến `mangaDownloadAbortRequested` set qua `ipcMain.on('manga:abortDownload')`;
   base connector kiểm tra giữa từng trang.
6. **Đăng ký IPC theo nhóm** (tách hàm để `removeHandler` + đăng ký lại sau reload):
   `registerIpcHandlers()`, `registerOfflineLibraryIpc()`, `registerEbookIpc()`,
   `registerCountLocalChaptersHandler()`, `registerComputeFavoriteChapterSyncHandler()`.
7. **Session reader**: `closeActiveReaderSessions()` đóng CBZ/PDF session cũ trước khi mở file mới;
   thư mục giải nén tạm nằm dưới `os.tmpdir()` và có kiểm tra whitelist `isAllowedCbzTempPath()`.

## 8. Tầng Connector — trái tim của app

### 8.1 Registry & nhận diện site — [electron/lib/connectors/index.js](electron/lib/connectors/index.js)

- `REGISTRY` = map `siteId → connector` (61 mục). Thêm site = thêm 1 dòng.
- `detectSiteIdFromUrl(url)` — so host với `domain` + `extraDomains` + `hostIncludes` của từng connector.
- `HIDDEN_CONNECTOR_IDS` — `kenhsinhvien`, `latebooker`, `truyendex`: vẫn tải được nếu dán URL nhưng
  ẩn khỏi dropdown UI.
- API xuất ra: `get`, `listConnectors`, `detectSiteIdFromUrl`, `load`, `downloadChapter`,
  `fetchLatestUpdates`, `fetchBulkScan`, `testConnector`, `registerJsPlugin`, `unregisterJsPlugin`.
- [connectors/disabled/](electron/lib/connectors/disabled/) chứa `weebdex` — code còn nhưng đã gỡ khỏi registry.

### 8.2 Hợp đồng một connector

File connector chỉ là lớp khai báo mỏng, uỷ quyền toàn bộ cho service
(ví dụ [electron/lib/connectors/oTruyen.js](electron/lib/connectors/oTruyen.js)):

```js
module.exports = {
  id: 'otruyen',
  label: 'OTruyen',
  domain: 'https://otruyen.cc/',
  extraDomains: ['https://otruyenapi.com/', 'https://truyenhay24h.net/'],
  icon: getIconPath('otruyen'),
  imageReferer: OTRUYEN_IMAGE_REFERER,
  isImageCdnHost,               // dùng cho hook Referer ở main
  supportsApiFetch: true,
  supportsLatestUpdates: true,  // có thì hiện ở tab "Mới cập nhật"
  // supportsBulkScan, requiresCookie: tuỳ site
  load(url)                { return service.load(url) },
  downloadChapter(payload) { return service.downloadChapter(payload, LABEL) },
  fetchLatestUpdates(opts) { return service.fetchLatestUpdates(opts) },
};
```

### 8.3 Ba lớp base — [electron/lib/base/](electron/lib/base/)

| Lớp | Dùng khi | Phải implement |
|---|---|---|
| `BaseConnectorService` | mọi connector | `load()`, `fetchChapterImages()` |
| `HtmlConnectorService` | site trả HTML | thường chỉ cần khai `selectors: { chapterLinks, title, cover }` — mặc định đã chạy được |
| `ApiConnectorService` | site có REST API | inject `apiClient` có `load()` + `fetchChapterImages()` |

Hook có thể override: `getReferer()`, `getUserAgent()`, `getImageHeaders()`.
`HtmlConnectorService` tự merge cookie (`cookieManager` + `flareCookieSession`) vào request.

### 8.4 Luồng tải chương (Template Method)

`BaseConnectorService.downloadChapter()` ([BaseConnectorService.js:486](electron/lib/base/BaseConnectorService.js#L486))
điều phối 14 bước, subclass không phải viết lại:

```
1. Chuẩn hoá đường dẫn + log       8. Dựng mảng pageInfo
2. Tạo thư mục truyện/chương       9. Ghi chương vào download_db.json
3. Tải cover nếu chưa có          10. Resume: lọc ra trang còn thiếu
4. Kiểm tra cờ abort              11. Tải song song 1–5 luồng, retry 3 lần
5. Mở/tạo download DB             12. Kiểm tra abort lần nữa
6. Chương đã đủ ảnh → bỏ qua      13. Đánh dấu completed / incomplete
7. fetchChapterImages() (abstract)14. Trả kết quả đã enrich
```

Từ main: `manga:downloadChapter` ([main.js:2584](electron/main.js#L2584)) clamp số luồng về **1–5**,
bơm `onLog` / `onProgress` / `shouldAbort`, và nếu renderer gửi `streamRequestId` thì đẩy thêm sự kiện
`manga:streamingChapterEvent` kiểu `{type:'total'}` / `{type:'page', fileName, pageIndex, total}`
→ UI vừa tải vừa đọc được.

### 8.5 Referer / User-Agent / Cookie / Cloudflare

- [utils/connector/connectorReferer.js](electron/lib/utils/connector/connectorReferer.js) — bảng ánh xạ
  host CDN → Referer đúng, dùng cả khi tải file lẫn khi hiển thị ảnh trong UI.
- [utils/storage/cookieManager.js](electron/lib/utils/storage/cookieManager.js) — lưu cookie theo site
  vào `site-cookies.json`, có công tắc bật/tắt gửi cookie (`setCookieSendEnabled`) và ô riêng cho
  auth token. `manga:load` chỉ nhét cookie khi connector khai `requiresCookie`.
- `cookie:extractCloudflare` mở **popup BrowserWindow thật** cho user vượt challenge/đăng nhập, rồi
  hút cookie ra ([main.js:1288](electron/main.js#L1288)).
- [api-clients/flareSolverr.js](electron/lib/api-clients/flareSolverr.js) — tuỳ chọn, trỏ tới
  FlareSolverr local (`http://127.0.0.1:8191/v1`, đổi bằng `FLARESOLVERR_URL`).

### 8.6 `download_db.json` — resume & chống tải lại

Mỗi thư mục truyện có 1 file [download_db.json](electron/lib/utils/storage/downloadDb.js):

```jsonc
{
  "mangaTitle": "...", "mangaUrl": "...", "connector": "otruyen",
  "lastUpdated": "2025-01-01T10:00:00",
  "chapters": {
    "Chapter 1": {
      "status": "completed",            // downloading | completed | incomplete
      "pages": [ { "fileName": "001.jpg", "status": "completed" } ]
                                        // page: pending | completed | failed | skipped
    }
  }
}
```

`isChapterComplete()` kiểm tra cả status chương lẫn **sự tồn tại thật của file** trước khi bỏ qua;
`getMissingPages()` reset trang `failed` về `pending` → lần chạy sau chỉ tải phần thiếu.

### 8.7 Mới cập nhật / Quét tất cả

- `fetchLatestUpdates(siteIds[], {page,…})` — chạy song song nhiều site, mỗi site trả `{siteId, items, page}`,
  site lỗi không làm hỏng cả mẻ.
- `fetchBulkScan(siteId)` — quét nhiều trang danh sách, bắn tiến độ qua `manga:bulkScanProgress`,
  session lưu lại được (`bulkScan:saveSession`). `comicvn` có nhánh riêng `fetchMoiNhatListing`.
- `testConnector(siteId, activeDomain, onProgress)` — self-test có timeout từng bước và
  `enhanceError()` để báo lỗi dễ hiểu (dùng cho màn Cài đặt → kiểm tra site).

## 9. Hệ thống Plugin JS

Cho phép người dùng thêm site mới lúc runtime. Code ở [electron/lib/plugins/](electron/lib/plugins/).

| File | Vai trò |
|---|---|
| `JsPluginManager.js` | vòng đời: import từ file/URL, lưu vào `js_plugins/`, enable/disable, export backup, thống kê, **auto-disable sau 5 lỗi liên tiếp**, denylist `deleted_plugins.json` chống plugin bundled sống lại sau khi xoá |
| `PluginValidator.js` | bắt buộc `id, name, version, author, description, baseUrl`; `version` phải `x.y.z`; `id` chỉ `[a-z0-9-_]`; bắt buộc có 2 hàm `fetchManga`, `fetchChapterImages` |
| `JsPluginConnector.js` | chạy source plugin trong `vm` sandbox rồi bọc lại thành connector (extends `BaseConnectorService`) → **plugin được hưởng nguyên bộ resume/retry/đa luồng** |
| `PluginAutoGenerator.js` | fetch 1 URL truyện, dùng cheerio + heuristic đoán selector (title, cover, danh sách chương, ảnh) |
| `PluginCodeGenerator.js` | sinh code plugin từ kết quả phân tích |
| `pluginConsoleBridge.js` | chuyển `console.*` trong plugin ra `manga:pluginConsole` để debug ngay trong app |

Sandbox chỉ mở đúng 5 API: `console`, `http` (`get`/`post` qua axios, timeout 30 s),
`html` (wrapper cheerio), `json`, `utils`, `storage` — **không có `fs`, không có `require`**.

## 10. Backend dịch vụ — [electron/lib/api-clients/](electron/lib/api-clients/)

### 10.1 Đăng nhập (Supabase + Google OAuth PKCE) — **tuỳ chọn**
[googleAuthService.js](electron/lib/api-clients/googleAuthService.js): mở HTTP server loopback
`http://127.0.0.1:<port>/oauth2callback`, đẩy user ra browser hệ thống, nhận code → đổi token.
Session lưu ở `google-auth-session.json`, tự refresh trước hạn 60 s.
Hàm `validateMembershipSession()` vẫn còn trong module nhưng **không còn call site nào** — app không
kiểm tra hạng thành viên nữa.

### 10.2 Credit tải — **đã gỡ**
Bản gốc chặn user free bằng `supabaseGuestCredits.js` (edge function `consume-free-credit`, tối đa
100 token) và bắn `auth:sessionInvalidated` khi hạng hết hiệu lực. Toàn bộ đã xoá:

| Đã gỡ | Vị trí cũ |
|---|---|
| `lib/api-clients/supabaseGuestCredits.js` + test | xoá hẳn file |
| IPC `trial:ensureFreeUserCreditsByEmail`, `trial:consumeFreeUserDownloadCredit` | `main.js`, `preload.js` |
| `runMembershipValidationAndNotify` + `broadcastSessionInvalidated` + kênh `auth:sessionInvalidated` | `main.js` |
| Kiểm tra hạng khi focus cửa sổ / sau `did-finish-load` / interval 30 phút | `createWindow`, `app.whenReady` |

Hệ quả: **tải đầy đủ, không cần tài khoản**. Backend `manga:downloadChapter` vốn đã không kiểm tra
credit — cổng nằm ở renderer, nên gỡ xong không còn đường chặn nào.

### 10.3 Nội dung member
`sheets:fetchCatalog|fetchCatalog2|fetchReviews` → edge function đọc Google Sheets, **có kèm access
token của user** nên server chặn được người chưa đủ hạng.

### 10.4 Tự cập nhật
[updater.js](electron/lib/api-clients/updater.js): đọc bảng version từ Google Sheets dạng CSV
(`gviz/tq?tqx=out:csv`), file cài tải từ Google Drive (có xử lý trang cảnh báo virus của Drive để lấy
link download thật), tiến độ bắn qua `update:downloadProgress`.

> Cấu hình Supabase (URL + anon key) **nhúng sẵn** trong `lib/api-clients/supabaseEmbeddedConfig.js`,
> override được bằng `SUPABASE_URL` / `SUPABASE_ANON_KEY` (hoặc bản `VITE_*`).

## 11. Xử lý ảnh & DRM

- [workers/drmHeavyWorker.js](electron/lib/workers/drmHeavyWorker.js) — `worker_threads` để không chặn
  main thread: giải scramble kiểu XOR-strip (CuuTruyen, Minotruyen) và ghép lưới 4×4 của ComicDays.
- [workers/pdfRenderWorker.js](electron/lib/workers/pdfRenderWorker.js) — render trang PDF.
- [utils/image/rotateDoublePage.js](electron/lib/utils/image/rotateDoublePage.js) — xoay/tách trang đôi khi xuất.
- [utils/image/duplicateImageScanner.js](electron/lib/utils/image/duplicateImageScanner.js) — quét ảnh trùng,
  có huỷ giữa chừng và bắn `duplicate:scan-progress`. Khi xoá, `deleteFilesUnderRoots()` chặn mọi path
  nằm ngoài `allowedRoots` (thư mục user đã quét) và dùng `shell.trashItem` → vào Thùng rác, không xoá vĩnh viễn.
- MangaPlus có pipeline riêng: [services/mangaPlusProtobuf.js](electron/lib/services/mangaPlusProtobuf.js)
  giải mã protobuf trước khi lấy ảnh.

## 12. Đóng gói, chuyển đổi, dọn thư viện

| Chức năng | Module |
|---|---|
| Xuất CBZ (1 file/chương hoặc gộp) | [utils/archive/exportCbz.js](electron/lib/utils/archive/exportCbz.js) |
| Gộp / tách CBZ (+ ước lượng dung lượng) | `combineCbz.js`, `splitCbz.js` |
| Giải nén CBZ có tên file non-UTF8 | `extractCbzWithEncoding.js` |
| Xuất PDF (từ chương hoặc từ thư mục ảnh) | [utils/ebook/exportPdf.js](electron/lib/utils/ebook/exportPdf.js) |
| Đổi tên hàng loạt | [utils/rename/](electron/lib/utils/rename/): `scanRenameTree` → `renamePlan` → `renameApply` (+ **undo**) + `autoNormalize`, `categories` |
| Thư viện local | [utils/local-library/](electron/lib/utils/local-library/): quét truyện, đếm chương, tìm cover, lọc chương đã có ảnh |

Toàn bộ tác vụ dài đều có kênh progress riêng và (với convert/rename) kênh cancel riêng.

## 13. Đọc offline

`loaders/` xử lý từng định dạng: CBZ, ZIP, RAR (`node-unrar-js`), PDF, EPUB (`epub2`),
MOBI/AZW (gọi Python `kindleunpack_wrapper.py`, có polyfill `imghdr` cho Python 3.13+).

Mô hình **session**: `cbzSessionService.js` / `pdfSessionService.js` giữ thư mục giải nén tạm dưới
`os.tmpdir()`; mở file mới sẽ đóng session cũ; renderer chủ động gọi `manga:releaseCbzTempDir` /
`ebook:releaseEbook` để dọn. Đọc ảnh từng trang qua `manga:readLocalChapterImage` (không nạp cả chương
vào RAM).

## 14. Dữ liệu lưu trên máy

Trong `app.getPath('userData')`:

| File / thư mục | Nội dung |
|---|---|
| `settings.json` | thư mục lưu, định dạng tên thư mục chương… |
| `site-cookies.json` | cookie + auth token theo site |
| `google-auth-session.json` | phiên Supabase/Google |
| `js_plugins/` | plugin đã cài + `*.plugin-meta.json` + `deleted_plugins.json` |
| `manga-clawer-auto-backup.json` | auto backup dữ liệu app |

Trong thư mục tải: `download_db.json` cho mỗi truyện + ảnh chương + cover.
Mặc định thư mục tải: `<Downloads của OS>/Manga`.

## 15. Biến môi trường

Đọc từ `.env` đặt **cạnh thư mục `electron/`** (tức root repo này):

```
SUPABASE_URL=            # hoặc VITE_SUPABASE_URL
SUPABASE_ANON_KEY=       # hoặc VITE_SUPABASE_ANON_KEY
FLARESOLVERR_URL=        # mặc định http://127.0.0.1:8191/v1
COMICVN_COOKIE=          # cookie cứng cho comicvn (tuỳ chọn)
```

## 16. Công thức thêm 1 site mới

1. `electron/lib/services/<site>Service.js` — extends `HtmlConnectorService` (khai `selectors`) hoặc
   `ApiConnectorService` (inject apiClient). Chỉ cần `load()` + `fetchChapterImages()`.
2. `electron/lib/connectors/<site>.js` — khai `{ id, label, domain, icon, imageReferer, … }` + uỷ quyền.
3. Đăng ký vào `REGISTRY` trong [connectors/index.js](electron/lib/connectors/index.js).
4. Thêm icon `public/data/site-icons/<id>.png` (Vite copy sang `dist/`) và URL test mặc định trong
   `connectors/defaultTestUrls.js`.
5. Nếu CDN chặn hotlink → thêm mapping trong `utils/connector/connectorReferer.js`.
6. Viết test trong `electron/lib/__tests__/services/<site>/`.

Không muốn build lại app → viết **plugin JS** (mục 9) thay vì làm 6 bước trên.

## 17. Test

`jest`, `testMatch: **/*.test.js|**/*.test.mjs`, 191 file. Đáng chú ý:
`BaseConnectorService.idempotency.property.test.js` (property-based), `abortFunctionality.test.js`,
`resumeFunctionality.test.js`, `multiThreadedDownloads.test.js`, `responseContract.test.js`
(ràng buộc mọi connector trả cùng một hình dạng response).

Chạy: `pnpm install && npx jest`.

## 18. Lưu ý & rủi ro khi tiếp quản codebase này

- **Source renderer gốc không tồn tại** — đã viết lại ở `src/` (xem [README.md](README.md)). Bản gốc
  minify chỉ còn trong file DMG. Manh mối về cấu trúc cũ: `docs/help-screenshots/README.txt`
  nhắc file `src/content/helpArticles.js`.
- **`package.json` gốc thiếu 5 dependency runtime** mà backend `require` trực tiếp (`yauzl`,
  `iconv-lite`, `adm-zip`, `crypto-js`, `@napi-rs/canvas`) — bản gốc sống nhờ npm hoisting, với pnpm
  thì app crash lúc khởi động. Đã bổ sung.
- **`package.json` nghiêng về Windows**: khai `@img/sharp-win32-x64`, `@napi-rs/canvas-win32-x64-msvc`,
  `supportedArchitectures.os: [current, win32]`. Đã chuyển sang `optionalDependencies` để cài được trên
  macOS/Linux. Ngoài ra `checkSharp.js` còn cơ chế tự cài sharp khi chạy trên Windows.
- **`ELECTRON_RUN_AS_NODE=1`** (có sẵn trong terminal của VS Code) khiến `electron .` chạy như Node và
  crash tại `app.whenReady()`. Dùng `env -u ELECTRON_RUN_AS_NODE pnpm dev`.
- **Cảnh báo `Failed to copy bundled plugin nettruyenar.js`** khi khởi động: thư mục `plugins/` không có
  trong asar gốc — lỗi tồn tại từ bản phát hành, không ảnh hưởng chạy.
- **Domain site thay đổi liên tục** (`goctruyentranhvui31`, `nettruyenviet10`, `cmangax17`,
  `luottruyen12`…). Đây là nợ bảo trì thường trực — có `extraDomains` + `activeDomain` trong
  `testConnector` để giảm đau, nhưng vẫn phải cập nhật tay.
- **`README.md` trong `electron/lib/` đã lỗi thời**: ghi 49 test / 27 site, thực tế 191 test / 61 site.
- **Anon key Supabase nhúng trong bundle** — đúng chuẩn (anon key vốn công khai), nhưng nghĩa là mọi
  ràng buộc quyền phải nằm ở RLS + edge function phía Supabase, không được tin client.
- **Về pháp lý/vận hành**: app tải nội dung có bản quyền từ site bên thứ ba và có cơ chế vượt
  Cloudflare. Nếu định phát hành lại, cân nhắc kỹ phần này.
