const fs = require('fs');
const path = require('path');
const { resolveMangaDir } = require('../../utils/connector/connectorPathUtils');
const { countImageChapterFoldersOnDisk } = require('../../loaders/loadOfflineMangaFromDisk');

/**
 * Đếm chương đọc được tại đúng thư mục truyện (đường dẫn tuyệt đối).
 */
function countCompletedChaptersAtPath(mangaDirAbs) {
  const mangaDir = path.resolve(String(mangaDirAbs || '').trim());
  if (!fs.existsSync(mangaDir)) return 0;
  const dbFile = path.join(mangaDir, 'download_db.json');
  if (!fs.existsSync(dbFile)) {
    return countImageChapterFoldersOnDisk(mangaDir);
  }
  try {
    const raw = fs.readFileSync(dbFile, 'utf8');
    const parsed = JSON.parse(raw);
    const chapters =
      parsed.chapters && typeof parsed.chapters === 'object' ? parsed.chapters : {};
    return Object.values(chapters).filter((ch) => ch && ch.status === 'completed').length;
  } catch {
    return countImageChapterFoldersOnDisk(mangaDir);
  }
}

/**
 * Số chương đã hoàn thành theo download_db.json (khớp thư mục lưu khi tải).
 * Không có JSON hoặc không đọc được JSON: đếm thư mục chương có ảnh (legacy).
 */
function countCompletedChaptersOnDisk(baseSaveDir, mangaTitle) {
  const base = String(baseSaveDir || '').trim();
  if (!base) return 0;
  const mangaDir = resolveMangaDir(base, String(mangaTitle || '').trim());
  return countCompletedChaptersAtPath(mangaDir);
}

module.exports = { countCompletedChaptersOnDisk, countCompletedChaptersAtPath };
