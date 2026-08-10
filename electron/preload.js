const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('electronAPI', {
  minimize: () => ipcRenderer.send('window:minimize'),
  maximize: () => ipcRenderer.send('window:maximize'),
  close: () => ipcRenderer.send('window:close'),

  getDefaultDownloadPath: () => ipcRenderer.invoke('app:defaultDownloadPath'),
  getSavedDownloadPath: () => ipcRenderer.invoke('app:getSavedDownloadPath'),
  setSavedDownloadPath: (dir) => ipcRenderer.invoke('app:setSavedDownloadPath', dir),
  getChapterFolderSettings: () => ipcRenderer.invoke('app:getChapterFolderSettings'),
  setChapterFolderSettings: (partial) => ipcRenderer.invoke('app:setChapterFolderSettings', partial),
  selectDirectory: () => ipcRenderer.invoke('dialog:selectDirectory'),
  selectCbzFiles: () => ipcRenderer.invoke('dialog:selectCbzFiles'),
  duplicateSelectFolders: () => ipcRenderer.invoke('duplicate:selectFolders'),
  duplicateScan: (payload) => ipcRenderer.invoke('duplicate:scan', payload),
  duplicateCancelScan: () => ipcRenderer.invoke('duplicate:cancel-scan'),
  onDuplicateScanProgress: (callback) => {
    const listener = (event, data) => callback(data);
    ipcRenderer.on('duplicate:scan-progress', listener);
    return () => ipcRenderer.removeListener('duplicate:scan-progress', listener);
  },
  duplicateReadPreview: (filePath) => ipcRenderer.invoke('duplicate:readPreview', { filePath }),
  duplicateDeleteFiles: (allowedRoots, paths) =>
    ipcRenderer.invoke('duplicate:deleteFiles', { allowedRoots, paths }),
  showItemInFolder: (path) => ipcRenderer.invoke('shell:showItemInFolder', path),
  openMangaFolder: (baseSaveDir, mangaTitle) =>
    ipcRenderer.invoke('shell:openMangaFolder', { baseSaveDir, mangaTitle }),
  openChapterFolder: (baseSaveDir, mangaTitle, chapterTitle) =>
    ipcRenderer.invoke('shell:openChapterFolder', { baseSaveDir, mangaTitle, chapterTitle }),
  listConnectors: () => ipcRenderer.invoke('app:listConnectors'),
  testConnector: (siteId, activeDomain) => ipcRenderer.invoke('app:testConnector', { siteId, activeDomain }),
  onTestConnectorProgress: (callback) => {
    ipcRenderer.on('app:testConnectorProgress', (_event, data) => callback(data));
  },
  detectSiteFromUrl: (url) => ipcRenderer.invoke('app:detectSiteFromUrl', url),
  loadManga: (site, url, opts) =>
    ipcRenderer.invoke('manga:load', { site, url, ...(opts && typeof opts === 'object' ? opts : {}) }),
  fetchLatestUpdates: (payload) => ipcRenderer.invoke('manga:fetchLatestUpdates', payload),
  fetchComicvnMoiNhat: (payload) =>
    ipcRenderer.invoke('manga:fetchComicvnMoiNhat', payload || {}),
  fetchBulkScan: (payload) => ipcRenderer.invoke('manga:fetchBulkScan', payload || {}),
  getBulkScanSessions: () => ipcRenderer.invoke('bulkScan:getSessions'),
  saveBulkScanSession: (siteId, session) =>
    ipcRenderer.invoke('bulkScan:saveSession', { siteId, session }),
  subscribeBulkScanProgress: (callback) => {
    if (typeof callback !== 'function') return () => {};
    const handler = (_event, p) => callback(p);
    ipcRenderer.on('manga:bulkScanProgress', handler);
    return () => ipcRenderer.removeListener('manga:bulkScanProgress', handler);
  },
  subscribeComicvnMoiNhatProgress: (callback) => {
    if (typeof callback !== 'function') return () => {};
    const handler = (_event, data) => callback(data);
    ipcRenderer.on('manga:comicvnMoiNhatProgress', handler);
    return () => ipcRenderer.removeListener('manga:comicvnMoiNhatProgress', handler);
  },
  fetchMangadexCovers: (urlOrId) => ipcRenderer.invoke('manga:fetchMangadexCovers', { urlOrId }),
  downloadMangadexCovers: (covers, directory, mangaTitle) => 
    ipcRenderer.invoke('manga:downloadMangadexCovers', { covers, directory, mangaTitle }),
  loadMangaOfflineFromDisk: (baseSaveDir, mangaTitle) =>
    ipcRenderer.invoke('manga:loadOfflineFromDisk', { baseSaveDir, mangaTitle }),
  loadMangaOfflineFromAbsolutePath: (absoluteMangaDir) =>
    ipcRenderer.invoke('manga:loadOfflineFromAbsolutePath', { absoluteMangaDir }),
  pickAndLoadCbz: () => ipcRenderer.invoke('manga:pickAndLoadCbz'),
  listCbzInDirectory: (dir) => ipcRenderer.invoke('manga:listCbzInDirectory', { dir }),
  findFirstImageInDirectory: (dir) =>
    ipcRenderer.invoke('manga:findFirstImageInDirectory', { dir }),
  loadCbzFromAbsolutePath: (absoluteCbzPath) =>
    ipcRenderer.invoke('manga:loadCbzFromAbsolutePath', { absoluteCbzPath }),
  releaseCbzTempDir: (dir) => ipcRenderer.invoke('manga:releaseCbzTempDir', { dir }),
  pickAndLoadArchive: () => ipcRenderer.invoke('manga:pickAndLoadArchive'),
  loadArchiveFromAbsolutePath: (p) => ipcRenderer.invoke('manga:loadArchiveFromAbsolutePath', { absolutePath: p }),
  listArchivesInDirectory: (dir) => ipcRenderer.invoke('manga:listArchivesInDirectory', { dir }),

  // Ebook (EPUB / PDF text reader)
  detectEbookContentType: (absolutePath) => ipcRenderer.invoke('ebook:detectContentType', { absolutePath }),
  loadTextEpub: (absolutePath) => ipcRenderer.invoke('ebook:loadTextEpub', { absolutePath }),
  readSpineItem: (absolutePath, spineItemHref) => ipcRenderer.invoke('ebook:readSpineItem', { absolutePath, spineItemHref }),
  loadTextPdf: (absolutePath) => ipcRenderer.invoke('ebook:loadTextPdf', { absolutePath }),
  readPdfPage: (absolutePath, pageIndex) => ipcRenderer.invoke('ebook:readPdfPage', { absolutePath, pageIndex }),
  releaseEbook: (absolutePath) => ipcRenderer.invoke('ebook:releaseEbook', { absolutePath }),
  listLocalMangaLibrary: (baseSaveDir) =>
    ipcRenderer.invoke('manga:listLocalMangaLibrary', { baseSaveDir }),
  /** Cover CDN (Comix static + CF): tải trong main kèm cookie Flare → data URL. */
  fetchRemoteImageAsDataUrl: (imageUrl) =>
    ipcRenderer.invoke('manga:fetchRemoteImageAsDataUrl', imageUrl),
  listChapterImageFiles: (baseSaveDir, mangaTitle, chapterTitle, folderBasename, offlineMangaDirAbsolute) =>
    ipcRenderer.invoke('manga:listChapterImageFiles', {
      baseSaveDir,
      mangaTitle,
      chapterTitle,
      folderBasename,
      offlineMangaDirAbsolute,
    }),
  filterChaptersWithLocalImages: (baseSaveDir, mangaTitle, chapters, absoluteMangaDir) =>
    ipcRenderer.invoke('manga:filterChaptersWithLocalImages', { baseSaveDir, mangaTitle, chapters, absoluteMangaDir }),
  readLocalChapterImage: (baseSaveDir, mangaTitle, chapterTitle, fileName, folderBasename, offlineMangaDirAbsolute) =>
    ipcRenderer.invoke('manga:readLocalChapterImage', {
      baseSaveDir,
      mangaTitle,
      chapterTitle,
      fileName,
      folderBasename,
      offlineMangaDirAbsolute,
    }),
  countLocalChapters: (baseSaveDir, mangaTitle) =>
    ipcRenderer.invoke('manga:countLocalChapters', { baseSaveDir, mangaTitle }),
  computeFavoriteChapterSync: (baseSaveDir, mangaTitle, remoteChapters) =>
    ipcRenderer.invoke('manga:computeFavoriteChapterSync', {
      baseSaveDir,
      mangaTitle,
      remoteChapters,
    }),
  estimateCbzSizeSplit: (payload) => ipcRenderer.invoke('manga:estimateCbzSizeSplit', payload),
  exportCbz: (payload) => ipcRenderer.invoke('manga:exportCbz', payload),
  scanImageFolder: (payload) => ipcRenderer.invoke('manga:scanImageFolder', payload),
  convertImages: (payload) => ipcRenderer.invoke('manga:convertImages', payload),
  cancelConvertImages: () => ipcRenderer.invoke('manga:cancelConvertImages'),
  renameScan: (payload) => ipcRenderer.invoke('manga:renameScan', payload),
  renamePreview: (payload) => ipcRenderer.invoke('manga:renamePreview', payload),
  renameApply: (payload) => ipcRenderer.invoke('manga:renameApply', payload),
  cancelRename: () => ipcRenderer.invoke('manga:cancelRename'),
  renameUndo: (payload) => ipcRenderer.invoke('manga:renameUndo', payload),
  exportPdfFromDir: (payload) => ipcRenderer.invoke('manga:exportPdfFromDir', payload),
  exportpdf: (payload) => ipcRenderer.invoke('manga:exportpdf', payload),
  checkChapterSubfolders: (payload) => ipcRenderer.invoke('manga:checkChapterSubfolders', payload),
  combineCbz: (payload) => ipcRenderer.invoke('manga:combineCbz', payload),
  splitCbz: (payload) => ipcRenderer.invoke('manga:splitCbz', payload),
  getFileSize: (filePath) => ipcRenderer.invoke('fs:getFileSize', filePath),
  getFolderSize: (dir) => ipcRenderer.invoke('fs:getFolderSize', dir),
  getReadCacheSummary: (payload) => ipcRenderer.invoke('cache:getSummary', payload),
  clearReadCache: (payload) => ipcRenderer.invoke('cache:clear', payload),
  /** Thư mục cache của tab Đọc online — dùng làm baseSaveDir khi tải để đọc. */
  getOnlineReadCacheDir: () => ipcRenderer.invoke('onlineRead:getCacheDir'),
  openPath: (targetPath) => ipcRenderer.invoke('shell:openPath', targetPath),
  downloadChapter: (payload) => ipcRenderer.invoke('manga:downloadChapter', payload),
  abortDownload: () => ipcRenderer.send('manga:abortDownload'),

  /** Hàng đợi tải lưu ở `<thư mục lưu>/download_queue.json` để sống qua lần mở app sau. */
  loadDownloadQueue: (baseSaveDir) => ipcRenderer.invoke('queue:load', { baseSaveDir }),
  saveDownloadQueue: (baseSaveDir, items) => ipcRenderer.invoke('queue:save', { baseSaveDir, items }),

  /** Chương đã đọc lưu ở `<userData>/read-chapters.json`. */
  getReadProgress: (mangaKey) => ipcRenderer.invoke('readProgress:get', { mangaKey }),
  setChapterRead: (payload) => ipcRenderer.invoke('readProgress:set', payload),
  clearReadProgress: (mangaKey) => ipcRenderer.invoke('readProgress:clear', { mangaKey }),

  subscribeMangaLog: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:log', listener);
    return () => ipcRenderer.removeListener('manga:log', listener);
  },

  /** Plugin sandbox console.* — tab Cập nhật (JS plugin). */
  subscribePluginConsole: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:pluginConsole', listener);
    return () => ipcRenderer.removeListener('manga:pluginConsole', listener);
  },

  subscribeDownloadProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:downloadProgress', listener);
    return () => ipcRenderer.removeListener('manga:downloadProgress', listener);
  },

  subscribeStreamingChapterEvent: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:streamingChapterEvent', listener);
    return () => ipcRenderer.removeListener('manga:streamingChapterEvent', listener);
  },

  subscribeExportCbzProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:exportCbzProgress', listener);
    return () => ipcRenderer.removeListener('manga:exportCbzProgress', listener);
  },

  subscribeConvertImagesProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:convertImagesProgress', listener);
    return () => ipcRenderer.removeListener('manga:convertImagesProgress', listener);
  },

  subscribeRenameProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:renameProgress', listener);
    return () => ipcRenderer.removeListener('manga:renameProgress', listener);
  },

  subscribeExportPdfFromDirProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:exportPdfFromDirProgress', listener);
    return () => ipcRenderer.removeListener('manga:exportPdfFromDirProgress', listener);
  },

  subscribeExportpdfProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('manga:exportpdfProgress', listener);
    return () => ipcRenderer.removeListener('manga:exportpdfProgress', listener);
  },

  subscribeCombineCbzProgress: (cb) => {
    const listener = (_e, data) => cb(data);
    ipcRenderer.on('manga:combineCbzProgress', listener);
    return () => ipcRenderer.removeListener('manga:combineCbzProgress', listener);
  },

  subscribeSplitCbzProgress: (cb) => {
    const listener = (_e, data) => cb(data);
    ipcRenderer.on('manga:splitCbzProgress', listener);
    return () => ipcRenderer.removeListener('manga:splitCbzProgress', listener);
  },

  subscribeCbzLoadProgress: (cb) => {
    const listener = (_e, data) => cb(data);
    ipcRenderer.on('manga:cbzLoadProgress', listener);
    return () => ipcRenderer.removeListener('manga:cbzLoadProgress', listener);
  },

  getAuthSession: () => ipcRenderer.invoke('auth:getSession'),
  loginGoogle: () => ipcRenderer.invoke('auth:loginGoogle'),
  logout: () => ipcRenderer.invoke('auth:logout'),
  fetchCatalogSheet: () => ipcRenderer.invoke('sheets:fetchCatalog'),
  fetchCatalog2Sheet: () => ipcRenderer.invoke('sheets:fetchCatalog2'),
  fetchReviewSheet: () => ipcRenderer.invoke('sheets:fetchReviews'),
  openExternal: (url) => ipcRenderer.invoke('shell:openExternal', url),



  getAutoBackupPath: () => ipcRenderer.invoke('backup:getAutoBackupPath'),
  writeAutoBackupFile: (jsonText) => ipcRenderer.invoke('backup:writeAutoBackup', jsonText),

  getCookieStatus: () => ipcRenderer.invoke('cookie:getStatus'),
  setCookie: (siteId, cookieValue) => ipcRenderer.invoke('cookie:set', { siteId, cookieValue }),
  extractCloudflareCookie: (targetUrl) => ipcRenderer.invoke('cookie:extractCloudflare', { targetUrl }),
  setCookieSendEnabled: (siteId, enabled) =>
    ipcRenderer.invoke('cookie:setSendEnabled', { siteId, enabled }),
  deleteCookie: (siteId) => ipcRenderer.invoke('cookie:delete', { siteId }),
  setAuthToken: (siteId, authToken) => ipcRenderer.invoke('cookie:setAuthToken', { siteId, authToken }),
  deleteAuthToken: (siteId) => ipcRenderer.invoke('cookie:deleteAuthToken', { siteId }),

  // Auto-update
  checkUpdate: (versionJsonUrl) => ipcRenderer.invoke('update:check', { versionJsonUrl }),
  downloadUpdate: (downloadInfo) => ipcRenderer.invoke('update:download', { downloadInfo }),
  installUpdate: (filePath) => ipcRenderer.invoke('update:install', { filePath }),
  subscribeUpdateDownloadProgress: (callback) => {
    const listener = (_event, data) => callback(data);
    ipcRenderer.on('update:downloadProgress', listener);
    return () => ipcRenderer.removeListener('update:downloadProgress', listener);
  },

  // JS Plugin Management
  listPlugins: () => ipcRenderer.invoke('plugin:list'),
  importPluginFromFile: () => ipcRenderer.invoke('plugin:importFromFile'),
  importPluginFromUrl: (url) => ipcRenderer.invoke('plugin:importFromUrl', { url }),
  confirmPluginReplacement: (pluginId) => ipcRenderer.invoke('plugin:confirmReplacement', { pluginId }),
  enablePlugin: (pluginId) => ipcRenderer.invoke('plugin:enable', { pluginId }),
  disablePlugin: (pluginId) => ipcRenderer.invoke('plugin:disable', { pluginId }),
  deletePlugin: (pluginId) => ipcRenderer.invoke('plugin:delete', { pluginId }),
  updatePlugin: (pluginId, source, sourceUrl) => ipcRenderer.invoke('plugin:update', { pluginId, source, sourceUrl }),
  exportAllPlugins: () => ipcRenderer.invoke('plugin:exportAll'),
  restorePluginsFromBackup: (zipPath) => ipcRenderer.invoke('plugin:restoreFromBackup', { zipPath }),

  getPluginSource: (pluginId) => ipcRenderer.invoke('plugin:getSource', { pluginId }),

  // Plugin Auto-Generator
  analyzeMangaPage: (url) => ipcRenderer.invoke('plugin:analyzeMangaPage', { url }),
  analyzeChapterPage: (chapterUrl, baseUrl) => ipcRenderer.invoke('plugin:analyzeChapterPage', { chapterUrl, baseUrl }),
  generatePluginSource: (siteInfo, detected) => ipcRenderer.invoke('plugin:generateSource', { siteInfo, detected }),
  generateAndInstallPlugin: (siteInfo, detected, customSource) => ipcRenderer.invoke('plugin:generateAndInstall', { siteInfo, detected, customSource }),
});
