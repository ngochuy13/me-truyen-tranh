const fs = require('fs');
const path = require('path');
const fg = require('fast-glob');
const { SUPPORTED_EXTENSIONS } = require('../ebook/formatDetector');

/** @type {Record<string, 'CBZ'|'ZIP'|'CBR'|'PDF'|'EPUB'|'MOBI'>} */
const EXT_TO_BADGE = {
  '.cbz': 'CBZ',
  '.zip': 'ZIP',
  '.cbr': 'CBR',
  '.rar': 'CBR',
  '.pdf': 'PDF',
  '.epub': 'EPUB',
  '.mobi': 'MOBI',
  '.azw':  'MOBI',
  '.azw3': 'MOBI',
};

/**
 * Liệt kê mọi file archive được hỗ trợ trong thư mục (đệ quy).
 * @param {string} dir
 * @returns {Promise<{ ok: boolean, error?: string, files: Array<{ absolutePath: string, name: string, format: 'CBZ'|'ZIP'|'CBR'|'PDF'|'EPUB' }> }>}
 */
async function listArchivesInDirectory(dir) {
  const root = path.resolve(String(dir || '').trim());
  if (!fs.existsSync(root)) {
    return { ok: false, error: 'Không tìm thấy thư mục.', files: [] };
  }
  let st;
  try {
    st = fs.statSync(root);
  } catch (e) {
    return { ok: false, error: String(e?.message || e), files: [] };
  }
  if (!st.isDirectory()) {
    return { ok: false, error: 'Không phải thư mục.', files: [] };
  }

  // Build glob pattern for all supported extensions
  const extList = SUPPORTED_EXTENSIONS.map(e => e.slice(1)).join(',');
  const pattern = `**/*.{${extList}}`;

  const entries = await fg(pattern, {
    cwd: root,
    absolute: true,
    onlyFiles: true,
    caseSensitiveMatch: false,
  });

  const seen = new Set();
  const files = [];
  for (const raw of entries) {
    const absolutePath = path.resolve(raw);
    const ext = path.extname(absolutePath).toLowerCase();
    const badge = EXT_TO_BADGE[ext];
    if (!badge) continue;
    if (seen.has(absolutePath)) continue;
    seen.add(absolutePath);
    files.push({
      absolutePath,
      name: path.basename(absolutePath),
      format: badge,
    });
  }

  files.sort((a, b) =>
    a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: 'base' })
  );

  return { ok: true, files };
}

module.exports = { listArchivesInDirectory };
