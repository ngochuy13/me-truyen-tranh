/**
 * Kiểu dữ liệu nghiệp vụ — suy ra từ backend thật trong `electron/lib/**`.
 * Nguồn tham chiếu ghi kèm từng nhóm để sau này đối chiếu khi backend đổi.
 */

/** Mọi IPC handler đều trả về hình dạng này (xem `__tests__/utils/responseContract.test.js`). */
export type ApiResult<T = unknown> = { ok: true } & T | { ok: false; error: string; code?: string }

/** electron/lib/connectors/index.js → listConnectors() */
export interface ConnectorInfo {
  id: string
  label: string
  domain: string
  icon: string | null
  imageReferer: string | null
  supportsApiFetch: boolean
  requiresCookie: boolean
  requiresAuthToken: boolean
  requiresVpn: boolean
  suggestsVpn: boolean
  hasLockedChapters: boolean
  hostIncludes: string[]
  supportsLatestUpdates: boolean
  supportsLatestUpdatesSearch: boolean
  supportsBulkScan: boolean
  isJsPlugin: boolean
}

/** electron/lib/services/*Service.js → load() */
export interface MangaInfo {
  title: string
  coverUrl?: string
  mangaUrl: string
  siteId?: string
  sourceLabel?: string
  description?: string
  author?: string
  status?: string
  genres?: string[]
}

/** Services chỉ trả đúng 2 field này: `chapters.push({ url, title })`. */
export interface ChapterInfo {
  url: string
  title: string
}

export type LoadMangaResult = ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>

export interface LoadMangaOptions {
  mangadexLanguage?: string
  comickLanguage?: string
  mangaballLanguage?: string
}

/** electron/lib/base/BaseConnectorService.js → downloadChapter() */
export interface DownloadChapterPayload {
  site: string
  mangaTitle: string
  mangaUrl: string
  chapterUrl: string
  chapterTitle: string
  baseSaveDir: string
  numberOfThreads?: number
  coverUrl?: string
  /** Bật kênh `manga:streamingChapterEvent` cho chế độ vừa tải vừa đọc. */
  streamRequestId?: string
  mangadexLanguage?: string
  comickLanguage?: string
  mangaballLanguage?: string
}

export interface DownloadChapterResult {
  ok: boolean
  skipped?: boolean
  aborted?: boolean
  successCount?: number
  totalPages?: number
  failedPageIndices?: number[]
  error?: string
}

/**
 * Một mục hàng đợi được ghi xuống `<thư mục lưu>/download_queue.json`.
 * Chỉ giữ thứ đủ để dựng lại lệnh tải — số trang đã tải không lưu vì lần chạy sau
 * backend tự đọc `download_db.json` của từng truyện để resume.
 */
export interface PersistedQueueItem {
  id: string
  siteId: string
  mangaTitle: string
  mangaUrl: string
  coverUrl: string
  chapterTitle: string
}

export interface DownloadProgress {
  mangaTitle: string
  chapterTitle: string
  chapterUrl: string
  current: number
  total: number
}

export type StreamingChapterEvent =
  | { streamRequestId: string; type: 'total'; total: number }
  | { streamRequestId: string; type: 'page'; fileName: string; pageIndex: number; total: number }

export type LogLevel = 'info' | 'success' | 'warn' | 'error'
export interface LogMessage {
  msg: string
  level: LogLevel
  t: number
}

export interface PluginConsoleMessage {
  pluginId: string
  level: LogLevel
  message: string
}

/** Tiến độ dùng chung cho export/convert/rename/scan. */
export interface StepProgress {
  current?: number
  total?: number
  message?: string
  phase?: string
}

/** electron/main.js → getChapterFolderSettings() */
export interface ChapterFolderSettings {
  mode: string
  prefix: string
  padDigits: number
  layout: string
}

/**
 * electron/lib/connectors/index.js → fetchLatestUpdates().
 * Tên field lấy từ chính parser của services (`items.push({ title, mangaUrl, coverUrl,
 * latestChapterLabel })`) — KHÔNG phải `url`/`latestChapter`.
 */
export interface LatestUpdateItem {
  title: string
  mangaUrl: string
  coverUrl?: string
  latestChapterLabel?: string
}

export interface LatestUpdateSiteResult {
  ok: boolean
  siteId: string
  items: LatestUpdateItem[]
  page?: number
  totalPages?: number
  error?: string
}

export interface BulkScanResult {
  ok: boolean
  siteId?: string
  pagesFetched: number
  totalPagesDetected: number
  items: LatestUpdateItem[]
  error?: string
}

/** electron/lib/utils/local-library/listLocalMangaLibrary.js */
export interface LocalMangaEntry {
  mangaTitle: string
  chapterCount: number
  hasDb: boolean
  absolutePath: string
}

/**
 * electron/lib/utils/storage/readProgressStore.js → `<userData>/read-chapters.json`.
 * `chapters` khoá theo **tên chương** (giống download_db.json) vì chương offline
 * thường không còn URL.
 */
export interface ReadChapterRecord {
  readAt: string
  url?: string
}

export interface ReadProgressEntry {
  mangaTitle: string
  lastReadChapter: string
  lastReadAt: string
  chapters: Record<string, ReadChapterRecord>
}

export interface SetChapterReadPayload {
  mangaKey: string
  chapterTitle: string
  mangaTitle?: string
  chapterUrl?: string
  /** Bỏ trống = đánh dấu đã đọc; `false` = bỏ đánh dấu. */
  read?: boolean
}

/**
 * electron/lib/utils/image/duplicateImageScanner.js → scanDuplicateImages().
 * Kết quả gom theo **bucket** (mỗi thư mục chương là một bucket, cộng thêm bucket ảo
 * `__cross_bucket__` cho ảnh trùng giữa các chương), KHÔNG phải mảng group phẳng.
 */
export interface DuplicateFile {
  name: string
  fullPath: string
  sizeBytes: number
  width: number
  height: number
}

export interface DuplicateGroup {
  hash: string
  sizeBytes: number
  files: DuplicateFile[]
}

export interface DuplicateBucket {
  id: string
  label: string
  dirPath: string
  duplicateGroups: DuplicateGroup[]
}

/** electron/lib/plugins/JsPluginManager.js → getInstalledPlugins() */
export interface PluginMetadata {
  id: string
  name: string
  version: string
  author: string
  description: string
  baseUrl: string
  icon?: string | null
  allowedDomains?: string[]
}

export interface PluginInfo {
  metadata: PluginMetadata
  filePath: string
  isEnabled: boolean
  installedAt: string
  sourceUrl: string | null
  errorCount: number
}

/**
 * electron/lib/api-clients/googleAuthService.js → normalizeProfileSession().
 * Đăng nhập giờ là tuỳ chọn (chỉ mở Danh sách truyện / Review) — tải truyện KHÔNG cần session.
 */
export interface AuthSession {
  email: string
  userType: string
  accessToken: string
  expiresAt: number | null
  createdAt: string | null
  savedAt: string
}

/** cookieManager.getStatus(): `<siteId>` → độ dài cookie | false, kèm khoá `_cookieSend` / `_auth`. */
export type CookieStatus = Record<string, number | boolean>

export interface UpdateInfo {
  version: string
  downloadUrl?: string
  notes?: string
}

export interface OfflineChapter {
  chapterTitle: string
  folderBasename?: string
  imageCount?: number
}
