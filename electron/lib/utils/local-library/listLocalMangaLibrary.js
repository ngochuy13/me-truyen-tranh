const fs = require('fs');
const path = require('path');
const { countCompletedChaptersAtPath } = require('./localChapterCount');
const { findLocalCoverInMangaDir } = require('./findLocalCoverFile');

/**
 * Liệt kê thư mục truyện con trực tiếp của thư mục Lưu tại có ít nhất một chương đọc được (DB hoặc ảnh).
 * @param {string} baseSaveDir
 * @returns {Array<{ mangaTitle: string, chapterCount: number, hasDb: boolean, absolutePath: string }>}
 */
function listLocalMangaUnderSaveDir(baseSaveDir) {
  const base = path.resolve(String(baseSaveDir || '').trim());
  if (!base || !fs.existsSync(base)) return [];
  let names;
  try {
    names = fs.readdirSync(base);
  } catch {
    return [];
  }
  const out = [];
  for (const name of names) {
    if (name.startsWith('.') || name.startsWith('._')) continue;
    const mangaDir = path.join(base, name);
    let st;
    try {
      st = fs.statSync(mangaDir);
    } catch {
      continue;
    }
    if (!st.isDirectory()) continue;
    const chapterCount = countCompletedChaptersAtPath(mangaDir);
    if (chapterCount < 1) continue;
    const hasDb = fs.existsSync(path.join(mangaDir, 'download_db.json'));
    const localCoverPath = findLocalCoverInMangaDir(mangaDir) || undefined;
    out.push({
      mangaTitle: name,
      chapterCount,
      hasDb,
      absolutePath: path.resolve(mangaDir),
      ...(localCoverPath ? { localCoverPath } : {}),
    });
  }
  return out.sort((a, b) =>
    a.mangaTitle.localeCompare(b.mangaTitle, undefined, { numeric: true, sensitivity: 'base' })
  );
}

module.exports = { listLocalMangaUnderSaveDir };
