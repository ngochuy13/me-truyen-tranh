# Sưu Tầm Ebook Truyện Tranh (Manga Crawler) 3.0.14

App desktop Electron tải truyện tranh từ 61 site, đóng gói CBZ/PDF và đọc offline.

- **Backend** (`electron/`) — giải nén từ `app.asar` của bản phát hành, code gốc không minify.
- **Frontend** (`src/`) — **viết lại** bằng React 19 + TypeScript + Vite + Zustand, vì bản gốc chỉ
  đóng gói `dist/` đã minify (source `src/` không có trong asar).
- Kiến trúc chi tiết: [ARCHITECTURE.md](ARCHITECTURE.md).

## Chạy

```bash
pnpm install          # cần pnpm ≥ 10 (build script khai trong pnpm-workspace.yaml)
pnpm dev              # Vite (5173) + Electron, hot reload
```

`electron/main.js` tự chọn nguồn: `app.isPackaged === false` → nạp `http://localhost:5173`,
ngược lại nạp `dist/index.html`.

```bash
pnpm typecheck        # tsc --noEmit — cổng bắt buộc trước khi commit
pnpm build            # typecheck + vite build → dist/
pnpm start            # chạy Electron với bản dist đã build
pnpm test             # jest — 191 test của backend
pnpm icon             # sinh lại icon từ public/data/icon.svg
```

## Đóng gói bản chạy độc lập

```bash
pnpm dist             # build + electron-builder → release/SuuTamEbookTruyenTranh-<version>-portable.exe
pnpm dist:mac         # build + electron-builder → release/Manga Crawler-<version>-arm64.dmg
```

Config nằm ở field `build` trong [package.json](package.json): target `portable` (một file `.exe`
tự giải nén vào `%TEMP%`, không cần cài đặt, không cần Node/pnpm trên máy đích). Icon Windows do
electron-builder tự sinh từ `public/data/icon.png`.

### macOS

`dist:mac` phải override `productName` thành `"Manga Crawler"` (ASCII). electron-builder đặt tên
các helper app theo `productName`, mà bundle có dấu tiếng Việt thì Chromium không spawn được helper
process → browser process trap `SIGTRAP` ngay khi khởi động, trước cả `app.whenReady()`, không log
gì cả. Tên tiếng Việt vẫn giữ ở `CFBundleDisplayName` nên Finder hiển thị đúng. electron-builder
không hỗ trợ `mac.productName` nên phải override bằng cờ `-c.` trong script.

Máy build không có Developer ID thì electron-builder bỏ qua ký, mà bundle chưa ký lại sau khi bị sửa
sẽ không chạy trên Apple Silicon. Hook `afterPack`
([scripts/sign-mac-adhoc.cjs](scripts/sign-mac-adhoc.cjs)) ký ad-hoc bù vào — không ký tay bằng
`codesign --deep` vì lệnh đó xoá sạch entitlements của Electron.

`sharp`, `@img/*`, `@napi-rs/canvas`, `node-unrar-js` được khai trong `asarUnpack` — native `.node`
không load được từ trong `app.asar`. Nếu thiếu, `tryInstallSharpForWindows`
([electron/lib/utils/core/checkSharp.js](electron/lib/utils/core/checkSharp.js)) sẽ cố chạy
`npm install` lúc runtime và thất bại trên máy người dùng.

`productName` chỉ nằm trong `build` (không phải field top-level), nên `app.getName()` vẫn trả về
`name` = `manga-crawler`. Bản đóng gói và bản dev **dùng chung** `userData`
(`%APPDATA%\manga-crawler`): settings, `read-chapters.json`, plugin đã import đều thấy nhau. Muốn
tách thì thêm `"productName"` ở cấp cao nhất của package.json.

## Icon

Nguồn duy nhất là [public/data/icon.svg](public/data/icon.svg) — sửa file đó rồi chạy `pnpm icon`,
script [scripts/build-icon.mjs](scripts/build-icon.mjs) sinh ra:

| File | Dùng ở đâu |
|---|---|
| `public/data/icon.png` (1024) | icon cửa sổ (`electron/main.js`) + logo trên title bar |
| `build/icon.icns` | khâu đóng gói macOS (cần cặp @1x/@2x đủ 16→512, thiếu là `iconutil` từ chối) |

Trên Windows/Linux script bỏ qua bước `.icns` vì `iconutil` chỉ có trên macOS.

> **Chạy trong terminal của VS Code / Claude Code**: biến `ELECTRON_RUN_AS_NODE=1` có sẵn trong môi
> trường sẽ khiến `electron .` chạy như Node và crash ở `app.whenReady()`. Chạy bằng
> `env -u ELECTRON_RUN_AS_NODE pnpm dev`.

## Cấu trúc

```
electron/            Backend gốc (main process, 61 connector, plugin, loader, utils)
src/                 Renderer viết lại
├── api/client.ts        Cổng duy nhất gọi IPC (getApi / isOk / errorOf / safeCall)
├── types/               domain.ts (kiểu nghiệp vụ) + electron-api.ts (106 kênh IPC)
├── store/               Zustand: ui, settings, connector, manga, queue, log
├── hooks/               useBootstrap, useIpcBridge, useStepProgress
├── components/          common, layout, console
└── screens/             download, latest, library, package, duplicates, plugins, settings
public/              data/ (icon + 61 site-icon) và help/ — Vite copy nguyên vào dist/
dist/                Output của vite build
docs/                help-screenshots/ — ảnh từng màn hình bản gốc, dùng làm spec
```

## Màn hình đã dựng

| Màn hình | IPC dùng |
|---|---|
| **Tải truyện** | `app:detectSiteFromUrl`, `manga:load`, `manga:downloadChapter`, `manga:abortDownload`, `manga:downloadProgress` |
| **Mới cập nhật** | `manga:fetchLatestUpdates` (đa site song song) |
| **Thư viện offline** | `manga:listLocalMangaLibrary`, `manga:loadOfflineFromAbsolutePath`, `manga:listChapterImageFiles`, `manga:readLocalChapterImage` |
| **Đóng gói** | `manga:exportCbz`, `manga:exportPdfFromDir`, `manga:combineCbz`, `manga:splitCbz` + 4 kênh progress |
| **Ảnh trùng** | `duplicate:selectFolders`, `duplicate:scan`, `duplicate:deleteFiles` |
| **Plugin** | `plugin:list|enable|disable|delete|importFromFile|importFromUrl|exportAll` |
| **Cài đặt** | `app:*SavedDownloadPath`, `app:*ChapterFolderSettings`, `auth:*`, `cookie:*`, `cache:*` |

Hàng đợi chạy **tuần tự** vì cờ huỷ và kênh tiến độ trong `main.js` đều là global — song song nằm ở
tầng dưới (1–5 luồng cho các trang trong một chương).

## Chưa nối lại (có trong backend, chưa có UI)

Bulk scan, đổi tên hàng loạt, convert ảnh, MangaDex covers, ebook text reader (EPUB/PDF/MOBI),
catalog + review cho Member, auto-update, backup.

## Đã gỡ: cổng credit & bắt buộc đăng nhập

Bản gốc chặn user free bằng credit Supabase và tự kiểm tra hạng thành viên. Toàn bộ luồng này **đã
được gỡ** — tải đầy đủ, không cần tài khoản:

| Đã xoá | Ở đâu |
|---|---|
| IPC `trial:ensureFreeUserCreditsByEmail`, `trial:consumeFreeUserDownloadCredit` | `electron/main.js`, `electron/preload.js` |
| `lib/api-clients/supabaseGuestCredits.js` (gọi edge function `consume-free-credit`) + test | đã xoá file |
| `runMembershipValidationAndNotify` + kênh push `auth:sessionInvalidated` | `electron/main.js` |
| Kiểm tra hạng khi focus cửa sổ / sau khi nạp trang / định kỳ 30 phút | `createWindow`, `app.whenReady` |

Đăng nhập Google vẫn còn nhưng **tuỳ chọn**, chỉ để mở Danh sách truyện / Review (`sheets:*` — server
Supabase vẫn tự kiểm quyền). Không đăng nhập thì mọi chức năng tải/đóng gói/đọc offline vẫn chạy đủ.

## Thay đổi so với `package.json` gốc trong asar

- Thêm 6 dependency backend **thiếu** trong bản gốc: `yauzl`, `iconv-lite`, `adm-zip`, `crypto-js`,
  `@napi-rs/canvas` (+ `jest`, `fast-check` cho test). Bản gốc chạy được nhờ npm hoisting; pnpm dùng
  node_modules nghiêm ngặt nên app crash ngay khi khởi động nếu thiếu.
- Chuyển 3 gói chỉ dành cho Windows (`@img/sharp-*-win32-x64`, `@napi-rs/canvas-win32-x64-msvc`) sang
  `optionalDependencies` để cài được trên macOS/Linux.
- Thêm `scripts`, `zustand`, và toàn bộ devDependencies của renderer.

## Lưu ý

- Log khởi động có cảnh báo `Failed to copy bundled plugin nettruyenar.js` — thư mục `plugins/` không
  có trong asar gốc, cảnh báo này tồn tại từ bản phát hành, không ảnh hưởng chạy.
- Cấu hình Supabase nhúng ở `electron/lib/api-clients/supabaseEmbeddedConfig.js`, override bằng `.env`
  ở thư mục gốc (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `FLARESOLVERR_URL`).
