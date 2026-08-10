const fs = require('fs');
const { app, BrowserWindow, ipcMain, dialog, nativeImage, session, shell } = require('electron');
const path = require('path');

function loadProjectEnvFile() {
  try {
    const envPath = path.join(__dirname, '..', '.env');
    if (!fs.existsSync(envPath)) return;
    const raw = fs.readFileSync(envPath, 'utf8');
    for (const line of raw.split(/\r?\n/)) {
      const trimmed = String(line || '').trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const eqIdx = trimmed.indexOf('=');
      if (eqIdx <= 0) continue;
      const key = trimmed.slice(0, eqIdx).trim();
      const value = trimmed.slice(eqIdx + 1).trim().replace(/^['"]|['"]$/g, '');
      if (!key) continue;
      if (typeof process.env[key] === 'undefined' || process.env[key] === '') {
        process.env[key] = value;
      }
    }
  } catch {
    /* ignore env parsing errors */
  }
}

loadProjectEnvFile();

// Check and try to install sharp on Windows if missing
const { tryInstallSharpForWindows } = require('./lib/utils/core/checkSharp');
app.whenReady().then(async () => {
  // Bỏ Electron/xxx và manga-crawler/xxx khỏi User-Agent mặc định để tránh bị chặn bởi Cloudflare
  app.userAgentFallback = session.defaultSession.getUserAgent()
    .replace(/Electron\/\S+\s?/, '')
    .replace(/manga-crawler\/\S+\s?/, '');

  if (process.platform === 'win32') {
    await tryInstallSharpForWindows();
  }
});

// Allow HTML5 Audio (chat beep) without a prior user gesture — desktop app, not a random website.
app.commandLine.appendSwitch('autoplay-policy', 'no-user-gesture-required');

const { getImageRefererForUrl } = require('./lib/utils/connector/connectorReferer');
const { fetchRemoteImageAsDataUrl } = require('./lib/utils/image/fetchRemoteImageForUi');
const { detectFormat } = require('./lib/utils/ebook/formatDetector');
const { loadZipFromFilePath } = require('./lib/loaders/loadZipForOfflineRead');
const { loadRarFromFilePath } = require('./lib/loaders/loadRarForOfflineRead');
const { loadPdfFromFilePath } = require('./lib/loaders/loadPdfForOfflineRead');
const { loadEpubFromFilePath } = require('./lib/loaders/loadEpubForOfflineRead');
const { loadMobiFromFilePath } = require('./lib/loaders/loadMobiForOfflineRead');
const { listArchivesInDirectory } = require('./lib/utils/archive/listArchivesInDirectory');
const { detectEbookContentType } = require('./lib/utils/ebook/detectEbookContentType');
const { loadTextEpubFromFilePath, readSpineItem } = require('./lib/loaders/loadTextEpub');
const { loadTextPdfFromFilePath, readPdfPage } = require('./lib/loaders/loadTextPdf');
const {
  normalizeChapterFolderFormat,
  formatFolderName,
  formatChapterFolderName,
  isFlatChapterLayout,
  getFlatChapterImageNamePrefix,
} = require('./lib/utils/core/mangaUtils');
const { resolveMangaDir, resolveChapterDir } = require('./lib/utils/connector/connectorPathUtils');

/**
 * Gốc thư mục truyện: ưu tiên đường dẫn tuyệt đối (offline) nếu hợp lệ, không thì Save To + tên.
 */
function resolveMangaRootForRead(baseSaveDir, mangaTitle, offlineMangaDirAbsolute) {
  const absRaw = String(offlineMangaDirAbsolute || '').trim();
  if (absRaw) {
    try {
      const r = path.resolve(absRaw);
      if (fs.existsSync(r)) {
        const st = fs.statSync(r);
        if (st.isDirectory()) return r;
      }
    } catch {
      /* fall through */
    }
  }
  const base = String(baseSaveDir || '').trim();
  const mt = String(mangaTitle || '').trim();
  if (!base || !mt) return null;
  return resolveMangaDir(base, mt);
}

/** Ảnh CDN cần Referer = domain connector (Java: connector.getDomain() khi download). */
function registerConnectorImageRefererHeaders() {
  session.defaultSession.webRequest.onBeforeSendHeaders((details, callback) => {
    const ref = getImageRefererForUrl(details.url);
    if (ref) {
      callback({
        requestHeaders: {
          ...details.requestHeaders,
          Referer: ref,
        },
      });
      return;
    }
    callback({ requestHeaders: details.requestHeaders });
  });
}

const connectors = require('./lib/connectors');
const googleAuth = require('./lib/api-clients/googleAuthService');

const cookieManager = require('./lib/utils/storage/cookieManager');
const readProgressStore = require('./lib/utils/storage/readProgressStore');
const cuuTruyenClient = require('./lib/api-clients/cuuTruyenClient');
const updater = require('./lib/api-clients/updater');
const { openLoginPopupAndGetCookies } = require('./lib/utils/cookieExtractor');

// Inject connector registry into cookieManager to break circular dependency
cookieManager.setRegistry(connectors);

/** Renderer gửi khi bấm Dừng — downloadChapter kiểm tra giữa các trang. */
let mangaDownloadAbortRequested = false;

const isDev = !app.isPackaged;

let mainWindow = null;

/** Thư mục giải nén CBZ tạm (dưới temp); dọn khi mở CBZ khác hoặc renderer gọi release.
 *  Còn dùng cho các định dạng khác (ZIP/RAR/EPUB/PDF/MOBI) vẫn cần extract thật. */
let lastCbzTempExtractDir = null;

/** Active CBZ session id (xem electron/lib/services/cbzSessionService.js).
 *  Khi mở CBZ mới, session cũ được close để giải phóng file handle + bộ nhớ. */
let lastCbzSessionId = null;

/** Active PDF session id (xem electron/lib/services/pdfSessionService.js).
 *  Tương tự CBZ: chỉ giữ 1 file đang đọc, mở file mới là đóng cái cũ. */
let lastPdfSessionId = null;

/** Đóng mọi session reader (CBZ + PDF) đang sống — dùng trước khi mở file mới. */
function closeActiveReaderSessions() {
  if (lastCbzSessionId) {
    try {
      require('./lib/services/cbzSessionService').closeSession(lastCbzSessionId);
    } catch { /* */ }
    lastCbzSessionId = null;
  }
  if (lastPdfSessionId) {
    try {
      require('./lib/services/pdfSessionService').closeSession(lastPdfSessionId);
    } catch { /* */ }
    lastPdfSessionId = null;
  }
}

/** Cache extractDir cho EPUB text reader: absolutePath → extractDir */
const ebookSessionCache = new Map();

function getCbzTempRoot() {
  return path.join(app.getPath('temp'), 'manga-crawler-cbz');
}

function isAllowedCbzTempPath(dir) {
  const root = path.resolve(getCbzTempRoot());
  const child = path.resolve(String(dir || '').trim());
  const rel = path.relative(root, child);
  return rel !== '' && !rel.startsWith('..') && !path.isAbsolute(rel);
}

/**
 * Để export PDF/CBZ/EPUB từ một CBZ đang mở dưới dạng session, ta cần file
 * thật trên đĩa — materialize các chương được chọn vào temp dir, rồi để
 * caller chạy export như đang đọc một thư mục offline bình thường. Caller
 * phải gọi `cleanup()` sau khi xong (hoặc khi lỗi).
 *
 * Trả `{ ok:true, materialized:false, dir, cleanup }` khi `absoluteMangaDir`
 * không phải session URI — caller cứ truyền `dir` vào pipeline cũ.
 *
 * @param {string} absoluteMangaDir
 * @param {Array<{folderBasename?: string, title?: string}>} chapters
 * @param {(folderBasename: string, done: number, total: number) => void} [onProgress]
 */
async function materializeIfSession(absoluteMangaDir, chapters, onProgress) {
  const cbzSession = require('./lib/services/cbzSessionService');
  const pdfSession = require('./lib/services/pdfSessionService');

  // Chọn service phù hợp dựa theo URI; nếu không phải session thì trả nguyên dir.
  const sessionMod = cbzSession.isSessionUri(absoluteMangaDir)
    ? cbzSession
    : pdfSession.isSessionUri(absoluteMangaDir)
      ? pdfSession
      : null;
  if (!sessionMod) {
    return {
      ok: true,
      materialized: false,
      dir: String(absoluteMangaDir || ''),
      cleanup: async () => { },
    };
  }
  const sid = sessionMod.sessionIdFromUri(absoluteMangaDir);
  const session = sessionMod.getSession(sid);
  if (!session) {
    return { ok: false, error: 'Phiên đã đóng. Hãy mở lại file.' };
  }

  const tempRoot = path.join(
    getCbzTempRoot(),
    `export-${Date.now()}-${require('crypto').randomBytes(4).toString('hex')}`,
  );
  await fs.promises.mkdir(tempRoot, { recursive: true });

  // Danh sách chương cần materialize:
  //   - CBZ session: từ `chapters` truyền vào, hoặc toàn bộ session khi rỗng.
  //   - PDF session: luôn là chương ảo duy nhất `_pdf_pages`.
  let targets;
  if (sessionMod === pdfSession) {
    targets = [{ folderBasename: pdfSession.PDF_PAGES_FOLDER }];
  } else {
    targets = Array.isArray(chapters) && chapters.length > 0
      ? chapters
      : [...session.chaptersMap.keys()].map((fb) => ({ folderBasename: fb }));
  }
  const total = targets.length;
  let done = 0;

  for (const ch of targets) {
    const fb = String(ch?.folderBasename || '').trim();
    if (!fb) continue;
    if (
      sessionMod === cbzSession &&
      !session.chaptersMap.has(fb)
    ) {
      continue;
    }
    const destDir = path.join(tempRoot, fb);
    const res = await sessionMod.materializeChapter(sid, fb, destDir);
    if (!res.ok) {
      try { await fs.promises.rm(tempRoot, { recursive: true, force: true }); } catch { /* */ }
      return { ok: false, error: res.error || 'Không trích xuất được chương.' };
    }
    done += 1;
    if (onProgress) onProgress(fb, done, total);
  }

  return {
    ok: true,
    materialized: true,
    dir: tempRoot,
    cleanup: async () => {
      try { await fs.promises.rm(tempRoot, { recursive: true, force: true }); } catch { /* */ }
    },
  };
}

async function runLoadCbzFromFile(cbzPath) {
  // Dọn session/extract của lần mở trước.
  closeActiveReaderSessions();
  if (lastCbzTempExtractDir) {
    try {
      fs.rmSync(lastCbzTempExtractDir, { recursive: true, force: true });
    } catch {
      /* */
    }
    lastCbzTempExtractDir = null;
  }

  const baseName = path.basename(cbzPath);
  sendLog(`Đang mở: ${baseName}…`, 'info');
  sendCbzLoadProgress({ phase: 'extracting', extracted: 0, total: 0 });

  // Hướng chính: mở CBZ thành session (yauzl giữ handle, decompress mỗi trang
  // theo yêu cầu). Không ghi gì ra đĩa cho tới khi user thực sự cần (export).
  const { loadCbzFromFilePathStreaming, loadCbzFromFilePath } = require('./lib/loaders/loadCbzForOfflineRead');
  let result = await loadCbzFromFilePathStreaming(cbzPath);

  if (result.ok) {
    lastCbzSessionId = result.sessionId || null;
  } else {
    // Fallback: nếu mở session thất bại (file ZIP lạ, layout không nhận diện
    // được, v.v.), thử lại với pipeline extract-to-disk cũ.
    sendLog(`Mở nhanh CBZ thất bại (${result.error || ''}), fallback giải nén…`, 'warn');
    let lastReportedPct = -1;
    const onProgress = (extracted, total) => {
      if (total > 0) {
        const pct = Math.floor((extracted / total) * 100);
        if (pct !== lastReportedPct) {
          lastReportedPct = pct;
          sendCbzLoadProgress({ phase: 'extracting', extracted, total, pct });
        }
      }
    };
    result = await loadCbzFromFilePath(cbzPath, { tempRoot: getCbzTempRoot(), onProgress });
    if (result.ok) {
      lastCbzTempExtractDir = path.resolve(result.cbzTempExtractDir);
    }
  }

  if (result.ok) {
    sendLog(`Đã mở: ${baseName} (${result.chapters?.length ?? 0} chương)`, 'success');
    sendCbzLoadProgress({ phase: 'done', pct: 100 });
  } else {
    sendLog(`Mở CBZ thất bại: ${result.error || 'Lỗi không xác định'}`, 'error');
    sendCbzLoadProgress({ phase: 'error', error: result.error });
  }
  return result;
}

async function runLoadArchiveFromFile(filePath) {
  closeActiveReaderSessions();
  if (lastCbzTempExtractDir) {
    try {
      fs.rmSync(lastCbzTempExtractDir, { recursive: true, force: true });
    } catch {
      /* */
    }
    lastCbzTempExtractDir = null;
  }
  const format = detectFormat(filePath);
  let result;
  if (format === 'cbz') {
    const { loadCbzFromFilePathStreaming, loadCbzFromFilePath } = require('./lib/loaders/loadCbzForOfflineRead');
    result = await loadCbzFromFilePathStreaming(filePath);
    if (result.ok) {
      lastCbzSessionId = result.sessionId || null;
    } else {
      result = await loadCbzFromFilePath(filePath, { tempRoot: getCbzTempRoot() });
    }
  } else if (format === 'zip') {
    result = await loadZipFromFilePath(filePath, { tempRoot: getCbzTempRoot() });
  } else if (format === 'rar') {
    result = await loadRarFromFilePath(filePath, { tempRoot: getCbzTempRoot() });
  } else if (format === 'pdf') {
    const { loadPdfFromFilePathStreaming } = require('./lib/loaders/loadPdfForOfflineRead');
    // Thử mở PDF dưới dạng session (pdfjs giữ doc, render mỗi trang theo yêu cầu).
    result = await loadPdfFromFilePathStreaming(filePath);
    if (result.ok) {
      lastPdfSessionId = result.sessionId || null;
    } else {
      sendLog(`Mở nhanh PDF thất bại (${result.error || ''}), fallback render…`, 'warn');
      result = await loadPdfFromFilePath(filePath, {
        tempRoot: getCbzTempRoot(),
        onProgress: (extracted, total) => {
          const pct = total > 0 ? Math.round((extracted / total) * 100) : 0;
          sendCbzLoadProgress({ pct, extracted, total });
        },
      });
    }
  } else if (format === 'epub') {
    result = await loadEpubFromFilePath(filePath, { tempRoot: getCbzTempRoot() });
  } else if (format === 'mobi') {
    result = await loadMobiFromFilePath(filePath, {
      tempRoot: getCbzTempRoot(),
      onProgress: (extracted, total) => {
        const pct = total > 0 ? Math.round((extracted / total) * 100) : 0;
        sendCbzLoadProgress({ pct, extracted, total });
      },
    });
  } else {
    const ext = path.extname(String(filePath || '')).toLowerCase() || String(filePath || '');
    return { ok: false, error: `Unsupported file format: ${ext}` };
  }
  if (result.ok && result.cbzTempExtractDir) {
    const cbzSession = require('./lib/services/cbzSessionService');
    const pdfSession = require('./lib/services/pdfSessionService');
    // Session URI là alias logic, không phải đường dẫn — đừng nhầm vào tracker
    // dùng cho disk-based cleanup.
    if (
      !cbzSession.isSessionUri(result.cbzTempExtractDir) &&
      !pdfSession.isSessionUri(result.cbzTempExtractDir)
    ) {
      lastCbzTempExtractDir = path.resolve(result.cbzTempExtractDir);
    }
  }
  return { ...result, sourceFile: filePath };
}

function settingsPath() {
  return path.join(app.getPath('userData'), 'settings.json');
}

function autoBackupFilePath() {
  return path.join(app.getPath('userData'), 'manga-clawer-auto-backup.json');
}

function readSettings() {
  try {
    return JSON.parse(fs.readFileSync(settingsPath(), 'utf8'));
  } catch {
    return {};
  }
}

function writeSettings(partial) {
  const next = { ...readSettings(), ...partial };
  fs.mkdirSync(path.dirname(settingsPath()), { recursive: true });
  fs.writeFileSync(settingsPath(), JSON.stringify(next, null, 2), 'utf8');
}

function getChapterFolderSettings() {
  const s = readSettings();
  return normalizeChapterFolderFormat({
    mode: s.chapterFolderMode,
    prefix: s.chapterFolderPrefix,
    padDigits: s.chapterFolderPadDigits,
    layout: s.chapterFolderLayout,
  });
}

const DOWNLOAD_QUEUE_FILENAME = 'download_queue.json';

/** Đường dẫn file hàng đợi trong thư mục lưu; rỗng nếu chưa chọn thư mục. */
function downloadQueueFilePath(baseSaveDir) {
  const base = String(baseSaveDir || '').trim();
  if (!base) return '';
  return path.join(path.resolve(base), DOWNLOAD_QUEUE_FILENAME);
}

/** Thư mục mặc định: <Downloads của OS>/Manga — đa nền tảng qua Electron (Windows, macOS, Linux). */
function getDefaultMangaSaveDir() {
  return path.join(app.getPath('downloads'), 'Manga');
}

function createWindow() {
  const appIconPath = isDev
    ? path.join(__dirname, '..', 'public', 'data', 'icon.png')
    : path.join(__dirname, '..', 'dist', 'data', 'icon.png');

  // macOS bỏ qua `icon:` của BrowserWindow — icon lấy từ bundle .app, mà lúc dev bundle đó
  // là Electron.app nên dock hiện hình nguyên tử. Phải set dock icon thủ công.
  if (process.platform === 'darwin' && app.dock && fs.existsSync(appIconPath)) {
    const dockIcon = nativeImage.createFromPath(appIconPath);
    if (!dockIcon.isEmpty()) app.dock.setIcon(dockIcon);
  }

  mainWindow = new BrowserWindow({
    width: 1280,
    height: 800,
    minWidth: 1100,
    minHeight: 640,
    center: true,
    frame: false,
    backgroundColor: '#0e0e0e',
    icon: fs.existsSync(appIconPath) ? appIconPath : undefined,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
    },
  });

  if (isDev) {
    mainWindow.loadURL('http://localhost:5173');
  } else {
    mainWindow.loadFile(path.join(__dirname, '..', 'dist', 'index.html'));
  }
}

function sendLog(msg, level = 'info') {
  if (mainWindow && !mainWindow.isDestroyed()) {
    mainWindow.webContents.send('manga:log', { msg, level, t: Date.now() });
  }
}

const { setPluginConsoleSender } = require('./lib/plugins/pluginConsoleBridge');
setPluginConsoleSender((payload) => {
  if (mainWindow && !mainWindow.isDestroyed()) {
    mainWindow.webContents.send('manga:pluginConsole', payload);
  }
});

function sendDownloadProgress(payload) {
  if (mainWindow && !mainWindow.isDestroyed()) {
    mainWindow.webContents.send('manga:downloadProgress', payload);
  }
}

function sendCbzLoadProgress(payload) {
  if (mainWindow && !mainWindow.isDestroyed()) {
    mainWindow.webContents.send('manga:cbzLoadProgress', payload);
  }
}

/** Đăng ký sớm — lazy-require để tránh lỗi vòng phụ thuộc; gọi một lần khi app ready. */
function registerCountLocalChaptersHandler() {
  try {
    ipcMain.removeHandler('manga:countLocalChapters');
  } catch {
    /* channel chưa có */
  }
  ipcMain.handle('manga:countLocalChapters', (_event, { baseSaveDir, mangaTitle }) => {
    const { countCompletedChaptersOnDisk } = require('./lib/utils/local-library/localChapterCount');
    const base = String(baseSaveDir || '').trim();
    const title = String(mangaTitle || '').trim();
    if (!base || !title) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.', count: 0 };
    }
    try {
      const count = countCompletedChaptersOnDisk(base, title);
      return { ok: true, count };
    } catch (e) {
      return { ok: false, error: String(e?.message || e), count: 0 };
    }
  });
}

/** Frontier chương mới Yêu thích — khớp mobile remoteChaptersAfterLatestLocalDownload. */
function registerComputeFavoriteChapterSyncHandler() {
  try {
    ipcMain.removeHandler('manga:computeFavoriteChapterSync');
  } catch {
    /* channel chưa có */
  }
  ipcMain.handle('manga:computeFavoriteChapterSync', (_event, { baseSaveDir, mangaTitle, remoteChapters }) => {
    const { computeFavoriteChapterSync } = require('./lib/utils/local-library/computeFavoriteChapterSync');
    const base = String(baseSaveDir || '').trim();
    const title = String(mangaTitle || '').trim();
    if (!base || !title) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.' };
    }
    try {
      const result = computeFavoriteChapterSync(base, title, remoteChapters);
      return { ok: true, ...result };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });
}

/** Đăng ký IPC thư viện offline — tách riêng + removeHandler để luôn ghi đè sau khi reload main. */
function registerOfflineLibraryIpc() {
  try {
    ipcMain.removeHandler('manga:listLocalMangaLibrary');
  } catch {
    /* channel chưa có */
  }
  try {
    ipcMain.removeHandler('manga:loadOfflineFromAbsolutePath');
  } catch {
    /* */
  }
  ipcMain.handle('manga:listLocalMangaLibrary', (_event, { baseSaveDir }) => {
    const { listLocalMangaUnderSaveDir } = require('./lib/utils/local-library/listLocalMangaLibrary');
    const base = String(baseSaveDir || '').trim();
    if (!base) {
      return { ok: false, error: 'Thiếu thư mục lưu.', items: [] };
    }
    try {
      const items = listLocalMangaUnderSaveDir(base);
      return { ok: true, items };
    } catch (e) {
      return { ok: false, error: String(e?.message || e), items: [] };
    }
  });
  ipcMain.handle('manga:loadOfflineFromAbsolutePath', (_event, { absoluteMangaDir }) => {
    // CBZ session: tái sử dụng session đang sống (nếu user vẫn ở trong cùng phiên app).
    // Khi session đã chết — không có cách dựng lại từ chỉ URI; bắt caller gọi
    // openArchivePath / loadCbzFromAbsolutePath để mở lại file gốc.
    {
      const cbzSession = require('./lib/services/cbzSessionService');
      if (cbzSession.isSessionUri(absoluteMangaDir)) {
        const sid = cbzSession.sessionIdFromUri(absoluteMangaDir);
        const session = cbzSession.getSession(sid);
        if (!session) {
          return { ok: false, error: 'Phiên CBZ đã đóng. Hãy mở lại file CBZ.' };
        }
        const chapters = [];
        for (const [folderBasename, state] of session.chaptersMap.entries()) {
          chapters.push({
            folderBasename,
            title: state.title,
            url: state.url,
          });
        }
        const manga = {
          title: session.title,
          mangaUrl: '',
          siteId: '',
          coverUrl: '',
          offlineOnly: true,
          offlineMangaDirAbsolute: cbzSession.sessionUri(sid),
          cbzTempExtractDir: cbzSession.sessionUri(sid),
          cbzFilePath: session.zipPath,
        };
        return { ok: true, manga, chapters };
      }
      const pdfSession = require('./lib/services/pdfSessionService');
      if (pdfSession.isSessionUri(absoluteMangaDir)) {
        const sid = pdfSession.sessionIdFromUri(absoluteMangaDir);
        const session = pdfSession.getSession(sid);
        if (!session) {
          return { ok: false, error: 'Phiên PDF đã đóng. Hãy mở lại file PDF.' };
        }
        const manga = {
          title: session.title,
          mangaUrl: '',
          siteId: '',
          coverUrl: '',
          offlineOnly: true,
          offlineMangaDirAbsolute: pdfSession.sessionUri(sid),
          cbzTempExtractDir: pdfSession.sessionUri(sid),
          pdfFilePath: session.pdfPath,
        };
        const chapters = [
          {
            folderBasename: pdfSession.PDF_PAGES_FOLDER,
            title: session.title,
            url: `offline:${encodeURIComponent(pdfSession.PDF_PAGES_FOLDER)}`,
          },
        ];
        return { ok: true, manga, chapters };
      }
    }
    const { loadOfflineMangaFromAbsolutePath } = require('./lib/loaders/loadOfflineMangaFromDisk');
    try {
      return loadOfflineMangaFromAbsolutePath(absoluteMangaDir);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });
  try {
    ipcMain.removeHandler('manga:pickAndLoadCbz');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:releaseCbzTempDir');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:listCbzInDirectory');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:findFirstImageInDirectory');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:loadCbzFromAbsolutePath');
  } catch {
    /* */
  }
  ipcMain.handle('manga:listCbzInDirectory', async (_event, { dir }) => {
    const { listCbzInDirectory } = require('./lib/utils/local-library/listCbzInDirectory');
    try {
      return await listCbzInDirectory(dir);
    } catch (e) {
      return { ok: false, error: String(e?.message || e), files: [] };
    }
  });
  ipcMain.handle('manga:findFirstImageInDirectory', (_event, { dir }) => {
    const d = String(dir || '').trim();
    if (!d || !isAllowedCbzTempPath(d)) {
      return { ok: false, error: 'Đường dẫn không hợp lệ.' };
    }
    const root = path.resolve(d);
    const IMAGE_EXT_SET = new Set(['.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp', '.avif']);
    const COVER_BASE_SET = new Set(['cover', 'folder', 'front', 'thumbnail', 'thumb']);
    try {
      if (!fs.existsSync(root)) return { ok: false, error: 'Không tìm thấy thư mục.' };
      const stack = [root];
      let fallbackImagePath = '';
      while (stack.length) {
        const cur = stack.pop();
        let entries = [];
        try {
          entries = fs.readdirSync(cur, { withFileTypes: true });
        } catch {
          continue;
        }
        entries.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: 'base' }));
        for (const ent of entries) {
          const full = path.join(cur, ent.name);
          if (ent.isDirectory()) {
            stack.push(full);
            continue;
          }
          if (!ent.isFile()) continue;
          const ext = path.extname(ent.name).toLowerCase();
          if (IMAGE_EXT_SET.has(ext)) {
            const baseName = path.basename(ent.name, ext).toLowerCase().trim();
            if (COVER_BASE_SET.has(baseName)) {
              return { ok: true, path: full };
            }
            if (!fallbackImagePath) {
              fallbackImagePath = full;
            }
          }
        }
      }
      if (fallbackImagePath) {
        return { ok: true, path: fallbackImagePath };
      }
      return { ok: false, error: 'Không tìm thấy file ảnh.' };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });
  ipcMain.handle('manga:loadCbzFromAbsolutePath', async (_event, { absoluteCbzPath }) => {
    const p = String(absoluteCbzPath || '').trim();
    if (!p) {
      return { ok: false, error: 'Thiếu đường dẫn file CBZ.' };
    }
    return runLoadCbzFromFile(p);
  });
  ipcMain.handle('manga:pickAndLoadCbz', async () => {
    const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
      filters: [{ name: 'Comic CBZ', extensions: ['cbz'] }],
      properties: ['openFile'],
    });
    if (canceled || !filePaths?.length) {
      return { ok: false, cancelled: true };
    }
    return runLoadCbzFromFile(filePaths[0]);
  });
  ipcMain.handle('manga:releaseCbzTempDir', async (_event, { dir }) => {
    const d = String(dir || '').trim();
    // CBZ/PDF session: chỉ cần đóng handle (yauzl / pdfjs), không có file rác.
    {
      const cbzSession = require('./lib/services/cbzSessionService');
      if (cbzSession.isSessionUri(d)) {
        const sid = cbzSession.sessionIdFromUri(d);
        cbzSession.closeSession(sid);
        if (lastCbzSessionId === sid) lastCbzSessionId = null;
        return { ok: true };
      }
      const pdfSession = require('./lib/services/pdfSessionService');
      if (pdfSession.isSessionUri(d)) {
        const sid = pdfSession.sessionIdFromUri(d);
        pdfSession.closeSession(sid);
        if (lastPdfSessionId === sid) lastPdfSessionId = null;
        return { ok: true };
      }
    }
    if (!d || !isAllowedCbzTempPath(d)) {
      return { ok: false, error: 'Đường dẫn không hợp lệ.' };
    }
    const resolved = path.resolve(d);
    try {
      if (fs.existsSync(resolved)) {
        await shell.trashItem(resolved);
      }
      if (lastCbzTempExtractDir === resolved) {
        lastCbzTempExtractDir = null;
      }
      return { ok: true };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });
  try {
    ipcMain.removeHandler('manga:pickAndLoadArchive');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:loadArchiveFromAbsolutePath');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('manga:listArchivesInDirectory');
  } catch {
    /* */
  }
  ipcMain.handle('manga:pickAndLoadArchive', async () => {
    const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
      filters: [{ name: 'Comic / eBook', extensions: ['cbz', 'zip', 'cbr', 'rar', 'pdf', 'epub', 'mobi', 'azw', 'azw3'] }],
      properties: ['openFile'],
    });
    if (canceled || !filePaths?.length) {
      return { ok: false, cancelled: true };
    }
    return runLoadArchiveFromFile(filePaths[0]);
  });
  ipcMain.handle('manga:loadArchiveFromAbsolutePath', async (_event, { absolutePath }) => {
    const p = String(absolutePath || '').trim();
    if (!p) {
      return { ok: false, error: 'Thiếu đường dẫn file.' };
    }
    return runLoadArchiveFromFile(p);
  });
  ipcMain.handle('manga:listArchivesInDirectory', async (_event, { dir }) => {
    try {
      return await listArchivesInDirectory(dir);
    } catch (e) {
      return { ok: false, error: String(e?.message || e), files: [] };
    }
  });
}

/** Đăng ký 6 IPC channels cho text ebook reader (EPUB + PDF). */
function registerEbookIpc() {
  try {
    ipcMain.removeHandler('ebook:detectContentType');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('ebook:loadTextEpub');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('ebook:readSpineItem');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('ebook:loadTextPdf');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('ebook:readPdfPage');
  } catch {
    /* */
  }
  try {
    ipcMain.removeHandler('ebook:releaseEbook');
  } catch {
    /* */
  }

  ipcMain.handle('ebook:detectContentType', async (_event, { absolutePath }) => {
    const p = String(absolutePath || '').trim();
    if (!p) return { ok: false, error: 'Thiếu đường dẫn file.' };
    try {
      return await detectEbookContentType(p);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('ebook:loadTextEpub', async (_event, { absolutePath }) => {
    const p = String(absolutePath || '').trim();
    if (!p) return { ok: false, error: 'Thiếu đường dẫn file.' };
    try {
      const result = await loadTextEpubFromFilePath(p, { tempRoot: getCbzTempRoot() });
      if (result.ok && result.extractDir) {
        ebookSessionCache.set(p, result.extractDir);
      }
      return result;
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('ebook:readSpineItem', async (_event, { absolutePath, spineItemHref }) => {
    const p = String(absolutePath || '').trim();
    const href = String(spineItemHref || '').trim();
    if (!p || !href) return { ok: false, error: 'Thiếu đường dẫn hoặc href.' };
    const extractDir = ebookSessionCache.get(p);
    if (!extractDir) return { ok: false, error: 'Ebook chưa được load. Hãy gọi ebook:loadTextEpub trước.' };
    try {
      return await readSpineItem(extractDir, href);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('ebook:loadTextPdf', async (_event, { absolutePath }) => {
    const p = String(absolutePath || '').trim();
    if (!p) return { ok: false, error: 'Thiếu đường dẫn file.' };
    try {
      return await loadTextPdfFromFilePath(p);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('ebook:readPdfPage', async (_event, { absolutePath, pageIndex }) => {
    const p = String(absolutePath || '').trim();
    if (!p) return { ok: false, error: 'Thiếu đường dẫn file.' };
    try {
      return await readPdfPage(p, pageIndex);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('ebook:releaseEbook', async (_event, { absolutePath }) => {
    const p = String(absolutePath || '').trim();
    if (!p) return { ok: false, error: 'Thiếu đường dẫn file.' };
    const extractDir = ebookSessionCache.get(p);
    ebookSessionCache.delete(p);
    if (extractDir) {
      try {
        if (isAllowedCbzTempPath(extractDir)) {
          if (fs.existsSync(extractDir)) {
            await shell.trashItem(path.resolve(extractDir));
          }
        } else {
          await fs.promises.rm(extractDir, { recursive: true, force: true });
        }
      } catch {
        /* ignore cleanup errors */
      }
    }
    return { ok: true };
  });
}

function registerIpcHandlers() {
  ipcMain.on('manga:abortDownload', () => {
    mangaDownloadAbortRequested = true;
  });

  ipcMain.on('window:minimize', () => mainWindow?.minimize());
  ipcMain.on('window:maximize', () => {
    if (!mainWindow) return;
    if (mainWindow.isMaximized()) {
      mainWindow.unmaximize();
    } else {
      mainWindow.maximize();
    }
  });
  ipcMain.on('window:close', () => mainWindow?.close());

  ipcMain.handle('app:defaultDownloadPath', () => getDefaultMangaSaveDir());

  ipcMain.handle('app:getSavedDownloadPath', () => {
    const dir = readSettings().lastSaveDir;
    return typeof dir === 'string' && dir.trim() ? dir.trim() : null;
  });

  ipcMain.handle('app:setSavedDownloadPath', (_event, dir) => {
    const s = String(dir || '').trim();
    if (s) writeSettings({ lastSaveDir: s });
  });

  ipcMain.handle('app:getChapterFolderSettings', () => getChapterFolderSettings());

  ipcMain.handle('app:setChapterFolderSettings', (_event, partial) => {
    const cur = readSettings();
    const norm = normalizeChapterFolderFormat({
      mode: partial?.mode ?? cur.chapterFolderMode,
      prefix: partial?.prefix ?? cur.chapterFolderPrefix,
      padDigits: partial?.padDigits ?? cur.chapterFolderPadDigits,
      layout: partial?.layout ?? cur.chapterFolderLayout,
    });
    writeSettings({
      chapterFolderMode: norm.mode,
      chapterFolderPrefix: norm.prefix,
      chapterFolderPadDigits: norm.padDigits,
      chapterFolderLayout: norm.layout,
    });
    return norm;
  });

  ipcMain.handle('backup:getAutoBackupPath', () => autoBackupFilePath());

  ipcMain.handle('backup:writeAutoBackup', (_event, jsonText) => {
    try {
      const p = autoBackupFilePath();
      fs.mkdirSync(path.dirname(p), { recursive: true });
      fs.writeFileSync(p, String(jsonText ?? ''), 'utf8');
      return { ok: true, path: p };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  /**
   * Hàng đợi tải nằm ở `<thư mục lưu>/download_queue.json` — KHÔNG dùng chung
   * `download_db.json` vì file đó thuộc về BaseConnectorService (theo dõi từng trang
   * để resume) và sẽ bị ghi đè ở lần tải kế tiếp.
   */
  ipcMain.handle('queue:load', (_event, { baseSaveDir }) => {
    const file = downloadQueueFilePath(baseSaveDir);
    if (!file) return { ok: false, error: 'Thiếu thư mục lưu.', items: [] };
    try {
      if (!fs.existsSync(file)) return { ok: true, items: [] };
      const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
      return { ok: true, items: Array.isArray(parsed?.items) ? parsed.items : [] };
    } catch (e) {
      return { ok: false, error: String(e?.message || e), items: [] };
    }
  });

  ipcMain.handle('queue:save', (_event, { baseSaveDir, items }) => {
    const file = downloadQueueFilePath(baseSaveDir);
    if (!file) return { ok: false, error: 'Thiếu thư mục lưu.' };
    const list = Array.isArray(items) ? items : [];
    try {
      fs.mkdirSync(path.dirname(file), { recursive: true });
      if (!list.length) {
        // Hàng đợi rỗng thì xoá file luôn cho sạch thư mục.
        if (fs.existsSync(file)) fs.unlinkSync(file);
        return { ok: true };
      }
      const payload = { version: 1, savedAt: new Date().toISOString(), items: list };
      fs.writeFileSync(file, JSON.stringify(payload, null, 2), 'utf8');
      return { ok: true };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  // ── Tiến độ đọc (tab Thư viện) → <userData>/read-chapters.json ──────────────
  ipcMain.handle('readProgress:get', (_event, { mangaKey }) => {
    try {
      const entry = readProgressStore.getManga(app.getPath('userData'), mangaKey);
      return { ok: true, entry, filePath: readProgressStore.storePath(app.getPath('userData')) };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('readProgress:set', (_event, payload) => {
    try {
      return readProgressStore.setChapterRead(app.getPath('userData'), payload || {});
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('readProgress:clear', (_event, { mangaKey }) => {
    try {
      return readProgressStore.clearManga(app.getPath('userData'), mangaKey);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('dialog:selectDirectory', async () => {
    const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
      properties: ['openDirectory', 'createDirectory'],
    });
    if (canceled || !filePaths?.length) return null;
    return filePaths[0];
  });

  ipcMain.handle('dialog:selectCbzFiles', async () => {
    const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
      properties: ['openFile', 'multiSelections'],
      filters: [{ name: 'CBZ Files', extensions: ['cbz'] }],
    });
    return canceled ? [] : (filePaths || []);
  });

  ipcMain.handle('duplicate:selectFolders', async () => {
    const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
      properties: ['openDirectory', 'multiSelections'],
    });
    if (canceled || !filePaths?.length) return { ok: true, folders: [] };
    return { ok: true, folders: filePaths };
  });

  ipcMain.handle('duplicate:scan', async (event, payload) => {
    const { scanDuplicateImages } = require('./lib/utils/image/duplicateImageScanner');
    const roots = payload?.roots;
    const recursive = payload?.recursive;
    const maxDepth = payload?.maxDepth;
    try {
      const onProgress = (processed, total, currentFile) => {
        event.sender.send('duplicate:scan-progress', { processed, total, currentFile });
      };
      return await scanDuplicateImages(roots, { recursive, maxDepth }, onProgress);
    } catch (e) {
      return { ok: false, error: String(e?.message || e), buckets: [] };
    }
  });

  ipcMain.handle('duplicate:cancel-scan', async () => {
    const { cancelScan } = require('./lib/utils/image/duplicateImageScanner');
    cancelScan();
    return { ok: true };
  });

  const DUPLICATE_PREVIEW_MAX_BYTES = 15 * 1024 * 1024;

  ipcMain.handle('duplicate:readPreview', async (_event, { filePath }) => {
    const fp = path.resolve(String(filePath || '').trim());
    if (!fs.existsSync(fp)) return { ok: false, error: 'File not found.' };
    const st = fs.statSync(fp);
    if (!st.isFile()) return { ok: false, error: 'Not a file.' };
    if (st.size > DUPLICATE_PREVIEW_MAX_BYTES) {
      return { ok: false, error: 'File too large for preview.' };
    }
    const ext = path.extname(fp).toLowerCase();
    const mime =
      ext === '.png'
        ? 'image/png'
        : ext === '.gif'
          ? 'image/gif'
          : ext === '.webp'
            ? 'image/webp'
            : ext === '.avif'
              ? 'image/avif'
              : 'image/jpeg';
    try {
      const buf = fs.readFileSync(fp);
      const b64 = buf.toString('base64');
      return { ok: true, dataUrl: `data:${mime};base64,${b64}` };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('duplicate:deleteFiles', async (_event, { allowedRoots, paths }) => {
    const { deleteFilesUnderRoots } = require('./lib/utils/image/duplicateImageScanner');
    const roots = Array.isArray(allowedRoots) ? allowedRoots : [];
    const list = Array.isArray(paths) ? paths : [];
    try {
      return { ok: true, ...(await deleteFilesUnderRoots(list, roots)) };
    } catch (e) {
      return { ok: false, error: String(e?.message || e), deleted: [], errors: [] };
    }
  });

  ipcMain.handle('shell:showItemInFolder', async (_event, fullPath) => {
    try {
      shell.showItemInFolder(fullPath);
      return { ok: true };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  /** Mở thư mục truyện (baseSaveDir + tên thư mục đã format giống khi tải). */
  ipcMain.handle('shell:openMangaFolder', async (_event, { baseSaveDir, mangaTitle }) => {
    const base = String(baseSaveDir || '').trim();
    const title = String(mangaTitle || '').trim();
    if (!base || !title) return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.' };
    const dir = resolveMangaDir(base, title);
    try {
      fs.mkdirSync(dir, { recursive: true });
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
    const err = await shell.openPath(dir);
    return err ? { ok: false, error: err } : { ok: true };
  });

  /** Mở thư mục chương (base + manga + tên chương đã format giống khi tải). */
  ipcMain.handle('shell:openChapterFolder', async (_event, { baseSaveDir, mangaTitle, chapterTitle }) => {
    const base = String(baseSaveDir || '').trim();
    const mt = String(mangaTitle || '').trim();
    const ct = String(chapterTitle || '').trim();
    if (!base || !mt || !ct) {
      return { ok: false, error: 'Thiếu đường dẫn, tên truyện hoặc tên chương.' };
    }
    const dir = resolveChapterDir(base, mt, ct, getChapterFolderSettings());
    try {
      fs.mkdirSync(dir, { recursive: true });
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
    const err = await shell.openPath(dir);
    return err ? { ok: false, error: err } : { ok: true };
  });

  ipcMain.handle('app:listConnectors', () => connectors.listConnectors());
  ipcMain.handle('app:testConnector', async (event, { siteId, activeDomain }) => {
    return connectors.testConnector(siteId, activeDomain, (step, status, durationMs) => {
      event.sender.send('app:testConnectorProgress', { siteId, step, status, durationMs });
    });
  });

  // ── JS Plugin Management ───────────────────────────────────────────
  const JsPluginManager = require('./lib/plugins/JsPluginManager');

  ipcMain.handle('plugin:list', () => {
    return JsPluginManager.getInstalledPlugins();
  });

  ipcMain.handle('plugin:importFromFile', async () => {
    return JsPluginManager.importFromFile();
  });

  ipcMain.handle('plugin:importFromUrl', async (_event, { url }) => {
    return JsPluginManager.importFromUrl(url);
  });

  ipcMain.handle('plugin:confirmReplacement', async (_event, { pluginId }) => {
    return JsPluginManager.confirmPendingReplacement(pluginId);
  });

  ipcMain.handle('plugin:enable', async (_event, { pluginId }) => {
    await JsPluginManager.enablePlugin(pluginId);
    return { ok: true };
  });

  ipcMain.handle('plugin:disable', async (_event, { pluginId }) => {
    await JsPluginManager.disablePlugin(pluginId);
    return { ok: true };
  });

  ipcMain.handle('plugin:delete', async (_event, { pluginId }) => {
    await JsPluginManager.deletePlugin(pluginId);
    return { ok: true };
  });

  ipcMain.handle('plugin:update', async (_event, { pluginId, source, sourceUrl }) => {
    return JsPluginManager.updatePlugin(pluginId, source, sourceUrl);
  });

  ipcMain.handle('plugin:exportAll', async () => {
    try {
      const zipPath = await JsPluginManager.exportAllPlugins();
      return { ok: true, zipPath };
    } catch (e) {
      return { ok: false, error: e.message };
    }
  });

  ipcMain.handle('plugin:restoreFromBackup', async (_event, { zipPath }) => {
    try {
      const errors = await JsPluginManager.restoreFromBackup(zipPath);
      return { ok: true, errors };
    } catch (e) {
      return { ok: false, error: e.message };
    }
  });

  // ── Plugin Auto-Generator ──────────────────────────────────────────
  const PluginAutoGenerator = require('./lib/plugins/PluginAutoGenerator');
  const PluginCodeGenerator = require('./lib/plugins/PluginCodeGenerator');

  ipcMain.handle('plugin:analyzeMangaPage', async (_event, { url }) => {
    return PluginAutoGenerator.analyzeMangaPage(url);
  });

  ipcMain.handle('plugin:analyzeChapterPage', async (_event, { chapterUrl, baseUrl }) => {
    return PluginAutoGenerator.analyzeChapterPage(chapterUrl, baseUrl);
  });

  ipcMain.handle('plugin:getSource', async (_event, { pluginId }) => {
    try {
      const source = await JsPluginManager.getPluginSource(pluginId);
      return { ok: true, source };
    } catch (e) {
      return { ok: false, error: e.message };
    }
  });

  ipcMain.handle('plugin:generateSource', async (_event, { siteInfo, detected }) => {
    try {
      const source = PluginCodeGenerator.generate({ siteInfo, detected });
      return { ok: true, source };
    } catch (e) {
      return { ok: false, error: e.message };
    }
  });

  ipcMain.handle('plugin:generateAndInstall', async (_event, { siteInfo, detected, customSource }) => {
    try {
      const source = customSource || PluginCodeGenerator.generate({ siteInfo, detected });

      // Validate generated code
      const PluginValidator = require('./lib/plugins/PluginValidator');
      const validator = new PluginValidator();
      const validation = validator.validate(source);

      if (!validation.isValid) {
        return { ok: false, error: `Validation failed: ${validation.errorMessage}` };
      }

      // Import the generated plugin
      const result = await JsPluginManager._importSource(source);
      if (result.success) {
        return { ok: true, metadata: result.metadata, source };
      } else if (result.requiresConfirmation) {
        // Plugin with same ID exists — auto-confirm replacement
        const confirmResult = await JsPluginManager.confirmPendingReplacement(result.metadata.id);
        return { ok: confirmResult.success, metadata: result.metadata, source, wasReplacement: true };
      } else {
        return { ok: false, error: result.errorMessage };
      }
    } catch (e) {
      return { ok: false, error: e.message };
    }
  });

  // Initialize plugin manager with connector registry
  JsPluginManager.initialize(connectors).catch(err => {
    console.error('[Main] Failed to initialize plugin manager:', err);
  });

  ipcMain.handle('cookie:set', (_event, payload) => {
    const siteId = payload?.siteId;
    const cookieValue = payload?.cookieValue;
    if (typeof siteId !== 'string' || !siteId.trim()) {
      return { ok: false, error: 'siteId phải là string không rỗng.' };
    }
    if (typeof cookieValue !== 'string') {
      return { ok: false, error: 'cookieValue phải là string.' };
    }
    return cookieManager.set(siteId.trim(), cookieValue);
  });

  ipcMain.handle('cookie:delete', (_event, payload) => {
    const siteId = payload?.siteId;
    if (typeof siteId !== 'string' || !siteId.trim()) {
      return { ok: false, error: 'siteId phải là string không rỗng.' };
    }
    return cookieManager.delete(siteId.trim());
  });

  ipcMain.handle('cookie:getStatus', () => {
    return cookieManager.getStatus();
  });

  ipcMain.handle('cookie:setSendEnabled', (_event, payload) => {
    const siteId = payload?.siteId;
    const enabled = payload?.enabled;
    if (typeof siteId !== 'string' || !siteId.trim()) {
      return { ok: false, error: 'siteId phải là string không rỗng.' };
    }
    if (typeof enabled !== 'boolean') {
      return { ok: false, error: 'enabled phải là boolean.' };
    }
    return cookieManager.setCookieSendEnabled(siteId.trim(), enabled);
  });

  ipcMain.handle('cookie:setAuthToken', (_event, payload) => {
    const siteId = payload?.siteId;
    const authToken = payload?.authToken;
    if (typeof siteId !== 'string' || !siteId.trim()) {
      return { ok: false, error: 'siteId phải là string không rỗng.' };
    }
    if (typeof authToken !== 'string') {
      return { ok: false, error: 'authToken phải là string.' };
    }
    return cookieManager.setAuthToken(siteId.trim(), authToken);
  });

  ipcMain.handle('cookie:deleteAuthToken', (_event, payload) => {
    const siteId = payload?.siteId;
    if (typeof siteId !== 'string' || !siteId.trim()) {
      return { ok: false, error: 'siteId phải là string không rỗng.' };
    }
    return cookieManager.deleteAuthToken(siteId.trim());
  });

  ipcMain.handle('cookie:extractCloudflare', async (_event, { targetUrl }) => {
    try {
      const result = await openLoginPopupAndGetCookies(targetUrl);
      const cookies = Array.isArray(result) ? result : result?.cookies || [];
      const loginDetected = Array.isArray(result) ? undefined : Boolean(result?.loginDetected);
      return { ok: true, cookies, loginDetected };
    } catch (error) {
      return { ok: false, error: error.message };
    }
  });

  ipcMain.handle('auth:getSession', async () =>
    googleAuth.getSessionEnriched(app.getPath('userData'))
  );

  ipcMain.handle('auth:loginGoogle', async () => {
    return googleAuth.loginWithGoogle(shell, {
      userDataPath: app.getPath('userData'),
      clearOAuth: false,
    });
  });

  ipcMain.handle('auth:logout', () => googleAuth.logout(app.getPath('userData')));

  ipcMain.handle('sheets:fetchCatalog', async () => {
    return googleAuth.fetchCatalogSheetAsUser(app.getPath('userData'));
  });

  ipcMain.handle('sheets:fetchCatalog2', async () => {
    return googleAuth.fetchCatalog2SheetAsUser(app.getPath('userData'));
  });

  ipcMain.handle('sheets:fetchReviews', async () => {
    return googleAuth.fetchReviewSheetAsUser(app.getPath('userData'));
  });

  ipcMain.handle('shell:openExternal', async (_event, url) => {
    const u = String(url || '').trim();
    if (!/^https?:\/\//i.test(u)) return { ok: false, error: 'Invalid URL' };
    try {
      await shell.openExternal(u);
      return { ok: true };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('app:detectSiteFromUrl', (_event, url) => {
    return connectors.detectSiteIdFromUrl(String(url || '').trim());
  });

  ipcMain.handle('manga:load', async (_event, { site, url, mangadexLanguage, comickLanguage, mangaballLanguage }) => {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    // Get cookie for the site if it requires cookie
    const siteId = site || connectors.detectSiteIdFromUrl(trimmed);
    let cookie = '';
    if (siteId) {
      const connector = connectors.get(siteId);
      if (connector?.requiresCookie) {
        cookie = cookieManager.getEffectiveCookie(siteId);
      }
    }

    return connectors.load(site, trimmed, {
      mangadexLanguage,
      comickLanguage,
      mangaballLanguage,
      cookie,
      sendLog,
    });
  });

  ipcMain.handle('manga:fetchLatestUpdates', async (_event, payload) => {
    const rawIds = payload && payload.siteIds;
    const siteIds = Array.isArray(rawIds)
      ? rawIds.map((x) => String(x || '').trim()).filter(Boolean)
      : [];
    const page = connectors.clampLatestUpdatesListingPage(
      payload && payload.page,
    );
    return connectors.fetchLatestUpdates(siteIds, {
      page,
      latestUpdatesSearch: String(payload?.latestUpdatesSearch || '').trim(),
      searchLimit: payload?.searchLimit,
      mangadexLanguage: payload?.mangadexLanguage,
      minotruyenListingCategory: payload?.minotruyenListingCategory,
      comickLanguage: payload?.comickLanguage,
      mangaballLanguage: payload?.mangaballLanguage,
      getCookieForSite: (sid) => cookieManager.getEffectiveCookie(sid),
    });
  });

  ipcMain.handle('manga:fetchComicvnMoiNhat', async (event, payload) => {
    const comicvn = require('./lib/connectors/comicvn');
    const maxPages = payload && payload.maxPages;
    try {
      return await comicvn.fetchMoiNhatListing({
        maxPages,
        onProgress: (p) => {
          try {
            event.sender.send('manga:comicvnMoiNhatProgress', p);
          } catch {
            /* ignore */
          }
        },
      });
    } catch (e) {
      return {
        ok: false,
        siteId: 'comicvn',
        pagesFetched: 0,
        totalPagesDetected: 1,
        items: [],
        error: String(e?.message || e),
      };
    }
  });

  const bulkScanSessionStore = require('./lib/utils/storage/bulkScanSessionStore');

  ipcMain.handle('bulkScan:getSessions', () => {
    try {
      return { ok: true, sessions: bulkScanSessionStore.readAll(app.getPath('userData')) };
    } catch (e) {
      return { ok: false, sessions: {}, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('bulkScan:saveSession', (_event, payload) => {
    try {
      return bulkScanSessionStore.saveSession(
        app.getPath('userData'),
        payload?.siteId,
        payload?.session || {},
      );
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:fetchBulkScan', async (event, payload) => {
    const siteId = String(payload?.siteId || '').trim();
    const maxPages = payload && payload.maxPages;
    try {
      return await connectors.fetchBulkScan(siteId, {
        maxPages,
        onProgress: (p) => {
          try {
            event.sender.send('manga:bulkScanProgress', { siteId, ...p });
          } catch {
            /* ignore */
          }
        },
      });
    } catch (e) {
      return {
        ok: false,
        siteId,
        pagesFetched: 0,
        totalPagesDetected: 1,
        items: [],
        error: String(e?.message || e),
      };
    }
  });

  ipcMain.handle('manga:fetchMangadexCovers', async (_event, { urlOrId }) => {
    const { fetchCovers } = require('./lib/services/mangadexService');
    const input = String(urlOrId || '').trim();
    if (!input) {
      return { ok: false, error: 'URL hoặc ID truyện trống.' };
    }
    try {
      return await fetchCovers(input);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:downloadMangadexCovers', async (_event, { covers, directory, mangaTitle }) => {
    const fs = require('fs');
    const path = require('path');
    const { downloadImageWithRetry } = require('./lib/utils/connector/connectorDownloadUtils');
    const { resolveMangaDir } = require('./lib/utils/connector/connectorPathUtils');

    if (!Array.isArray(covers) || covers.length === 0) {
      return { ok: false, error: 'No covers to download' };
    }

    if (!directory || !fs.existsSync(directory)) {
      return { ok: false, error: 'Invalid directory' };
    }

    // Create manga directory and _covers subfolder
    const mangaDir = resolveMangaDir(directory, mangaTitle);
    const coversDir = path.join(mangaDir, '_covers');

    try {
      if (!fs.existsSync(mangaDir)) {
        fs.mkdirSync(mangaDir, { recursive: true });
      }
      if (!fs.existsSync(coversDir)) {
        fs.mkdirSync(coversDir, { recursive: true });
      }
    } catch (err) {
      return { ok: false, error: `Failed to create folders: ${err.message}` };
    }

    const results = [];
    const sanitizedTitle = String(mangaTitle || 'manga').replace(/[<>:"/\\|?*]/g, '_');

    for (const cover of covers) {
      try {
        const volumeStr = cover.volume
          ? `vol_${String(cover.volume).padStart(3, '0')}`
          : `cover_${cover.id.slice(0, 8)}`;

        const ext = cover.fileName.split('.').pop() || 'jpg';
        const filename = `${sanitizedTitle}_${volumeStr}.${ext}`;
        const filePath = path.join(coversDir, filename);

        // Use the same download utility as chapter images
        const headers = {
          'Referer': 'https://mangadex.org/',
        };

        const result = await downloadImageWithRetry(cover.urlOriginal, filePath, headers, 3);

        if (!result.ok) {
          throw new Error(result.error || 'Download failed');
        }

        results.push({ id: cover.id, ok: true, filePath });
      } catch (err) {
        results.push({ id: cover.id, ok: false, error: err.message });
      }
    }

    const successCount = results.filter(r => r.ok).length;
    const errorCount = results.filter(r => !r.ok).length;

    return {
      ok: true,
      successCount,
      errorCount,
      results,
      coversFolder: coversDir,
    };
  });

  ipcMain.handle('manga:loadOfflineFromDisk', (_event, { baseSaveDir, mangaTitle }) => {
    const { loadOfflineMangaFromDisk } = require('./lib/loaders/loadOfflineMangaFromDisk');
    const base = String(baseSaveDir || '').trim();
    const mt = String(mangaTitle || '').trim();
    if (!base || !mt) {
      return { ok: false, error: 'Thiếu thư mục lưu hoặc tên truyện.' };
    }
    try {
      return loadOfflineMangaFromDisk(base, mt);
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:fetchRemoteImageAsDataUrl', async (_event, imageUrl) => {
    try {
      return await fetchRemoteImageAsDataUrl(imageUrl);
    } catch {
      return null;
    }
  });

  ipcMain.handle(
    'manga:listChapterImageFiles',
    async (_event, { baseSaveDir, mangaTitle, chapterTitle, folderBasename, offlineMangaDirAbsolute }) => {
      // CBZ session: ảnh sống trong yauzl, không có thư mục thật trên đĩa.
      {
        const cbzSession = require('./lib/services/cbzSessionService');
        if (cbzSession.isSessionUri(offlineMangaDirAbsolute)) {
          const sid = cbzSession.sessionIdFromUri(offlineMangaDirAbsolute);
          const fb = String(folderBasename || '').trim();
          if (!fb) {
            return { ok: false, error: 'Thiếu thư mục chương.', files: [] };
          }
          return cbzSession.listChapterFiles(sid, fb);
        }
        const pdfSession = require('./lib/services/pdfSessionService');
        if (pdfSession.isSessionUri(offlineMangaDirAbsolute)) {
          const sid = pdfSession.sessionIdFromUri(offlineMangaDirAbsolute);
          const fb = String(folderBasename || '').trim();
          if (!fb) {
            return { ok: false, error: 'Thiếu thư mục chương.', files: [] };
          }
          return pdfSession.listChapterFiles(sid, fb);
        }
      }
      const ct = String(chapterTitle || '').trim();
      const fb = String(folderBasename || '').trim();
      const mangaRoot = resolveMangaRootForRead(baseSaveDir, mangaTitle, offlineMangaDirAbsolute);
      if (!mangaRoot || !ct) {
        return { ok: false, error: 'Thiếu đường dẫn hoặc tên.', files: [] };
      }
      const cf = getChapterFolderSettings();
      let chapterDir;
      let listOptions = {};
      if (fb) {
        const safe = path.basename(fb);
        if (!safe || safe === '.' || safe === '..') {
          return { ok: false, error: 'Tên thư mục chương không hợp lệ.', files: [] };
        }
        chapterDir = path.join(mangaRoot, safe);
      } else if (isFlatChapterLayout(cf)) {
        chapterDir = mangaRoot;
        listOptions = { namePrefix: getFlatChapterImageNamePrefix(ct, cf) };
      } else {
        const base = String(baseSaveDir || '').trim();
        const mt = String(mangaTitle || '').trim();
        if (String(offlineMangaDirAbsolute || '').trim()) {
          chapterDir = path.join(mangaRoot, formatChapterFolderName(ct, cf));
        } else {
          chapterDir = resolveChapterDir(base, mt, ct, cf);
        }
      }
      const { listChapterImageFiles } = require('./lib/utils/local-library/listChapterImageFiles');
      let list_result = listChapterImageFiles(chapterDir, listOptions);
      if (list_result.ok && Array.isArray(list_result.files) && list_result.files.length === 0) {
        const { ensureChapterPdfRenderedAsPngPages } = require('./lib/utils/local-library/ensureChapterPdfRenderedAsPngPages');
        const ensured = await ensureChapterPdfRenderedAsPngPages(chapterDir);
        if (!ensured.ok) {
          return { ok: false, error: ensured.error || 'Không render được PDF chương.', files: [] };
        }
        list_result = listChapterImageFiles(chapterDir, listOptions);
      }
      return list_result;
    }
  );

  ipcMain.handle('manga:filterChaptersWithLocalImages', (_event, { baseSaveDir, mangaTitle, chapters, absoluteMangaDir }) => {
    // CBZ session: mọi chương đã được index sẵn → trả về toàn bộ có
    // folderBasename trùng với session, không cần đụng disk.
    {
      const cbzSession = require('./lib/services/cbzSessionService');
      if (cbzSession.isSessionUri(absoluteMangaDir)) {
        const sid = cbzSession.sessionIdFromUri(absoluteMangaDir);
        const session = cbzSession.getSession(sid);
        if (!session) return { ok: false, error: 'Phiên CBZ đã đóng.', chapters: [] };
        const items = Array.isArray(chapters) ? chapters : [];
        const keep = items.filter((c) =>
          session.chaptersMap.has(String(c?.folderBasename || '').trim()),
        );
        return { ok: true, chapters: keep };
      }
      // PDF session: chỉ có duy nhất 1 chương ảo `_pdf_pages`.
      const pdfSession = require('./lib/services/pdfSessionService');
      if (pdfSession.isSessionUri(absoluteMangaDir)) {
        const sid = pdfSession.sessionIdFromUri(absoluteMangaDir);
        const session = pdfSession.getSession(sid);
        if (!session) return { ok: false, error: 'Phiên PDF đã đóng.', chapters: [] };
        const items = Array.isArray(chapters) ? chapters : [];
        const keep = items.filter(
          (c) => String(c?.folderBasename || '').trim() === pdfSession.PDF_PAGES_FOLDER,
        );
        return { ok: true, chapters: keep };
      }
    }
    const { filterChaptersWithLocalImages, filterChaptersWithLocalImagesAbsolute } = require('./lib/utils/local-library/filterChaptersWithLocalImages');
    // Ưu tiên absoluteMangaDir (khi mở manga từ offline folder)
    const absDir = String(absoluteMangaDir || '').trim();
    if (absDir) {
      try {
        const list = filterChaptersWithLocalImagesAbsolute(absDir, chapters);
        return { ok: true, chapters: list };
      } catch (e) {
        return { ok: false, error: String(e?.message || e), chapters: [] };
      }
    }
    const base = String(baseSaveDir || '').trim();
    const mt = String(mangaTitle || '').trim();
    if (!base || !mt) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.', chapters: [] };
    }
    try {
      const list = filterChaptersWithLocalImages(base, mt, chapters, getChapterFolderSettings());
      return { ok: true, chapters: list };
    } catch (e) {
      return { ok: false, error: String(e?.message || e), chapters: [] };
    }
  });

  ipcMain.handle('manga:checkChapterSubfolders', async (_event, payload) => {
    const { checkChaptersWithSubfolderImages } = require('./lib/utils/archive/exportCbz');
    const base = String(payload?.baseSaveDir || '').trim();
    const mt = String(payload?.mangaTitle || '').trim();
    const chapters = Array.isArray(payload?.chapters) ? payload.chapters : [];
    if (!base || !mt) return { ok: false, affected: [] };
    try {
      const affected = checkChaptersWithSubfolderImages(base, mt, chapters, getChapterFolderSettings());
      return { ok: true, affected };
    } catch (e) {
      return { ok: false, affected: [], error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:estimateCbzSizeSplit', async (_event, payload) => {
    const { estimateSizeSplitCbzExport } = require('./lib/utils/archive/exportCbz');
    const base = String(payload?.baseSaveDir || '').trim();
    const mt = String(payload?.mangaTitle || '').trim();
    const chapters = Array.isArray(payload?.chapters) ? payload.chapters : [];
    const absoluteMangaDir = String(payload?.absoluteMangaDir || '').trim();
    if (!absoluteMangaDir && (!base || !mt)) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.' };
    }
    const normalized = chapters
      .map((c) => ({
        title: String(c?.title || '').trim(),
        ...(c?.folderBasename ? { folderBasename: String(c.folderBasename).trim() } : {}),
      }))
      .filter((c) => c.title);
    if (!normalized.length) {
      return { ok: false, error: 'Chưa chọn chương nào.' };
    }
    const mb = Number(payload?.maxMbPerFile);
    const mbClamped = Number.isFinite(mb) ? Math.min(4096, Math.max(1, mb)) : 200;
    const maxBytes = Math.floor(mbClamped * 1024 * 1024);
    try {
      const estimate = estimateSizeSplitCbzExport({
        baseSaveDir: base,
        mangaTitle: mt,
        chapters: normalized,
        maxBytes,
        chapterFolderFormat: getChapterFolderSettings(),
        flattenSubfolders: Boolean(payload?.flattenSubfolders),
        absoluteMangaDir,
      });
      return estimate;
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:exportCbz', async (_event, payload) => {
    const { exportChaptersToCbz } = require('./lib/utils/archive/exportCbz');
    const base = String(payload?.baseSaveDir || '').trim();
    const mt = String(payload?.mangaTitle || '').trim();
    const mode = payload?.mode;
    const chapters = Array.isArray(payload?.chapters) ? payload.chapters : [];
    const absoluteMangaDir = String(payload?.absoluteMangaDir || '').trim();
    const rotateDoublePage = Boolean(payload?.rotateDoublePage);
    const rotateThreshold = payload?.rotateThreshold || 1.2;

    if (!absoluteMangaDir && (!base || !mt)) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.' };
    }
    if (mode !== 'sizeSplit' && mode !== 'singleVolume') {
      return { ok: false, error: 'Chế độ xuất không hợp lệ.' };
    }
    // Giữ folderBasename khi có (offline folder), chỉ cần title để đóng gói
    const normalized = chapters
      .map((c) => ({
        title: String(c?.title || '').trim(),
        ...(c?.folderBasename ? { folderBasename: String(c.folderBasename).trim() } : {}),
      }))
      .filter((c) => c.title);
    if (!normalized.length) {
      return { ok: false, error: 'Chưa chọn chương nào.' };
    }

    let outputDir;
    let outputFile;
    let maxBytes;
    // outputBaseName: user-supplied custom file name (without .cbz)
    const outputBaseName = payload?.outputBaseName ? String(payload.outputBaseName).trim() : '';
    // Effective title for naming: use outputBaseName if provided, else mangaTitle
    const effectiveName = outputBaseName || mt;

    if (mode === 'sizeSplit') {
      const mb = Number(payload?.maxMbPerFile);
      const mbClamped = Number.isFinite(mb) ? Math.min(4096, Math.max(1, mb)) : 200;
      maxBytes = Math.floor(mbClamped * 1024 * 1024);
      if (payload?.outputDir) {
        outputDir = String(payload.outputDir).trim();
      } else if (payload?.skipDialog) {
        outputDir = absoluteMangaDir || base;
      } else {
        const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
          properties: ['openDirectory', 'createDirectory'],
        });
        if (canceled || !filePaths?.length) {
          return { ok: false, cancelled: true };
        }
        outputDir = filePaths[0];
      }
    } else {
      if (payload?.outputFile) {
        outputFile = String(payload.outputFile).trim();
        if (!outputFile.toLowerCase().endsWith('.cbz')) outputFile += '.cbz';
      } else if (payload?.outputDir) {
        outputFile = path.join(
          String(payload.outputDir).trim(),
          `${formatFolderName(effectiveName) || 'manga'}.cbz`
        );
      } else if (payload?.skipDialog) {
        const fallbackDir = absoluteMangaDir ? path.dirname(absoluteMangaDir) : base;
        outputFile = path.join(fallbackDir, `${formatFolderName(effectiveName) || 'manga'}.cbz`);
      } else {
        const defaultName = `${formatFolderName(effectiveName) || 'manga'}.cbz`;
        const { canceled, filePath } = await dialog.showSaveDialog(mainWindow, {
          defaultPath: defaultName,
          filters: [{ name: 'Comic CBZ', extensions: ['cbz'] }],
        });
        if (canceled || !filePath) {
          return { ok: false, cancelled: true };
        }
        outputFile = filePath.trim();
        if (!outputFile.toLowerCase().endsWith('.cbz')) {
          outputFile += '.cbz';
        }
      }
    }

    const sendProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:exportCbzProgress', p);
      }
    };

    const materialized = await materializeIfSession(absoluteMangaDir, normalized);
    if (!materialized.ok) return { ok: false, error: materialized.error };
    const effectiveMangaDir = materialized.materialized ? materialized.dir : absoluteMangaDir;

    try {
      const exportOpts = {
        mode,
        baseSaveDir: base,
        mangaTitle: effectiveName,
        chapters: normalized,
        outputDir,
        outputFile,
        chapterFolderFormat: getChapterFolderSettings(),
        flattenSubfolders: Boolean(payload?.flattenSubfolders),
        rotateDoublePage,
        rotateThreshold,
        onProgress: sendProgress,
        ...(effectiveMangaDir ? { absoluteMangaDir: effectiveMangaDir } : {}),
      };
      if (mode === 'sizeSplit') {
        exportOpts.maxBytes = maxBytes;
      }
      const outputFiles = await exportChaptersToCbz(exportOpts);
      return { ok: true, outputFiles };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    } finally {
      await materialized.cleanup();
    }
  });

  ipcMain.handle('manga:scanImageFolder', async (_event, payload) => {
    try {
      const { scanImageFolder } = require('./lib/utils/image/convertFolderImages');
      return await scanImageFolder({
        sourceDir: payload?.sourceDir,
        includeSubfolders: Boolean(payload?.includeSubfolders),
        targetFormat: payload?.targetFormat || 'png',
      });
    } catch (e) {
      return { ok: false, error: String(e?.message || e), images: [], skipped: [] };
    }
  });

  ipcMain.handle('manga:cancelConvertImages', async () => {
    const { requestCancelConvertFolderImages } = require('./lib/utils/image/convertFolderImages');
    requestCancelConvertFolderImages();
    return { ok: true };
  });

  ipcMain.handle('manga:convertImages', async (_event, payload) => {
    const {
      convertFolderImages,
      resetConvertFolderImagesCancel,
    } = require('./lib/utils/image/convertFolderImages');
    resetConvertFolderImagesCancel();

    const sendProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:convertImagesProgress', p);
      }
    };

    try {
      return await convertFolderImages({
        sourceDir: payload?.sourceDir,
        outputDir: payload?.outputDir,
        sameAsSource: Boolean(payload?.sameAsSource),
        targetFormat: payload?.targetFormat,
        includeSubfolders: Boolean(payload?.includeSubfolders),
        moveOriginalsToTrash: Boolean(payload?.moveOriginalsToTrash),
        onProgress: sendProgress,
        trashItem: async (filePath) => {
          await shell.trashItem(path.resolve(filePath));
        },
      });
    } catch (e) {
      const msg = String(e?.message || e);
      const safe = /sharp|Cannot find module/i.test(msg)
        ? 'Image conversion failed (native image module unavailable). Reinstall the app or run ensure:win-native for Windows builds.'
        : msg;
      return {
        ok: false,
        error: safe,
        converted: 0,
        skipped: 0,
        failed: 0,
        cancelled: false,
        errors: [],
        warnings: [],
      };
    }
  });

  ipcMain.handle('manga:renameScan', async (_event, payload) => {
    try {
      const { scanRenameTree } = require('./lib/utils/rename');
      return scanRenameTree({
        rootDir: payload?.rootDir,
        includeFolders: payload?.includeFolders !== false,
        includeFiles: payload?.includeFiles !== false,
      });
    } catch (e) {
      return { ok: false, error: String(e?.message || e), entries: [] };
    }
  });

  ipcMain.handle('manga:renamePreview', async (_event, payload) => {
    try {
      const { scanRenameTree, buildRenamePlan } = require('./lib/utils/rename');
      const scan_result = scanRenameTree({
        rootDir: payload?.rootDir,
        includeFolders: payload?.includeFolders !== false,
        // Cleanup (.DS_Store) always needs files even if UI folders-only is on
        includeFiles:
          payload?.category === 'cleanup'
            ? true
            : payload?.includeFiles !== false,
      });
      if (!scan_result.ok) {
        return {
          ok: false,
          error: scan_result.error || 'Scan failed',
          ops: [],
          unchangedCount: 0,
          blocked: [],
        };
      }
      return buildRenamePlan({
        entries: scan_result.entries,
        category: payload?.category,
        action: payload?.action,
        params: payload?.params || {},
      });
    } catch (e) {
      return {
        ok: false,
        error: String(e?.message || e),
        ops: [],
        unchangedCount: 0,
        blocked: [],
      };
    }
  });

  ipcMain.handle('manga:cancelRename', async () => {
    const { requestCancelRename } = require('./lib/utils/rename');
    requestCancelRename();
    return { ok: true };
  });

  ipcMain.handle('manga:renameApply', async (_event, payload) => {
    const {
      applyRenamePlan,
      resetRenameCancel,
    } = require('./lib/utils/rename');
    resetRenameCancel();

    const send_progress = (progress_payload) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:renameProgress', progress_payload);
      }
    };

    try {
      const raw_ops = Array.isArray(payload?.ops) ? payload.ops : [];
      const valid_ops = raw_ops.filter((op_value) => {
        if (!op_value || typeof op_value.fromAbs !== 'string') return false;
        if (!fs.existsSync(op_value.fromAbs)) return false;
        if (op_value.opType === 'delete') return true;
        return typeof op_value.toAbs === 'string';
      });
      return await applyRenamePlan({
        ops: valid_ops,
        onProgress: send_progress,
        trashItem: async (file_path) => {
          await shell.trashItem(path.resolve(file_path));
        },
      });
    } catch (e) {
      return {
        ok: false,
        error: String(e?.message || e),
        renamed: 0,
        cancelled: false,
        undoOps: [],
      };
    }
  });

  ipcMain.handle('manga:renameUndo', async (_event, payload) => {
    const {
      applyUndoOps,
      resetRenameCancel,
    } = require('./lib/utils/rename');
    resetRenameCancel();

    const send_progress = (progress_payload) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:renameProgress', progress_payload);
      }
    };

    try {
      return await applyUndoOps({
        undoOps: Array.isArray(payload?.undoOps) ? payload.undoOps : [],
        onProgress: send_progress,
      });
    } catch (e) {
      return {
        ok: false,
        error: String(e?.message || e),
        renamed: 0,
        cancelled: false,
        undoOps: [],
      };
    }
  });

  ipcMain.handle('manga:combineCbz', async (_event, payload) => {
    const { combineCbz } = require('./lib/utils/archive/combineCbz');
    const inputFiles = payload?.inputFiles;

    // Validate inputFiles: must be array with ≥ 2 non-empty strings
    if (
      !Array.isArray(inputFiles) ||
      inputFiles.length < 2 ||
      !inputFiles.every((f) => typeof f === 'string' && f.trim().length > 0)
    ) {
      return { ok: false, error: 'Cần ít nhất 2 file CBZ để nối.' };
    }

    const outputDir = payload?.outputDir
      ? String(payload.outputDir).trim()
      : path.dirname(inputFiles[0]);
    const outputFileName = payload?.outputFileName ? String(payload.outputFileName).trim() : undefined;

    const onProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:combineCbzProgress', p);
      }
    };

    try {
      return await combineCbz({ inputFiles, outputDir, outputFileName, onProgress });
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:splitCbz', async (_event, payload) => {
    const { splitCbz } = require('./lib/utils/archive/splitCbz');
    const inputFile = String(payload?.inputFile || '').trim();

    // Validate inputFile: must be non-empty string
    if (!inputFile) {
      return { ok: false, error: 'Thiếu đường dẫn file CBZ nguồn.' };
    }

    // Clamp maxMbPerFile to [1, 4096]
    const mb = Number(payload?.maxMbPerFile);
    const maxMbPerFile = Number.isFinite(mb) ? Math.min(4096, Math.max(1, mb)) : 200;
    const maxBytes = Math.floor(maxMbPerFile * 1024 * 1024);

    const outputDir = payload?.outputDir
      ? String(payload.outputDir).trim()
      : path.dirname(inputFile);

    const onProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:splitCbzProgress', p);
      }
    };

    try {
      const outputBaseName = payload?.outputBaseName ? String(payload.outputBaseName).trim() : '';
      return await splitCbz({ inputFile, outputDir, maxBytes, onProgress, ...(outputBaseName ? { outputBaseName } : {}) });
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('manga:exportpdf', async (_event, payload) => {
    const { exportChaptersToPdf } = require('./lib/utils/ebook/exportPdf');
    const base = String(payload?.baseSaveDir || '').trim();
    const mt = String(payload?.mangaTitle || '').trim();
    const mode = payload?.mode;
    const chapters = Array.isArray(payload?.chapters) ? payload.chapters : [];
    const absoluteMangaDir = String(payload?.absoluteMangaDir || '').trim();
    const rotateDoublePage = Boolean(payload?.rotateDoublePage);
    const rotateThreshold = payload?.rotateThreshold || 1.4;
    const pdfSeamless = Boolean(payload?.pdfSeamless);
    const openFolderAfter = Boolean(payload?.openFolderAfter);

    // Validate base path or absolute path
    if (!absoluteMangaDir && (!base || !mt)) {
      return { ok: false, error: 'Thiếu đường dẫn hoặc tên truyện.' };
    }

    // Validate mode
    if (mode !== 'sizeSplit' && mode !== 'singleVolume' && mode !== 'chapterSplit') {
      return { ok: false, error: 'Chế độ xuất không hợp lệ.' };
    }

    // Normalize chapters
    const normalized = chapters
      .map((c) => ({
        title: String(c?.title || '').trim(),
        ...(c?.folderBasename ? { folderBasename: String(c.folderBasename).trim() } : {}),
      }))
      .filter((c) => c.title);
    if (!normalized.length) {
      return { ok: false, error: 'Chưa chọn chương nào.' };
    }

    let outputDir;
    let outputFile;
    let maxBytes;
    const outputBaseName = payload?.outputBaseName ? String(payload.outputBaseName).trim() : '';
    const effectiveName = outputBaseName || mt;

    // Determine output paths based on mode
    if (mode === 'sizeSplit' || mode === 'chapterSplit') {
      const mb = Number(payload?.maxMbPerFile);
      const mbClamped = Number.isFinite(mb) ? Math.min(4096, Math.max(1, mb)) : 200;
      maxBytes = Math.floor(mbClamped * 1024 * 1024);

      if (payload?.outputDir) {
        outputDir = String(payload.outputDir).trim();
      } else if (payload?.skipDialog) {
        outputDir = absoluteMangaDir || base;
      } else {
        const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
          properties: ['openDirectory', 'createDirectory'],
        });
        if (canceled || !filePaths?.length) {
          return { ok: false, cancelled: true };
        }
        outputDir = filePaths[0];
      }
    } else {
      // Single volume — cần file path (không có extension)
      if (payload?.outputFile) {
        outputFile = String(payload.outputFile).trim();
      } else if (payload?.outputDir) {
        const dir = String(payload.outputDir).trim();
        outputFile = path.join(dir, `${formatFolderName(effectiveName) || 'manga'}.pdf`);
      } else if (payload?.skipDialog) {
        const fallbackDir = absoluteMangaDir
          ? path.dirname(absoluteMangaDir)   // parent của thư mục manga, không phải bản thân nó
          : (base || path.join(require('os').homedir(), 'Downloads'));
        outputFile = path.join(fallbackDir, `${formatFolderName(effectiveName) || 'manga'}.pdf`);
      } else {
        const baseName = formatFolderName(effectiveName) || 'manga';
        const { canceled, filePath } = await dialog.showSaveDialog(mainWindow, {
          defaultPath: `${baseName}.pdf`,
          filters: [{ name: 'PDF', extensions: ['pdf'] }],
        });
        if (canceled || !filePath) {
          return { ok: false, cancelled: true };
        }
        outputFile = filePath.trim().replace(/\.pdf$/i, '');
      }
    }

    const sendProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:exportPdfEpubProgress', p);
      }
    };

    const materialized = await materializeIfSession(absoluteMangaDir, normalized);
    if (!materialized.ok) return { ok: false, error: materialized.error };
    const effectiveMangaDir = materialized.materialized ? materialized.dir : absoluteMangaDir;

    try {
      const exportOpts = {
        mode,
        baseSaveDir: base,
        mangaTitle: effectiveName,
        chapters: normalized,
        outputDir,
        outputFile,
        chapterFolderFormat: getChapterFolderSettings(),
        flattenSubfolders: Boolean(payload?.flattenSubfolders),
        rotateDoublePage,
        rotateThreshold,
        pdfSeamless,
        onProgress: sendProgress,
        ...(effectiveMangaDir ? { absoluteMangaDir: effectiveMangaDir } : {}),
      };
      if (mode === 'sizeSplit') {
        exportOpts.maxBytes = maxBytes;
      }

      const outputFiles = await exportChaptersToPdf(exportOpts);

      if (openFolderAfter && outputFiles.length > 0) {
        const folderToOpen = outputDir || path.dirname(outputFiles[0]);
        await shell.openPath(folderToOpen);
      }

      return { ok: true, outputFiles };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    } finally {
      await materialized.cleanup();
    }
  });

  ipcMain.handle('manga:exportPdfFromDir', async (_event, payload) => {
    const { exportChaptersToPdf } = require('./lib/utils/ebook/exportPdf');

    const mangaDir = String(payload?.mangaDir || '').trim();
    if (!mangaDir) return { ok: false, error: 'Thiếu đường dẫn thư mục.' };
    // Trình export theo thư mục cần file thật trên đĩa. Người dùng nên dùng
    // "Export PDF" trong reader (đi qua manga:exportpdf — đã hỗ trợ session).
    {
      const cbzSession = require('./lib/services/cbzSessionService');
      const pdfSession = require('./lib/services/pdfSessionService');
      if (cbzSession.isSessionUri(mangaDir) || pdfSession.isSessionUri(mangaDir)) {
        return {
          ok: false,
          error: 'Để xuất từ file đang đọc, dùng nút Export trong reader.',
        };
      }
    }

    const mode = payload?.mode;
    if (!['singleVolume', 'sizeSplit', 'chapterSplit'].includes(mode)) {
      return { ok: false, error: 'Chế độ xuất không hợp lệ.' };
    }

    const chapters = Array.isArray(payload?.chapters) ? payload.chapters : [];
    const normalized = chapters
      .map((c) => ({ title: String(c?.title || '').trim() }))
      .filter((c) => c.title);
    if (!normalized.length) return { ok: false, error: 'Chưa chọn chương nào.' };

    // Parse mangaDir → baseSaveDir + mangaTitle
    const sep = mangaDir.includes('/') ? '/' : '\\';
    const parts = mangaDir.replace(/[\/\\]+$/, '').split(sep);
    const mangaTitle = parts[parts.length - 1];

    const outputBaseName = payload?.outputBaseName ? String(payload.outputBaseName).trim() : '';
    const effectiveName = outputBaseName || mangaTitle;

    const rotateDoublePage = Boolean(payload?.rotateDoublePage);
    const pdfSeamless = Boolean(payload?.pdfSeamless);

    let outputDir;
    let outputFile;
    let maxBytes;

    if (mode === 'sizeSplit' || mode === 'chapterSplit') {
      const mb = Number(payload?.maxMbPerFile);
      const mbClamped = Number.isFinite(mb) ? Math.min(4096, Math.max(1, mb)) : 200;
      maxBytes = Math.floor(mbClamped * 1024 * 1024);
      outputDir = payload?.outputDir
        ? String(payload.outputDir).trim()
        : path.dirname(mangaDir);
    } else {
      // singleVolume
      const dir = payload?.outputDir
        ? String(payload.outputDir).trim()
        : path.dirname(mangaDir);
      outputFile = path.join(dir, `${formatFolderName(effectiveName) || 'manga'}.pdf`);
    }

    const sendProgress = (p) => {
      if (mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('manga:exportPdfFromDirProgress', p);
      }
    };

    try {
      const exportOpts = {
        mode,
        baseSaveDir: path.dirname(mangaDir),
        mangaTitle: effectiveName,
        chapters: normalized,
        outputDir,
        outputFile,
        chapterFolderFormat: getChapterFolderSettings(),
        rotateDoublePage,
        pdfSeamless,
        onProgress: sendProgress,
        absoluteMangaDir: mangaDir,
      };
      if (mode === 'sizeSplit') exportOpts.maxBytes = maxBytes;

      const outputFiles = await exportChaptersToPdf(exportOpts);

      if (payload?.openFolderAfter && outputFiles.length > 0) {
        const folderToOpen = outputDir || path.dirname(outputFiles[0]);
        await shell.openPath(folderToOpen);
      }

      return { ok: true, outputFiles };
    } catch (e) {
      const errorMsg = String(e?.message || e);

      // Check if error is related to sharp/canvas not being available
      if (errorMsg.includes('sharp') || errorMsg.includes('canvas') || errorMsg.includes('Could not load')) {
        const { isSharpAvailable } = require('./lib/utils/core/checkSharp');

        let helpMsg = 'Không thể export PDF: thiếu module sharp hoặc canvas.\n\n';

        if (process.platform === 'win32') {
          helpMsg += 'Trên Windows:\n' +
            '1. App sẽ tự động cài sharp khi khởi động lần đầu\n' +
            '2. Nếu vẫn lỗi, restart app và thử lại\n' +
            '3. Hoặc cài thủ công: mở Command Prompt tại thư mục app, chạy:\n' +
            '   npm install --force sharp\n\n';
        } else {
          helpMsg += 'Cài thủ công: npm install --force sharp\n\n';
        }

        helpMsg += 'Sharp available: ' + (isSharpAvailable() ? 'Yes' : 'No') + '\n';
        helpMsg += 'Platform: ' + process.platform + '\n';
        helpMsg += 'Lỗi chi tiết: ' + errorMsg;

        return {
          ok: false,
          error: helpMsg
        };
      }

      return { ok: false, error: errorMsg };
    }
  });

  ipcMain.handle('shell:openPath', async (_event, targetPath) => {
    const p = String(targetPath || '').trim();
    if (!p) return { ok: false, error: 'Đường dẫn trống.' };
    const err = await shell.openPath(p);
    return err ? { ok: false, error: err } : { ok: true };
  });

  ipcMain.handle('fs:getFileSize', async (_e, filePath) => {
    try {
      const st = fs.statSync(String(filePath || '').trim());
      return { ok: true, size: st.size };
    } catch (e) {
      return { ok: false, size: 0 };
    }
  });

  ipcMain.handle('fs:getFolderSize', async (_event, dir) => {
    if (typeof dir !== 'string' || !dir) {
      return { bytes: 0, files: 0, error: 'invalid-path' };
    }
    try {
      const stat = await fs.promises.stat(dir);
      if (!stat.isDirectory()) {
        return { bytes: 0, files: 0, error: 'not-a-directory' };
      }
    } catch (e) {
      if (e && e.code === 'ENOENT') {
        return { bytes: 0, files: 0, error: 'not-found' };
      }
      return { bytes: 0, files: 0, error: String(e?.message || e) };
    }
    let bytes = 0;
    let files = 0;
    async function walk(current) {
      let entries;
      try {
        entries = await fs.promises.readdir(current, { withFileTypes: true });
      } catch {
        return;
      }
      for (const entry of entries) {
        const p = path.join(current, entry.name);
        try {
          if (entry.isDirectory()) {
            await walk(p);
          } else if (entry.isFile()) {
            const s = await fs.promises.stat(p);
            bytes += s.size;
            files += 1;
          }
        } catch {
          // skip unreadable entries
        }
      }
    }
    await walk(dir);
    return { bytes, files };
  });

  const { getReadCacheSummary, clearReadCache } = require('./lib/utils/cache/readCacheSummary');
  const {
    onlineReadCacheRoot,
    ensureOnlineReadCacheRoot,
  } = require('./lib/utils/cache/onlineReadCache');

  ipcMain.handle('cache:getSummary', async (_event, { hiddenAbsolutePaths } = {}) => {
    try {
      const summary = await getReadCacheSummary({
        hiddenAbsolutePaths,
        tempRoot: getCbzTempRoot(),
        extraRoots: [onlineReadCacheRoot(app.getPath('userData'))],
      });
      return { ok: true, ...summary };
    } catch (e) {
      return { ok: false, bytes: 0, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('cache:clear', async (_event, { hiddenAbsolutePaths } = {}) => {
    try {
      await clearReadCache({
        hiddenAbsolutePaths,
        tempRoot: getCbzTempRoot(),
        extraRoots: [onlineReadCacheRoot(app.getPath('userData'))],
      });
      return { ok: true };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  /**
   * Tab "Đọc online" dùng thư mục này làm `baseSaveDir` khi gọi
   * `manga:downloadChapter` → ảnh nằm trong cache app, không đụng thư mục lưu.
   */
  ipcMain.handle('onlineRead:getCacheDir', () => {
    try {
      return { ok: true, dir: ensureOnlineReadCacheRoot(app.getPath('userData')) };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  // ── Auto-update ──────────────────────────────────────────────────────────
  ipcMain.handle('update:check', async (_event, { versionJsonUrl } = {}) => {
    try {
      const result = await updater.checkForUpdate(versionJsonUrl);
      return { ok: true, ...result };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('update:download', async (_event, { downloadInfo } = {}) => {
    try {
      const filePath = await updater.downloadUpdate(downloadInfo, (progress) => {
        if (mainWindow && !mainWindow.isDestroyed()) {
          mainWindow.webContents.send('update:downloadProgress', progress);
        }
      });
      return { ok: true, filePath };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle('update:install', async (_event, { filePath } = {}) => {
    try {
      const result = await updater.installUpdate(filePath);
      return { ok: true, ...result };
    } catch (e) {
      return { ok: false, error: String(e?.message || e) };
    }
  });

  ipcMain.handle(
    'manga:readLocalChapterImage',
    async (_event, { baseSaveDir, mangaTitle, chapterTitle, fileName, folderBasename, offlineMangaDirAbsolute }) => {
      // CBZ session: decompress entry on-demand, trả base64 như đọc từ disk.
      // PDF session: rasterize trang đó qua pdfjs + napi-rs/canvas.
      {
        const cbzSession = require('./lib/services/cbzSessionService');
        const pdfSession = require('./lib/services/pdfSessionService');
        const sessionMod = cbzSession.isSessionUri(offlineMangaDirAbsolute)
          ? cbzSession
          : pdfSession.isSessionUri(offlineMangaDirAbsolute)
            ? pdfSession
            : null;
        if (sessionMod) {
          const sid = sessionMod.sessionIdFromUri(offlineMangaDirAbsolute);
          const fb = String(folderBasename || '').trim();
          const fn = String(fileName || '').replace(/\\/g, '/').trim();
          if (!fb || !fn || fn.includes('..')) {
            return { ok: false, error: 'Tham số không hợp lệ.' };
          }
          const res = await sessionMod.readEntryBytes(sid, fb, fn);
          if (!res.ok) return { ok: false, error: res.error || 'Không đọc được ảnh.' };
          return { ok: true, dataUrl: `data:${res.mime};base64,${res.buffer.toString('base64')}` };
        }
      }
      const ct = String(chapterTitle || '').trim();
      const normalized = String(fileName || '').replace(/\\/g, '/').trim();
      const fb = String(folderBasename || '').trim();
      const mangaRoot = resolveMangaRootForRead(baseSaveDir, mangaTitle, offlineMangaDirAbsolute);
      if (!mangaRoot || !ct || !normalized) {
        return { ok: false, error: 'Tham số không hợp lệ.' };
      }
      if (normalized.includes('..')) {
        return { ok: false, error: 'Tên file không hợp lệ.' };
      }
      const path_segments = normalized.split('/').filter(Boolean);
      if (path_segments.length === 0 || path_segments.length > 2) {
        return { ok: false, error: 'Tên file không hợp lệ.' };
      }
      const { CHAPTER_PDF_RASTER_SUBDIR } = require('./lib/utils/local-library/listChapterImageFiles');
      if (path_segments.length === 2 && path_segments[0] !== CHAPTER_PDF_RASTER_SUBDIR) {
        return { ok: false, error: 'Tên file không hợp lệ.' };
      }
      const cf = getChapterFolderSettings();
      let chapterDir;
      if (fb) {
        const safe = path.basename(fb);
        if (!safe || safe === '.' || safe === '..') {
          return { ok: false, error: 'Tên thư mục chương không hợp lệ.' };
        }
        chapterDir = path.join(mangaRoot, safe);
      } else if (isFlatChapterLayout(cf)) {
        chapterDir = mangaRoot;
      } else {
        const base = String(baseSaveDir || '').trim();
        const mt = String(mangaTitle || '').trim();
        if (String(offlineMangaDirAbsolute || '').trim()) {
          chapterDir = path.join(mangaRoot, formatChapterFolderName(ct, cf));
        } else {
          chapterDir = resolveChapterDir(base, mt, ct, cf);
        }
      }
      const full = path.normalize(path.join(chapterDir, ...path_segments));
      const resolvedDir = path.resolve(chapterDir);
      const resolvedFile = path.resolve(full);
      const rel = path.relative(resolvedDir, resolvedFile);
      if (rel.startsWith('..') || path.isAbsolute(rel)) {
        return { ok: false, error: 'Đường dẫn không hợp lệ.' };
      }
      if (!fs.existsSync(resolvedFile)) {
        return { ok: false, error: 'Không tìm thấy file.' };
      }
      try {
        const buf = fs.readFileSync(resolvedFile);
        if (!buf.length) return { ok: false, error: 'File rỗng.' };
        const leaf_name = path.basename(resolvedFile);
        const ext = path.extname(leaf_name).toLowerCase();
        const mime =
          ext === '.png'
            ? 'image/png'
            : ext === '.webp'
              ? 'image/webp'
              : ext === '.gif'
                ? 'image/gif'
                : ext === '.avif'
                  ? 'image/avif'
                  : 'image/jpeg';
        return { ok: true, dataUrl: `data:${mime};base64,${buf.toString('base64')}` };
      } catch (e) {
        return { ok: false, error: String(e?.message || e) };
      }
    });

  ipcMain.handle(
    'manga:downloadChapter',
    async (
      _event,
      {
        site,
        mangaTitle,
        mangaUrl,
        chapterUrl,
        chapterTitle,
        baseSaveDir,
        numberOfThreads,
        coverUrl,
        streamRequestId,
        mangadexLanguage,
        comickLanguage,
        mangaballLanguage,
      }
    ) => {
      mangaDownloadAbortRequested = false;
      const onLog = (msg, level) => sendLog(msg, level);
      const onProgress = (payload) => sendDownloadProgress(payload);
      const n = Number(numberOfThreads);
      const threadsClamped = Math.max(1, Math.min(Number.isFinite(n) && n > 0 ? Math.floor(n) : 5, 5));
      const stream_id = typeof streamRequestId === 'string' && streamRequestId.trim() ? streamRequestId.trim() : '';
      const sender = _event?.sender;
      const onChapterTotal =
        stream_id && sender && typeof sender.send === 'function'
          ? (total) =>
            sender.send('manga:streamingChapterEvent', {
              streamRequestId: stream_id,
              type: 'total',
              total,
            })
          : undefined;
      const onPageDownloaded =
        stream_id && sender && typeof sender.send === 'function'
          ? (fileName, pageIndex, total) =>
            sender.send('manga:streamingChapterEvent', {
              streamRequestId: stream_id,
              type: 'page',
              fileName,
              pageIndex,
              total,
            })
          : undefined;
      return connectors.downloadChapter(site, {
        mangaTitle,
        mangaUrl,
        chapterUrl,
        chapterTitle,
        baseSaveDir,
        numberOfThreads: threadsClamped,
        coverUrl,
        chapterFolderFormat: getChapterFolderSettings(),
        mangadexLanguage,
        comickLanguage,
        mangaballLanguage,
        onLog,
        onProgress,
        shouldAbort: () => mangaDownloadAbortRequested,
        ...(onChapterTotal ? { onChapterTotal } : {}),
        ...(onPageDownloaded ? { onPageDownloaded } : {}),
      });
    }
  );
}

app.whenReady().then(() => {
  cookieManager.init(app.getPath('userData'));
  cuuTruyenClient.initCfPersistence(app.getPath('userData'));
  registerCountLocalChaptersHandler();
  registerComputeFavoriteChapterSyncHandler();
  registerConnectorImageRefererHeaders();
  registerIpcHandlers();
  registerOfflineLibraryIpc();
  registerEbookIpc();
  try {
    createWindow();
  } catch (e) {
    console.error('createWindow failed:', e);
  }
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});

app.on('activate', () => {
  if (BrowserWindow.getAllWindows().length === 0) createWindow();
});
