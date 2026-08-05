const fs = require('fs');
const path = require('path');

/** Thứ tự ưu tiên tên file (chữ thường, khớp chính xác trước). */
const COVER_BASENAMES = [
  'cover.jpg',
  'cover.jpeg',
  'cover.png',
  'cover.webp',
  'cover.gif',
  'cover.bmp',
];

const COVER_RE = /^cover\.(jpe?g|png|webp|gif|bmp)$/i;

/**
 * Tìm file bìa trong thư mục gốc truyện (cover.jpg, cover.png, …, không phân biệt hoa thường).
 * @param {string} mangaDir
 * @returns {string | null} đường dẫn tuyệt đối tới file ảnh hoặc null
 */
function findLocalCoverInMangaDir(mangaDir) {
  const abs = path.resolve(String(mangaDir || '').trim());
  if (!abs || !fs.existsSync(abs)) return null;
  let st;
  try {
    st = fs.statSync(abs);
  } catch {
    return null;
  }
  if (!st.isDirectory()) return null;

  for (const name of COVER_BASENAMES) {
    const fp = path.join(abs, name);
    try {
      if (fs.existsSync(fp) && fs.statSync(fp).isFile()) return path.resolve(fp);
    } catch {
      /* */
    }
  }

  let names;
  try {
    names = fs.readdirSync(abs);
  } catch {
    return null;
  }
  for (const n of names) {
    if (!COVER_RE.test(n)) continue;
    const fp = path.join(abs, n);
    try {
      if (fs.statSync(fp).isFile()) return path.resolve(fp);
    } catch {
      /* */
    }
  }
  return null;
}

module.exports = { findLocalCoverInMangaDir, COVER_BASENAMES };
