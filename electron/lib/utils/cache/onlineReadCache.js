/**
 * Thư mục cache của tab "Đọc online".
 *
 * Đọc online vẫn đi qua `downloadChapter` của connector (giữ nguyên cookie /
 * Cloudflare / retry của từng site) nhưng ghi vào userData thay vì thư mục lưu
 * của user — truyện đọc dạo không lẫn vào bộ sưu tập, và xoá cache là xong.
 * Cùng chỗ với settings.json / read-chapters.json.
 */
const fs = require('fs');
const path = require('path');

const DIR_NAME = 'online-read-cache';

/** @param {string} userDataPath */
function onlineReadCacheRoot(userDataPath) {
  return path.join(String(userDataPath || ''), DIR_NAME);
}

/**
 * Tạo sẵn thư mục để renderer dùng luôn làm `baseSaveDir`.
 * @param {string} userDataPath
 * @returns {string} đường dẫn tuyệt đối
 */
function ensureOnlineReadCacheRoot(userDataPath) {
  const dir = onlineReadCacheRoot(userDataPath);
  try {
    fs.mkdirSync(dir, { recursive: true });
  } catch {
    /* tạo hụt thì downloadChapter tự mkdir lại theo từng chương */
  }
  return dir;
}

module.exports = {
  ONLINE_READ_CACHE_DIR_NAME: DIR_NAME,
  onlineReadCacheRoot,
  ensureOnlineReadCacheRoot,
};
