# Nghiên cứu tính năng mới — Mê Truyện Tranh (Manga Crawler 3.0.14)

> Ngày: 2026-08-24 · Chế độ research (chỉ đọc + viết doc, không sửa code).
> Phạm vi đọc: `README.md`, `ARCHITECTURE.md` (§6–§14), `src/` toàn bộ, `electron/main.js`,
> `electron/preload.js`, `electron/lib/connectors/index.js`, `package.json`.
> Không bịa: mọi kênh IPC, con số capability và file dẫn đều tra thật trong code.

---

## 0. Hiện trạng app — bản đồ tính năng (đối chiếu code, *không* tin bảng README)

README mục "Màn hình đã dựng" **đã lỗi thời ở hai chỗ**: nó chưa có màn **Đọc online** và chưa tách
rõ phần nào backend có mà renderer chưa nối. Đối chiếu thật với code:

### 0.1 Màn hình đã **thực sự** dựng (có store + component gọi IPC)

| Màn | File thật | Store | IPC renderer **đang gọi** |
|---|---|---|---|
| Tải truyện | `src/screens/download/` (`DownloadScreen`, `MangaInfoCard`, `QueuePanel`, `ChapterTable`, `UrlBar`) | `useMangaStore`, `useQueueStore` | `detectSiteFromUrl`, `loadManga`, `downloadChapter`, `abortDownload`, `subscribeDownloadProgress`, `loadDownloadQueue`/`saveDownloadQueue`, `openMangaFolder` |
| Mới cập nhật | `src/screens/latest/LatestUpdatesScreen.tsx` | `useLatestStore` | `fetchLatestUpdates`, `listConnectors` |
| Thư viện offline | `src/screens/library/` (`LibraryScreen`, `Reader`, `useLocalChapterPages`) | `useLibraryStore` | `listLocalMangaLibrary`, `loadMangaOfflineFromAbsolutePath`, `listChapterImageFiles`, `readLocalChapterImage`, `getReadProgress`/`setChapterRead`/`clearReadProgress` |
| Đọc online | `src/screens/read/` (`OnlineReadScreen`, `OnlineReader`, `OnlineMangaBar`, `OnlineChapterList`, `useOnlineChapterPages`) | `useOnlineReadStore` | `detectSiteFromUrl`, `loadManga`, `getOnlineReadCacheDir`, `getReadProgress`/`setChapterRead`, `subscribeStreamingChapterEvent` |
| Đóng gói | `src/screens/package/PackageScreen.tsx` | `usePackageStore` | `exportCbz`, `exportPdfFromDir`, `combineCbz`, `splitCbz` (+ progress) |
| Ảnh trùng | `src/screens/duplicates/DuplicatesScreen.tsx` | `useDuplicateStore` | `duplicateSelectFolders`, `duplicateScan`, `duplicateCancelScan`, `duplicateDeleteFiles`, `onDuplicateScanProgress`, `duplicateReadPreview` |
| Plugin | `src/screens/plugins/PluginsScreen.tsx` | `useLogStore` (bắc cầu console) | `listPlugins`, `importPluginFromFile`/`FromUrl`, `enable`/`disable`/`delete`, `exportAllPlugins`, `subscribePluginConsole` |
| Cài đặt | `src/screens/settings/` (`SettingsScreen`, `StoragePanel`, `AccountPanel`, `CookiePanel`) | `useSettingsStore` | `getSavedDownloadPath`/`set`, `getChapterFolderSettings`/`set`, `clearReadCache`, `getAuthSession`/`loginGoogle`/`logout`, `getCookieStatus`, `setCookie`, `extractCloudflareCookie`, `deleteCookie`, `openPath` |

> Chú ý mảng `package`: **chỉ** `exportCbz`/`exportPdfFromDir`/`combineCbz`/`splitCbz`. Tên màn là
> "Đóng gói" nhưng **rename/convert chưa có UI ở đây**.

### 0.2 Backend có, **renderer chưa gọi lần nào** — "mỏ vàng chi phí thấp"

`src/types/electron-api.ts` khai báo 106–110 kênh, nhưng grep toàn `src/` cho thấy một loạt kênh
**main process đã implement, preload đã expose, mà không component/store nào gọi**:

| Kênh IPC (có trong `main.js` + `preload.js`) | Backend module (tra thật) | UI hiện có? |
|---|---|---|
| `manga:fetchBulkScan`, `fetchComicvnMoiNhat`, `bulkScan:getSessions`/`saveSession`, `subscribeBulkScanProgress` | `connectors/index.js` — chỉ **comicvn + moetruyen** có `supportsBulkScan` | **không** |
| `manga:renameScan` / `renamePreview` / `renameApply` / `renameUndo`, `manga:cancelRename`, `subscribeRenameProgress` | `electron/lib/utils/rename/` (scan→plan→apply + **undo**) | **không** |
| `manga:convertImages`, `manga:cancelConvertImages`, `manga:scanImageFolder`, `subscribeConvertImagesProgress` | `utils/others` (sharp convert png/jpg/webp) | **không** |
| `manga:fetchMangadexCovers`, `manga:downloadMangadexCovers` | `services/mangadexCovers` (MangaDex API) | **không** |
| `ebook:detectContentType`, `loadTextEpub`, `readSpineItem`, `loadTextPdf`, `readPdfPage`, `releaseEbook` | `electron/lib/loaders/loadTextEpub.js` + `loadTextPdf.js` (đã có) | **không** (KHÔNG cần thêm phụ thuộc — loader đã viết sẵn) |
| `pickAndLoadCbz` / `pickAndLoadArchive` / `loadCbzFromAbsolutePath` / `listArchivesInDirectory`… | `loaders/loadCbz/loadZip/loadRar` | **không** (thư viện hiện chỉ đọc thư mục ảnh; CBZ/EPUB/MOBI/PDF chưa mở được từ Library) |
| `update:check` / `download` / `install`, `subscribeUpdateDownloadProgress` | `electron/lib/api-clients/updater.js` (đọc Google Sheets version + tải Google Drive) | **không** |
| `sheets:fetchCatalog` / `fetchCatalog2` / `fetchReviews` | `api-clients` (edge function đọc Google Sheets, kèm access token → server chặn quyền) | **không** (AccountPanel chỉ login/logout, không hiện catalog/review) |
| `backup:getAutoBackupPath` / `writeAutoBackup` | `main.js` (auto-backup JSON) | **không** |
| `fs:getFolderSize`, `fs:getFileSize` | `main.js` | **không** (StoragePanel chỉ đếm cache) |
| `manga:loadOfflineFromDisk`, `countLocalChapters`, `filterChaptersWithLocalImages`, `computeFavoriteChapterSync` | `local-library` utils | `countLocalChapters`/`filter…` **không** dùng (chỉ `loadOfflineFromAbsolutePath`) |
| `app:testConnector`, `onTestConnectorProgress` | `connectors/index.js` test 6 bước | **không** (chỉ dùng trong console dev bản gốc; `useConnectorStore` chỉ `listConnectors`) |

**Hệ quả:** nhiều tính năng đã "xong backend" chỉ thiếu UI. Đây là nhóm rẻ nhất để làm.

Ràng buộc hạ tầng quan trọng (từ README + `ARCHITECTURE.md §10`): **app không có backend riêng.**
Chỉ có Supabase nhúng (auth + edge function, anon key nằm trong bundle → **không được tin client,
quyền phải ở RLS**) và Google Sheets/Drive của bản gốc. Mọi thứ cần server mới (đồng bộ đa thiết bị,
đẩy push chương mới) phải **cần dựng BE** — vẽ như làm được ngay là sai.

---

## 1. Nhìn ra ngoài — người dùng cùng phân khúc quen gì mà app này thiếu

Nguồn: tìm web ngày 2026-08-24 (DuckDuckGo, qua script `search.py`). Mỗi tuyên bố ghi nguồn + ngày.
Các nguồn "site chính thức của app clone/unofficial" (tachiyomi.site, tachiyomiapk.com…) là trang
third-party, chỉ dùng để lấy mô tả tính năng phổ biến, không phải nguồn thẩm quyền.

- **Tachiyomi/Mihon** (Android reader+librarian) — có **automatic library update** theo lịch/`Smart
  Updates`: quét danh sách truyện đang follow định kỳ báo/downloaad chương mới, không cần mở app.
  Nguồn: reddit.com/r/manhwa/comments/slm9tr ("How to update all library"), tachiyomi.io ("Swipe to
  Refresh"), post X @iiTachiyomi/status/1745095859732201835 ("Smart Updates").
- **Kotatsu** (Android) — nổi bật **đồng bộ tiến độ đọc / thư viện qua tài khoản AniList/MyAnimeList/
  Kitsu/Shikimori** ("progress sync, connect account, cross-device sync"). Nguồn: apkpure.com Kotatsu
  APK description, grokipedia.com/page/Kotatsu_manga_reader.
- **Komga** (tự-host server) — **metadata tự động** (truy về cover/tag từ nguồn online — MangaDex API,
  AniList…), **collections/read-lists**, `continue reading`, OPDS để app đọc ngoài stream. Nguồn:
  komga.org/docs/guides/scan-analysis-refresh, github.com/gotson/komga/discussions/1577,
  repocloud.io/details/Komga.
- **HakuNeko** (desktop downloader) — **downloading chapters in bulk / mass downloads** nhiều series,
  theo dõi tiến độ đọc. Nguồn: sugggest.com/software/hakuneko, github.com/manga-download/hakuneko.
- **FMD2 / CDisplayEx** — quản lý thư viện + viewer; ít liên quan đến crawler nên dùng làm tham chiếu nhẹ.

Tổng kết khoảng trống bên ngoài so với app này: (1) **theo dõi truyện + tự dò chương mới**, (2)
**đồng bộ danh sách / tiến độ đọc đa thiết bị**, (3) **metadata/tag/collections kiểu Komga**, (4)
**tải hàng loạt nhiều truyện cùng lúc**, (5) **đọc tiếp (continue reading) ở màn thư viện**.

---

## 2. Đề xuất 12 tính năng — đủ ô

> Ghi chú chữ viết tắt: **S** < 1 buổi · **M** 1–3 ngày · **L** > 3 ngày.
> "App đã có phần nào chưa" luôn dẫn file thật — tránh đề xuất thứ app đã có.

### F1. Đổi tên hàng loạt (Rename bulk) — UI cho backend đã có
- **Người dùng được gì:** dọn tên thư mục truyện/chương theo quy tắc (bỏ ký tự lạ, chuẩn hoá) hàng
  loạt mà không phải sửa từng cái tay.
- **App đã có phần nào chưa:** toàn bộ backend `renameScan→renamePreview→renameApply(+undo)`,
  `subscribeRenameProgress`, `manga:cancelRename` ở `electron/main.js` + `electron/lib/utils/rename/`
  (`scanRenameTree.js`, `renamePlan.js`, `renameApply.js`, `autoNormalize.js`, `categories.js`).
  Renderer **chưa gọi kênh nào** (grep `src/`: 0).
- **Sẽ sửa ở đâu:** thêm màn/sub-panel trong `src/screens/package/PackageScreen.tsx` (hoặc màn mới
  `src/screens/rename/` + `src/store/useRenameStore.ts`); gọi `getApi().renameScan/renamePreview/
  renameApply/renameUndo`.
- **Chi phí:** **S–M.** Backend xong; chỉ cần UI: bảng preview + nút áp dụng/undo + bắc progress.
- **Phụ thuộc:** không thêm package. Không native mới (chỉ fs đọc ghi).
- **Rủi ro:** đổi tên sai ảnh hưởng `download_db.json`/path thư viện — backend có **undo** và preview
  nên rủi ro thấp; cần hiện rõ bản preview trước khi áp dụng. Không liên quan site/Cloudflare/bản quyền.

### F2. Convert ảnh hàng loạt (WebP/JPG ⇄ PNG/…) — UI cho backend đã có
- **Người dùng được gì:** đổi định dạng/giảm dung lượng ảnh truyện đã tải (tiết kiệm đĩa, chuẩn hoá
  cho máy đọc cũ).
- **App đã có phần nào chưa:** `manga:convertImages`/`scanImageFolder`/`cancelConvertImages` +
  `subscribeConvertImagesProgress` ở `main.js`; dùng **sharp** (đã trong `dependencies`, đã khai
  `asarUnpack`). Renderer chưa gọi.
- **Sẽ sửa ở đâu:** UI trong `src/screens/package/PackageScreen.tsx` (chọn thư mục → format/quality →
  chạy) + `usePackageStore` (mở rộng).
- **Chi phí:** **S.** Backend xong; sharp có sẵn.
- **Phụ thuộc:** `sharp` đã cài (native, đã `asarUnpack` + optionalDep cho win/mac). Không thêm mới.
- **Rủi ro:** ghi đè ảnh gốc — backend có `deleteOriginal` cờ, mặc định giữ gốc; báo rõ đang ghi đè.

### F3. Đọc ebook text (EPUB/PDF text) — UI cho loader đã viết sẵn
- **Người dùng được gì:** mở truyện dạng văn bản (EPUB/PDF) đọc ngay trong app; thư viện từ "chỉ ảnh"
  lên "ảnh + sách".
- **App đã có phần nào chưa:** `ebook:detectContentType/loadTextEpub/readSpineItem/loadTextPdf/
  readPdfPage/releaseEbook` (main.js) + **loader đã viết sẵn** `electron/lib/loaders/loadTextEpub.js`,
  `loadTextPdf.js`. Renderer chưa gọi.
- **Sẽ sửa ở đâu:** màn reader text mới cạnh `src/screens/library/Reader.tsx`, hoặc mục trong
  library; gọi 6 kênh trên.
- **Chi phí:** **S–M.** Backend xong. UI text renderer (HTML/CSS) dựng mới từ nỗi túi.
- **Phụ thuộc:** `epub2`, `pdf-to-png-converter` đã cài. **`pdf-to-png-converter` là native** (đã
  `asarUnpack` theo ARCHITECTURE §2: "sharp và pdf-to-png-converter" nằm trong `app.asar.unpacked`).
  Không thêm phụ thuộc mới.
- **Rủi ro:** font chữ/định dạng PDF, file lớn nạp RAM (đọc từng spine/page nên kiểm soát được).

### F4. MangaDex covers — tự tải bìa chuẩn từ MangaDex
- **Người dùng được gì:** mỗi truyện có bìa đẹp đúng chuẩn (thay bìa mờ/thiếu tải từ site).
- **App đã có phần nào chưa:** `manga:fetchMangadexCovers` + `downloadMangadexCovers` ở `main.js`;
  `connectors/mangadex.js` có `id` riêng + API. Renderer chưa gọi.
- **Sẽ sửa ở đâu:** nút "Tải bìa MangaDex" trong `src/screens/library/LibraryScreen.tsx` (bên cạnh
  cover hiện có) + `useLibraryStore`.
- **Chi phí:** **S.**
- **Phụ thuộc:** không thêm package; gọi HTTP tới api.mangadex.org.
- **Rủi ro:** API MangaDex rate-limit, cần xử lý 429; không liên quan Cloudflare của site crawl.

### F5. Mở CBZ/EPUB/PDF trực tiếp từ thư viện (archive loader đã có)
- **Người dùng được gì:** thả/đưa file `.cbz/.zip/.rar/.epub/.mobi` vào app là đọc được, không phải
  giải nén ra thư mục ảnh.
- **App đã có phần nào chưa:** `pickAndLoadCbz`/`pickAndLoadArchive`, `loadCbzFromAbsolutePath`,
  `loadArchiveFromAbsolutePath`, `listCbzInDirectory`… + loader `loadCbzForOfflineRead.js`,
  `loadZipForOfflineRead.js`, `loadRarForOfflineRead.js`, `loadEpubForOfflineRead.js`,
  `loadMobiForOfflineRead.js`, `loadPdfForOfflineRead.js` (đầy đủ). Renderer **chưa dùng** (Library
  chỉ `listLocalMangaLibrary` + `loadMangaOfflineFromAbsolutePath`).
- **Sẽ sửa ở đây:** thêm entry "Mở file archive/ebook" trong `src/screens/library/LibraryScreen.tsx`
  (+ điều hướng vào `Reader.tsx`).
- **Chi phí:** **M.** Backend xong; nhưng renderer phải bắc thêm session release + xử lý độ.
- **Phụ thuộc:** `node-unrar-js` (native, đã `asarUnpack`), `epub2`, `kindleunpack` (**MOBI/AZW gọi
  Python `python3`** — `loadMobiForOfflineRead.js:35` tự tìm `python3/python/py`; máy thiếu Python sẽ
  hỏng MOBI, cần nêu rõ). Không thêm gói mới.
- **Rủi ro:** RAM khi giải nén lớn, session temp dọn không kỹ; phụ thuộc Python cho MOBI.

### F6. Theo dõi truyện + tự dò chương mới (local, không cần BE)
- **Người dùng được gì:** đánh dấu truyện đang theo dõi, app tự quét định kỳ (ví dụ hàng ngày) báo
  site vừa đăng chương mới / nút "update tất cả" như Tachiyomi.
- **App đã có phần nào chưa:** phần "đọc đã có" của nền tảng: `fetchLatestUpdates` (đa site song
  song, màn Latest đã dùng) + `computeFavoriteChapterSync`/`filterChaptersWithLocalImages` (main.js,
  renderer chưa dùng) + `read-chapters.json` (tiến độ đọc, `getReadProgress`). Chưa có: danh sách
  "follow" local, scheduler quét định kỳ.
- **Sẽ sửa ở đâu:** `src/store/useLibraryStore.ts` (thêm follows) + `useLatestStore` (tái dùng
  `fetchLatestUpdates` cho bộ follow) + `useQueueStore` (tự thêm chương mới vào hàng đợi). Scheduler
  ở main hoặc `setInterval` trong renderer khi app mở.
- **Chi phí:** **M.**
- **Phụ thuộc:** không thêm package. **Không cần BE** (chỉ quét khi app mở). Nếu muốn quét cả khi
  app đóng / đẩy push → **cần BE** và phải nói thẳng.
- **Rủi ro:** site chặn khi quét nhiều site cùng lúc, Cloudflare; chỉ ~10 site khai
  `supportsLatestUpdates` (tra thật: batcave, cuuTruyen, foxTruyen, moetruyen, oTruyen,
  topTruyenZone2, minotruyen, xbato, yurineko, zettruyen) — runtime còn thêm vài site có
  `fetchLatestUpdates()` (mangadex, netTruyenAr, truyenQQ) nên ~13–15 site. Track follow sai site thì
  phải fallback `loadManga` (chậm, dễ bị chặn), nên giới hạn follow theo site hỗ trợ latest.

### F7. Tải hàng loạt toàn bộ chương một truyện vào hàng đợi (1 cú chạm)
- **Người dùng được gì:** bấm "tải hết" là xếp cả danh sách chương của truyện vào hàng đợi thay vì
  tick từng chương; và chọn nhiều truyện tải hàng loạt (HakuNeko quen làm vậy).
- **App đã có phần nào chưa:** hàng đợi `useQueueStore.start()` xử lý `downloadChapter` tuần tự (đã
  có); `loadManga` trả danh sách chương (có). Chưa có: nút gom cả truyện, chưa gom nhiều truyện.
- **Sẽ sửa ở đâu:** `src/screens/download/ChapterTable.tsx` (nút "chọn tất cả/tải hết") +
  `useQueueStore.addMany`; thêm `useQueueStore` cho nhiều manga cùng lúc.
- **Chi phí:** **S–M** (UI gom + xếp hàng). Nhưng **tốc độ thực tế bị giới hạn bởi F9** (hàng đợi
  chạy tuần tự) — nên gom với F9 mới có giá trị thật.
- **Phụ thuộc:** không thêm gói.
- **Rủi ro:** tải cả truyện dài tốn đĩa/RAM; site chặn khi đẩy nhiều request.

### F8. Lọc/ẩn truyện đã tải đủ + thống kê thư viện kiểu Komga
- **Người dùng được gì:** thư viện chỉ hiện truyện chưa đọc hết, nghe vài truyện lâu ngày; xem tổng
  đĩa đang dùng / số chương đã tải.
- **App đã có phần nào chưa:** `countLocalChapters`/`filterChaptersWithLocalImages` (main.js, chưa
  dùng), `getFolderSize`/`getFileSize` (main.js, chưa dùng), `read-chapters.json` (có). Library hiện
  chỉ `listLocalMangaLibrary` — chưa filter theo tiến độ đọc.
- **Sẽ sửa ở đâu:** `src/screens/library/LibraryScreen.tsx` (bộ lọc + thống kê) + `useLibraryStore`.
- **Chi phí:** **S.**
- **Phụ thuộc:** không thêm gói.
- **Rủi ro:** `getFolderSize`/`countLocalChapters` chạy trên thư viện lớn có thể chậm → cần debounce
  / chạy nền.

### F9. Tải song song nhiều chương (thay hàng đợi tuần tự)
- **Người dùng được gì:** tải n chương cùng lúc thay vì chờ từng cái — rút hàng trăm chương ngắn lại.
- **App đã có phần nào chưa:** NHIỀU và cần cẩn trọng. Hiện `useQueueStore.start()` (src/store/
  useQueueStore.ts:117-163) lặp `for(;;)` gọi `downloadChapter` **một mục một**, vì `manga:abortDownload`
  (main.js:904, `ipcMain.on`) và kênh progress `subscribeDownloadProgress` là **global duy nhất** —
  tải song song nhiều chương sẽ làm abort/progress đan xen nhau. `ARCHITECTURE.md §8.4` ghi rõ 1–5
  luồng chỉ **trong một chương**, không song song giữa chương. Đây là thay đổi mang tính kiến trúc
  backend, không phải UI.
- **Sẽ sửa ở đây:** `electron/main.js` (chuyển sandbox abort/progress từ global sang per-chapter-based)
  + `useQueueStore.start()` chạy `p-limit(concurrency)`; `src/screens/download/QueuePanel.tsx`.
- **Chi phí:** **L** (đụng cốt lõi main.js, rủi ro regression đã có 4 test tải `multiThreadedDownloads`,
  `abort`, `resume`).
- **Phụ thuộc:** `p-limit` đã có trong deps (main-only, không native). Không thêm gói.
- **Rủi ro:** cao — phá abort/resume hiện tại, site chặn vì tăng tải cùng lúc nhiều chương, RAM/đĩa.
  Nên làm **sau** các UI-đã-có-backend.

### F10. Sức khoẻ connector / self-heal domain (test hàng loạt + gợi ý domain mới)
- **Người dùng được gì:** thấy ngay site nào đang hỏng / đổi domain; app gợi ý nạp 1 cú cho site mới
  mà không phải sửa tay.
- **App đã có phần nào chưa:** `app:testConnector` + `onTestConnectorProgress` (main.js, chạy 6 bước
  qua mỗi connector) **đã có — renderer không gọi** (`useConnectorStore` chỉ `listConnectors`).
  `activeDomain` param cho phép đổi domain. Chưa có: chạy test hàng loạt + tự phát hiện domain mới.
- **Sẽ sửa ở đây:** màn mới `src/screens/connectors/` (hoặc tab Cài đặt) + `useConnectorStore` mở
  rộng; gọi `testConnector` cho từng site, hiện bảng đỏ/xanh; "thử domain mới" cho site lỗi.
- **Chi phí:** **M** (test hàng loạt cần chạy tuần tự/batch + option domain mới).
- **Phụ thuộc:** không thêm gói.
- **Rủi ro:** chạy test hàng loạt tấn công nhẹ vào site — cần giới hạn số site/lượt; site chặn.

### F11. Xuất/nhập cấu hình + danh sách truyện đang theo dõi (backup settings)
- **Người dùng được gì:** mang toàn bộ cài đặt + danh sách follow + tinh chỉnh sang máy khác
  (hoặc sau khi cài lại) không phải dựng lại.
- **App đã có phần nào chưa:** `backup:getAutoBackupPath`/`writeAutoBackup` (main.js) tự viết
  `manga-clawer-auto-backup.json` (ARCHITECTURE §14); `settings.json`, `site-cookies.json` lưu trong
  userData (có). Chưa có: UI export/import cụ thể + xuất danh sách follow (F6 chưa tồn tại nên chưa
  gom được).
- **Sẽ sửa ở đâu:** `src/screens/settings/StoragePanel.tsx` (nút xuất/nhập) + main.js nếu cần thêm
  kênh chọn file JSON.
- **Chi phí:** **S–M**.
- **Phụ thuộc:** không thêm gói; **đi kèm cookie → lưu ý bảo mật** (cookie site là nhạy cảm).
- **Rủi ro:** nhập JSON hỏng làm hỏng settings — cần validate; lộ cookie nếu share file.

### F12. Catalog + review (nội dung Member) — nối lại UI cho backend Supabase/Sheets
- **Người dùng được gì:** mở màn "Danh sách truyện / Review" cho người đã đăng nhập, đúng như bản
  gốc (chỉ hiện khi đủ quyền).
- **App đã có phần nào chưa:** `sheets:fetchCatalog/fetchCatalog2/fetchReviews` (main.js, edge
  function đọc Google Sheets **kèm access token → server tự chặn hạng**). AccountPanel hiện **chỉ
  login/logout** (`src/screens/settings/AccountPanel.tsx`), chưa hiện catalog/review.
- **Sẽ sửa ở đây:** màn mới (hoặc nối vào màn Library/Latest) gọi 3 kênh `sheets:*` khi có session.
- **Chi phí:** **M** (UI bảng + vẽ + điều kiện hiện theo auth).
- **Phụ thuộc:** `@supabase/supabase-js` đã cài. Không thêm gói.
- **Rủi ro:** anon key trong bundle → **không tin client**, mọi check quyền ở RLS/edge; nếu user
  chưa đủ hạng server trả lỗi → app phải hiện "không đủ quyền" đúng chỗ. Đây là tính năng
  **không cần dựng BE** (dựa vào backend Google Sheets có sẵn của bản gốc).

---

### Bảng xếp theo Giá trị / Chi phí

| # | Tính năng | Chi phí | Đã có backend? | Giá trị |
|---|---|---|---|---|
| F1 | Đổi tên hàng loạt | S–M | ✅ 100% | Cao |
| F2 | Convert ảnh | S | ✅ 100% | Trung bình |
| F3 | Đọc ebook text | S–M | ✅ 100% | Trung bình |
| F4 | MangaDex covers | S | ✅ 100% | Thấp–TB |
| F5 | Mở CBZ/EPUB/PDF từ thư viện | M | ✅ backend + loader | Cao |
| F6 | Theo dõi + dò chương mới | M | ⚠️ một phần | **Cao nhất (không cần BE)** |
| F7 | Tải hàng loạt cả truyện | S–M | ⚠️ nửa | TB (nếu chưa có F9 thì chậm) |
| F8 | Lọc/ẩn tải đủ + thống kê | S | ⚠️ nửa | TB |
| F9 | Tải song song nhiều chương | **L** | ❌ (đụng cốt lõi) | Cao |
| F10 | Sức khoẻ connector / self-heal | M | ✅ testConnector | Trung bình |
| F11 | Xuất/nhập cấu hình | S–M | ✅ backup | TB–Cao |
| F12 | Catalog + review | M | ✅ (BE Google Sheets) | Thấp (chỉ member) |

---

## 3. Top 3 + spike (làm gì trong <1 buổi để biết chắc khả thi)

### 🥇 F1 — Đổi tên hàng loạt (rẻ nhất, backend đã xong 100%)
**Vì sao top 1:** backend `renameScan/Preview/Apply/Undo` đã viết xong và có test; renderer chỉ thiếu
UI. Sản phẩm tăng "quản lý thư viện" ngay mà không đụng main.js.

**Spike (<1 buổi):**
- Gọi thử từ renderer (prototype màn đơn giản) `getApi().renameScan({ rootDir })` → in `renamePreview`
  kết quả; chạy `renameApply` trên **1 thư mục fake** (tạo 3 thư mục ảo) để xác nhận output; chạy
  `renameUndo` để xác nhận khôi phục.
- Đo: preview trả về đúng danh sách, undo khôi phục đúng.

**Tín hiệu thất bại (bỏ sớm):** `renamePreview` trả lỗi/format khác khai báo type (thuộc về `unknown[]`
trong `electron-api.ts` nên phải kiểm tra thật payload) hoặc undo không khôi phục → bàn giao cho team
backend trước khi dựng UI; nếu phải sửa backend thì trượt sang "M".

### 🥈 F6 — Theo dõi truyện + tự dò chương mới (giá trị cao nhất, không cần BE)
**Vì sao top 2:** là thứ người dùng Tachiyomi/Kotatsu/HakuNeko quen nhất (auto-update library) mà app
này thiếu; tái dùng `fetchLatestUpdates` + `read-chapters.json` đã có, **không cần dựng BE** nếu chỉ
quét khi app mở.

**Spike (<1 buổi):**
- Prototype: thêm list "follow" (lưu `mangaUrl`+`siteId` trong localStorage/zustand persist), bấm
  "quét" → gọi `fetchLatestUpdates` hoặc `loadManga` từng truyện follow → dùng `getReadProgress`
  so với danh sách chương mới để liệt kê "n chương mới".
- Đo số request tối đa khi quét 10–20 follow trên 61 site; kiểm tra site nào `supportsLatestUpdates`
  để giới hạn.

**Tín hiệu thất bại:** nếu site follow KHÔNG nằm trong nhóm `supportsLatestUpdates` (chỉ ~10 site)
thì phải fallback `loadManga` từng truyện → chậm + dễ bị chặn; spike phải đo được số site no-method
và quyết định giới hạn follow theo site. Nếu quá 60% follow cần fallback nặng → thu hẹp thành "theo
dõi trong 10 site hỗ trợ latest" thay vì toàn bộ.

### 🥉 F9 — Tải song song nhiều chương (đúng trọng tâm nhưng L)
**Vì sao top 3:** là upgrade lớn nhất cho "công cụ tải hàng loạt", nhưng giá trị đúng nghĩa chỉ có
khi kèm F7 (tải cả truyện). Cần spike để xác nhận không phá abort/resume trước khi dám cam kết.

**Spike (<1 buổi):**
- Đọc kỹ `useQueueStore.start()` + `main.js:904` `ipcMain.on('manga:abortDownload')` và kênh
  `subscribeDownloadProgress`: xác định state global nào (progress map, cờ abort) đang là một con
  đường duy nhất. Bàn giao: chạy 2 lần `downloadChapter` song song **ở main process** (2 chương khác
  nhau, 2 file tải) xem progress/abort có đan xen/hỏng không.
- Chạy lại 4 test tải (`multiThreadedDownloads`, `abort`, `resume`, `idempotency`) sau khi thử.

**Tín hiệu thất bại:** nếu 2 lần `downloadChapter` song song cùng dùng chung cờ abort/progress và
không tách theo `chapterUrl` được trong phạm vi main.js (không có key per-chapter) → việc song song
giữa chương đụng kiến trúc sâu, chi phí vượt **L** → **bỏ/hạ xuống** và đề xuất giữ tuần tự + chỉ
nâng concurrency trong một chương (đã có, cấu hình `threads`).

---

## 4. Top 3 đường làm ngay + câu trả lời cuối

**Nên làm ngay cái gì:** Làm **F1 (Đổi tên hàng loạt)** trước — backend đã viết xong 100%
(`renameScan/Preview/Apply/Undo` + undo có trong `electron/lib/utils/rename/`), chỉ cần UI, chi phí S–M,
không đụng main.js, không thêm dependency, rủi ro thấp nhờ preview+undo.

**Vì sao:** nó là một trong nhóm "backend có sẵn mà renderer chưa nối" (mỏ vàng chi phí thấp nhất),
mang giá trị quản lý thư viện ngay, và là lối vào an toàn để làm quen luồng nối UI↔IPC trước khi chạm
các tính năng lớn hơn. Đồng thời **F6 (theo dõi + dò chương mới)** là khoản đầu tư chiến lược tương
đương (giá trị cao, không cần BE) nên xếp sau F1.

**Cái gì nên bỏ dù nghe hay:** **F12 (Catalog + review cho Member)** — dù tên nghe "full", nó phục vụ
tập user đăng nhập rất nhỏ, tái hiện tính năng trả phí của bản gốc (dễ vướng bản quyền/điều khoản
Google Sheets), và quyền vẫn phụ thuộc server/RLS (không tin được client vì anon key trong bundle) nên
giá trị thấp so với chi phí M. Không nên ưu tiên **F9 (tải song song)** làm việc đầu tiên vì đụng
cốt lõi main.js (rủi ro phá abort/resume) — để sau khi đã có đà bằng F1/F6.
