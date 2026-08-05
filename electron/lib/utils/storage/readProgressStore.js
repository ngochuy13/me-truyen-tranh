/**
 * Lưu "chương đã đọc" của tab Thư viện ra `<userData>/read-chapters.json`.
 *
 * Để ở userData chứ không nhét vào thư mục truyện: tiến độ đọc là trạng thái của
 * app, không phải của bộ sưu tập — xoá/di chuyển thư mục truyện không nên làm mất
 * nó, và ngược lại đem thư mục truyện đi backup không nên kéo theo chuyện ai đã
 * đọc tới đâu. Cùng chỗ với settings.json / bulk-scan-sessions.json.
 */
const fs = require('fs');
const path = require('path');

const FILENAME = 'read-chapters.json';
const VERSION = 1;

function storePath(userDataPath) {
  return path.join(String(userDataPath || ''), FILENAME);
}

function emptyDb() {
  return { version: VERSION, savedAt: '', manga: {} };
}

function readAll(userDataPath) {
  try {
    const parsed = JSON.parse(fs.readFileSync(storePath(userDataPath), 'utf8'));
    if (!parsed || typeof parsed !== 'object') return emptyDb();
    return {
      version: VERSION,
      savedAt: typeof parsed.savedAt === 'string' ? parsed.savedAt : '',
      manga: parsed.manga && typeof parsed.manga === 'object' && !Array.isArray(parsed.manga)
        ? parsed.manga
        : {},
    };
  } catch {
    // Chưa có file, hoặc file hỏng → coi như chưa đọc gì. Không ném lỗi: mất tiến
    // độ đọc thì khó chịu, nhưng chặn không cho mở thư viện thì tệ hơn nhiều.
    return emptyDb();
  }
}

/** Ghi tmp rồi rename — nửa chừng mất điện vẫn còn file cũ nguyên vẹn. */
function writeAll(userDataPath, db) {
  const dir = String(userDataPath || '');
  if (!dir) return false;
  const target = storePath(dir);
  const tempFile = `${target}.tmp`;
  try {
    fs.mkdirSync(dir, { recursive: true });
    const payload = { ...db, version: VERSION, savedAt: new Date().toISOString() };
    fs.writeFileSync(tempFile, JSON.stringify(payload, null, 2), 'utf8');
    fs.renameSync(tempFile, target);
    return true;
  } catch {
    try {
      if (fs.existsSync(tempFile)) fs.unlinkSync(tempFile);
    } catch {
      /* ignore */
    }
    return false;
  }
}

function normalizeEntry(raw) {
  const chapters =
    raw && raw.chapters && typeof raw.chapters === 'object' && !Array.isArray(raw.chapters)
      ? raw.chapters
      : {};
  return {
    mangaTitle: String(raw?.mangaTitle || ''),
    lastReadChapter: String(raw?.lastReadChapter || ''),
    lastReadAt: String(raw?.lastReadAt || ''),
    chapters,
  };
}

/**
 * @param {string} userDataPath
 * @param {string} mangaKey Đường dẫn tuyệt đối thư mục truyện — định danh ổn định
 *   hơn tên truyện (hai site có thể trùng tên).
 */
function getManga(userDataPath, mangaKey) {
  const key = String(mangaKey || '').trim();
  if (!key) return normalizeEntry(null);
  return normalizeEntry(readAll(userDataPath).manga[key]);
}

/**
 * Đánh dấu đã đọc / bỏ đánh dấu một chương.
 * @returns {{ ok: boolean, entry?: object, error?: string }}
 */
function setChapterRead(userDataPath, payload) {
  const key = String(payload?.mangaKey || '').trim();
  const chapterTitle = String(payload?.chapterTitle || '').trim();
  if (!key) return { ok: false, error: 'Thiếu mangaKey.' };
  if (!chapterTitle) return { ok: false, error: 'Thiếu tên chương.' };

  const read = payload?.read !== false;
  const db = readAll(userDataPath);
  const entry = normalizeEntry(db.manga[key]);
  if (payload?.mangaTitle) entry.mangaTitle = String(payload.mangaTitle);

  if (read) {
    const readAt = new Date().toISOString();
    entry.chapters[chapterTitle] = {
      readAt,
      url: String(payload?.chapterUrl || entry.chapters[chapterTitle]?.url || ''),
    };
    entry.lastReadChapter = chapterTitle;
    entry.lastReadAt = readAt;
  } else {
    delete entry.chapters[chapterTitle];
    if (entry.lastReadChapter === chapterTitle) {
      entry.lastReadChapter = '';
      entry.lastReadAt = '';
    }
  }

  db.manga[key] = entry;
  if (!writeAll(userDataPath, db)) {
    return { ok: false, error: `Không ghi được ${FILENAME}.` };
  }
  return { ok: true, entry };
}

/** Xoá toàn bộ tiến độ đọc của một truyện. */
function clearManga(userDataPath, mangaKey) {
  const key = String(mangaKey || '').trim();
  if (!key) return { ok: false, error: 'Thiếu mangaKey.' };
  const db = readAll(userDataPath);
  if (!Object.prototype.hasOwnProperty.call(db.manga, key)) {
    return { ok: true, entry: normalizeEntry(null) };
  }
  delete db.manga[key];
  if (!writeAll(userDataPath, db)) {
    return { ok: false, error: `Không ghi được ${FILENAME}.` };
  }
  return { ok: true, entry: normalizeEntry(null) };
}

module.exports = {
  FILENAME,
  VERSION,
  storePath,
  readAll,
  writeAll,
  getManga,
  setChapterRead,
  clearManga,
};
