/**
 * Khai báo TypeScript cho `window.electronAPI` — ánh xạ 1-1 với `electron/preload.js`.
 * Thứ tự và tên hàm giữ nguyên bản gốc để dễ đối chiếu khi backend đổi.
 */
import type {
  ApiResult,
  AuthSession,
  BulkScanResult,
  ChapterFolderSettings,
  ChapterInfo,
  ConnectorInfo,
  CookieStatus,
  DownloadChapterPayload,
  DownloadChapterResult,
  DownloadProgress,
  DuplicateBucket,
  LatestUpdateSiteResult,
  LoadMangaOptions,
  LoadMangaResult,
  LocalMangaEntry,
  LogMessage,
  MangaInfo,
  PersistedQueueItem,
  PluginConsoleMessage,
  PluginInfo,
  ReadProgressEntry,
  SetChapterReadPayload,
  StepProgress,
  StreamingChapterEvent,
  UpdateInfo,
} from './domain'

export type Unsubscribe = () => void

/**
 * Payload của các tác vụ đóng gói/chuyển đổi. Backend đọc theo từng field rời rạc
 * (`String(payload?.x || '')`) nên các field lạ được bỏ qua an toàn.
 */
export interface ExportCbzPayload {
  baseSaveDir: string
  mangaTitle: string
  mode?: 'per-chapter' | 'single' | string
  chapters?: string[]
  absoluteMangaDir?: string
  rotateDoublePage?: boolean
  rotateThreshold?: number
}

export interface ExportPdfPayload {
  mangaDir: string
  outputPath?: string
  chapters?: string[]
  rotateDoublePage?: boolean
}

export interface ConvertImagesPayload {
  sourceDir: string
  includeSubfolders?: boolean
  targetFormat?: 'png' | 'jpg' | 'jpeg' | 'webp'
  quality?: number
  deleteOriginal?: boolean
}

export interface ScanImageFolderPayload {
  sourceDir: string
  includeSubfolders?: boolean
  targetFormat?: string
}

export interface DuplicateScanPayload {
  roots: string[]
  recursive?: boolean
  maxDepth?: number
}

export interface DuplicateScanProgress {
  processed: number
  total: number
  currentFile: string
}

export interface RenamePayload {
  rootDir: string
  [key: string]: unknown
}

/** Một phép đổi tên do backend lập kế hoạch (electron/lib/utils/rename). */
export interface RenameOp {
  fromAbs: string
  toAbs: string
  fromRel: string
  toRel: string
  kind: 'folder' | 'file' | string
  opType?: 'delete'
}

/** Một mục bị backend chặn đổi tên kèm lý do. */
export interface RenameBlocked {
  fromRel: string
  reason: string
}

/** Kết quả renamePreview / renameScan. */
export interface RenamePreviewResult {
  ok: boolean
  ops: RenameOp[]
  unchangedCount: number
  blocked: RenameBlocked[]
  error?: string
}

/** Kết quả renameApply / renameUndo. */
export interface RenameApplyResult {
  ok: boolean
  renamed: number
  cancelled: boolean
  undoOps: RenameOp[]
  error?: string
}

export interface ElectronAPI {
  // ── Cửa sổ (frame: false → title bar tự vẽ) ───────────────────────────────
  minimize(): void
  maximize(): void
  close(): void

  // ── Cấu hình ───────────────────────────────────────────────────────────────
  getDefaultDownloadPath(): Promise<string>
  /** `null` khi user chưa từng chọn thư mục lưu. */
  getSavedDownloadPath(): Promise<string | null>
  setSavedDownloadPath(dir: string): Promise<ApiResult>
  getChapterFolderSettings(): Promise<ChapterFolderSettings>
  setChapterFolderSettings(partial: Partial<ChapterFolderSettings>): Promise<ChapterFolderSettings>
  selectDirectory(): Promise<string | null>
  selectCbzFiles(): Promise<string[]>

  // ── Ảnh trùng ──────────────────────────────────────────────────────────────
  duplicateSelectFolders(): Promise<ApiResult<{ folders: string[] }>>
  duplicateScan(payload: DuplicateScanPayload): Promise<ApiResult<{ buckets: DuplicateBucket[] }>>
  duplicateCancelScan(): Promise<ApiResult>
  onDuplicateScanProgress(cb: (p: DuplicateScanProgress) => void): Unsubscribe
  duplicateReadPreview(filePath: string): Promise<ApiResult<{ dataUrl: string }>>
  duplicateDeleteFiles(
    allowedRoots: string[],
    paths: string[]
  ): Promise<ApiResult<{ deleted: string[]; errors: { path: string; error: string }[] }>>

  // ── Shell ──────────────────────────────────────────────────────────────────
  showItemInFolder(path: string): Promise<ApiResult>
  openMangaFolder(baseSaveDir: string, mangaTitle: string): Promise<ApiResult>
  openChapterFolder(baseSaveDir: string, mangaTitle: string, chapterTitle: string): Promise<ApiResult>
  openPath(targetPath: string): Promise<ApiResult>
  openExternal(url: string): Promise<ApiResult>

  // ── Connector ──────────────────────────────────────────────────────────────
  listConnectors(): Promise<ConnectorInfo[]>
  testConnector(siteId: string, activeDomain?: string): Promise<ApiResult<{ steps?: StepProgress[] }>>
  /** Lưu ý: bản gốc KHÔNG trả hàm huỷ đăng ký → gọi nhiều lần sẽ chồng listener. */
  onTestConnectorProgress(cb: (p: StepProgress) => void): void
  detectSiteFromUrl(url: string): Promise<string | null>

  // ── Nạp truyện ─────────────────────────────────────────────────────────────
  loadManga(site: string, url: string, opts?: LoadMangaOptions): Promise<LoadMangaResult>
  fetchLatestUpdates(payload: {
    siteIds: string[]
    page?: number
    latestUpdatesSearch?: string
  }): Promise<ApiResult<{ results: LatestUpdateSiteResult[] }>>
  fetchComicvnMoiNhat(payload?: { maxPages?: number }): Promise<BulkScanResult>
  fetchBulkScan(payload?: { siteId: string; maxPages?: number }): Promise<BulkScanResult>
  getBulkScanSessions(): Promise<Record<string, unknown>>
  saveBulkScanSession(siteId: string, session: unknown): Promise<ApiResult>
  subscribeBulkScanProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeComicvnMoiNhatProgress(cb: (p: StepProgress) => void): Unsubscribe
  fetchMangadexCovers(urlOrId: string): Promise<ApiResult<{ covers: { url: string; volume?: string }[] }>>
  downloadMangadexCovers(
    covers: { url: string; volume?: string }[],
    directory: string,
    mangaTitle: string
  ): Promise<ApiResult<{ saved: number }>>

  // ── Tải chương ─────────────────────────────────────────────────────────────
  downloadChapter(payload: DownloadChapterPayload): Promise<DownloadChapterResult>
  abortDownload(): void
  loadDownloadQueue(baseSaveDir: string): Promise<ApiResult<{ items: PersistedQueueItem[] }>>
  saveDownloadQueue(baseSaveDir: string, items: PersistedQueueItem[]): Promise<ApiResult>

  // ── Thư viện offline ───────────────────────────────────────────────────────
  loadMangaOfflineFromDisk(
    baseSaveDir: string,
    mangaTitle: string
  ): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  loadMangaOfflineFromAbsolutePath(
    absoluteMangaDir: string
  ): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  listLocalMangaLibrary(baseSaveDir: string): Promise<ApiResult<{ items: LocalMangaEntry[] }>>
  listChapterImageFiles(
    baseSaveDir: string,
    mangaTitle: string,
    chapterTitle: string,
    folderBasename?: string,
    offlineMangaDirAbsolute?: string
  ): Promise<ApiResult<{ files: string[] }>>
  readLocalChapterImage(
    baseSaveDir: string,
    mangaTitle: string,
    chapterTitle: string,
    fileName: string,
    folderBasename?: string,
    offlineMangaDirAbsolute?: string
  ): Promise<ApiResult<{ dataUrl: string }>>
  filterChaptersWithLocalImages(
    baseSaveDir: string,
    mangaTitle: string,
    chapters: ChapterInfo[],
    absoluteMangaDir?: string
  ): Promise<ApiResult<{ chapters: ChapterInfo[] }>>
  countLocalChapters(baseSaveDir: string, mangaTitle: string): Promise<ApiResult<{ count: number }>>
  computeFavoriteChapterSync(
    baseSaveDir: string,
    mangaTitle: string,
    remoteChapters: ChapterInfo[]
  ): Promise<ApiResult<{ newChapters: ChapterInfo[] }>>
  findFirstImageInDirectory(dir: string): Promise<ApiResult<{ filePath: string }>>
  fetchRemoteImageAsDataUrl(imageUrl: string): Promise<ApiResult<{ dataUrl: string }>>

  // ── Tiến độ đọc (read-chapters.json) ───────────────────────────────────────
  getReadProgress(
    mangaKey: string
  ): Promise<ApiResult<{ entry: ReadProgressEntry; filePath: string }>>
  setChapterRead(payload: SetChapterReadPayload): Promise<ApiResult<{ entry: ReadProgressEntry }>>
  clearReadProgress(mangaKey: string): Promise<ApiResult<{ entry: ReadProgressEntry }>>

  // ── Archive / CBZ ──────────────────────────────────────────────────────────
  pickAndLoadCbz(): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  loadCbzFromAbsolutePath(
    absoluteCbzPath: string
  ): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  listCbzInDirectory(dir: string): Promise<ApiResult<{ files: string[] }>>
  releaseCbzTempDir(dir: string): Promise<ApiResult>
  pickAndLoadArchive(): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  loadArchiveFromAbsolutePath(
    absolutePath: string
  ): Promise<ApiResult<{ manga: MangaInfo; chapters: ChapterInfo[] }>>
  listArchivesInDirectory(dir: string): Promise<ApiResult<{ files: string[] }>>

  // ── Ebook text reader ──────────────────────────────────────────────────────
  detectEbookContentType(absolutePath: string): Promise<ApiResult<{ contentType: string }>>
  loadTextEpub(absolutePath: string): Promise<ApiResult<{ spine: { href: string; title?: string }[] }>>
  readSpineItem(absolutePath: string, spineItemHref: string): Promise<ApiResult<{ html: string }>>
  loadTextPdf(absolutePath: string): Promise<ApiResult<{ pageCount: number }>>
  readPdfPage(absolutePath: string, pageIndex: number): Promise<ApiResult<{ dataUrl: string }>>
  releaseEbook(absolutePath: string): Promise<ApiResult>

  // ── Đóng gói / chuyển đổi ──────────────────────────────────────────────────
  exportCbz(payload: ExportCbzPayload): Promise<ApiResult<{ files?: string[] }>>
  estimateCbzSizeSplit(payload: { inputFile: string; parts?: number }): Promise<ApiResult<{ sizeBytes: number }>>
  exportpdf(payload: ExportPdfPayload): Promise<ApiResult<{ filePath?: string }>>
  exportPdfFromDir(payload: ExportPdfPayload): Promise<ApiResult<{ filePath?: string }>>
  combineCbz(payload: { inputFiles: string[]; outputFile: string }): Promise<ApiResult<{ filePath?: string }>>
  splitCbz(payload: { inputFile: string; parts?: number; maxSizeMb?: number }): Promise<ApiResult<{ files?: string[] }>>
  checkChapterSubfolders(payload: { mangaDir: string }): Promise<ApiResult<{ hasSubfolders: boolean }>>
  scanImageFolder(payload: ScanImageFolderPayload): Promise<ApiResult<{ total: number; files?: string[] }>>
  convertImages(payload: ConvertImagesPayload): Promise<ApiResult<{ converted: number }>>
  cancelConvertImages(): Promise<ApiResult>

  // ── Đổi tên hàng loạt ──────────────────────────────────────────────────────
  renameScan(payload: RenamePayload): Promise<ApiResult<RenamePreviewResult>>
  renamePreview(payload: RenamePayload): Promise<ApiResult<RenamePreviewResult>>
  renameApply(payload: { ops: RenameOp[] }): Promise<ApiResult<RenameApplyResult>>
  renameUndo(payload: { undoOps: RenameOp[] }): Promise<ApiResult<RenameApplyResult>>
  cancelRename(): Promise<ApiResult>

  // ── Hệ thống ───────────────────────────────────────────────────────────────
  getFileSize(filePath: string): Promise<ApiResult<{ size: number }>>
  /** Không theo dạng ApiResult — trả thẳng `{ bytes, files }`, lỗi nằm ở field `error`. */
  getFolderSize(dir: string): Promise<{ bytes: number; files: number; error?: string }>
  getReadCacheSummary(payload?: { hiddenAbsolutePaths?: string[] }): Promise<ApiResult<{ bytes: number }>>
  clearReadCache(payload?: { hiddenAbsolutePaths?: string[] }): Promise<ApiResult>
  /** Thư mục cache của tab Đọc online (`<userData>/online-read-cache`). */
  getOnlineReadCacheDir(): Promise<ApiResult<{ dir: string }>>
  getAutoBackupPath(): Promise<string>
  writeAutoBackupFile(jsonText: string): Promise<ApiResult>

  // ── Tài khoản & nội dung member ────────────────────────────────────────────
  getAuthSession(): Promise<AuthSession | null>
  loginGoogle(): Promise<ApiResult<{ session: AuthSession }>>
  logout(): Promise<ApiResult>
  fetchCatalogSheet(): Promise<ApiResult<{ rows: Record<string, string>[] }>>
  fetchCatalog2Sheet(): Promise<ApiResult<{ rows: Record<string, string>[] }>>
  fetchReviewSheet(): Promise<ApiResult<{ rows: Record<string, string>[] }>>

  // ── Cookie site ────────────────────────────────────────────────────────────
  getCookieStatus(): Promise<CookieStatus>
  setCookie(siteId: string, cookieValue: string): Promise<ApiResult>
  deleteCookie(siteId: string): Promise<ApiResult>
  setCookieSendEnabled(siteId: string, enabled: boolean): Promise<ApiResult>
  setAuthToken(siteId: string, authToken: string): Promise<ApiResult>
  deleteAuthToken(siteId: string): Promise<ApiResult>
  extractCloudflareCookie(
    targetUrl: string
  ): Promise<ApiResult<{ cookies: { name: string; value: string }[]; loginDetected?: boolean }>>

  // ── Cập nhật app ───────────────────────────────────────────────────────────
  checkUpdate(versionJsonUrl?: string): Promise<ApiResult<{ hasUpdate: boolean; info?: UpdateInfo }>>
  downloadUpdate(downloadInfo: UpdateInfo): Promise<ApiResult<{ filePath: string }>>
  installUpdate(filePath: string): Promise<ApiResult>
  subscribeUpdateDownloadProgress(cb: (p: { percent: number }) => void): Unsubscribe

  // ── Plugin JS ──────────────────────────────────────────────────────────────
  listPlugins(): Promise<PluginInfo[]>
  importPluginFromFile(): Promise<ApiResult<{ plugin?: PluginInfo; needsConfirm?: boolean; pluginId?: string }>>
  importPluginFromUrl(url: string): Promise<ApiResult<{ plugin?: PluginInfo; needsConfirm?: boolean; pluginId?: string }>>
  confirmPluginReplacement(pluginId: string): Promise<ApiResult>
  enablePlugin(pluginId: string): Promise<ApiResult>
  disablePlugin(pluginId: string): Promise<ApiResult>
  deletePlugin(pluginId: string): Promise<ApiResult>
  updatePlugin(pluginId: string, source: string, sourceUrl?: string): Promise<ApiResult>
  exportAllPlugins(): Promise<ApiResult<{ zipPath: string }>>
  restorePluginsFromBackup(zipPath: string): Promise<ApiResult<{ restored: number }>>
  getPluginSource(pluginId: string): Promise<ApiResult<{ source: string }>>
  analyzeMangaPage(url: string): Promise<ApiResult<{ detected: Record<string, unknown> }>>
  analyzeChapterPage(chapterUrl: string, baseUrl: string): Promise<ApiResult<{ detected: Record<string, unknown> }>>
  generatePluginSource(
    siteInfo: Record<string, unknown>,
    detected: Record<string, unknown>
  ): Promise<ApiResult<{ source: string }>>
  generateAndInstallPlugin(
    siteInfo: Record<string, unknown>,
    detected: Record<string, unknown>,
    customSource?: string
  ): Promise<ApiResult<{ plugin: PluginInfo }>>

  // ── Kênh push (main → renderer) ────────────────────────────────────────────
  subscribeMangaLog(cb: (m: LogMessage) => void): Unsubscribe
  subscribePluginConsole(cb: (m: PluginConsoleMessage) => void): Unsubscribe
  subscribeDownloadProgress(cb: (p: DownloadProgress) => void): Unsubscribe
  subscribeStreamingChapterEvent(cb: (e: StreamingChapterEvent) => void): Unsubscribe
  subscribeExportCbzProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeExportpdfProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeExportPdfFromDirProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeCombineCbzProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeSplitCbzProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeConvertImagesProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeRenameProgress(cb: (p: StepProgress) => void): Unsubscribe
  subscribeCbzLoadProgress(cb: (p: StepProgress) => void): Unsubscribe
}
