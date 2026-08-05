/**
 * Auto-updater: kiểm tra version từ Google Sheet public, tải file mới về.
 *
 * Sheet "Version" (gid=100477446) — share "Anyone with the link can view"
 * Cấu trúc cột (hàng 1 = header, hàng 2 = data mới nhất):
 *   A: version        (vd: 1.0.10)
 *   B: windows_url    (Google Drive download link)
 *   C: windows_filename
 *   D: mac_url
 *   E: mac_filename
 */

const https = require('https');
const http = require('http');
const fs = require('fs');
const path = require('path');
const { app, shell } = require('electron');

const SHEET_ID = '1cLvsYSYvO9G8i-zsPRd41n4HzoSbco9ueuV-J78ks84';
const SHEET_GID = '100477446';
// gviz/tq với out:csv hoạt động với sheet public, không cần auth
const VERSION_SHEET_URL = `https://docs.google.com/spreadsheets/d/${SHEET_ID}/gviz/tq?tqx=out:csv&gid=${SHEET_GID}`;

/**
 * Parse CSV đơn giản (1 dòng header + 1 dòng data).
 * Trả về array of objects { colA, colB, ... } theo tên header.
 */
function parseCsv(text) {
  const lines = text.trim().split(/\r?\n/);
  if (lines.length < 2) return [];
  const parseRow = (line) => {
    const cols = [];
    let cur = '';
    let inQuote = false;
    for (let i = 0; i < line.length; i++) {
      const ch = line[i];
      if (ch === '"') {
        if (inQuote && line[i + 1] === '"') { cur += '"'; i++; }
        else inQuote = !inQuote;
      } else if (ch === ',' && !inQuote) {
        cols.push(cur.trim()); cur = '';
      } else {
        cur += ch;
      }
    }
    cols.push(cur.trim());
    return cols;
  };
  const headers = parseRow(lines[0]);
  return lines.slice(1).map((line) => {
    const vals = parseRow(line);
    const obj = {};
    headers.forEach((h, i) => { obj[h.toLowerCase().replace(/\s+/g, '_')] = vals[i] ?? ''; });
    return obj;
  });
}

/**
 * So sánh semver đơn giản: trả về true nếu remote > local.
 */
function isNewerVersion(remote, local) {
  const parse = (v) =>
    String(v || '0').replace(/[^0-9.]/g, '').split('.').map((n) => parseInt(n, 10) || 0);
  const r = parse(remote);
  const l = parse(local);
  for (let i = 0; i < Math.max(r.length, l.length); i++) {
    const rv = r[i] ?? 0;
    const lv = l[i] ?? 0;
    if (rv > lv) return true;
    if (rv < lv) return false;
  }
  return false;
}

/**
 * Fetch text từ URL (follow redirect tối đa 8 lần).
 */
function fetchText(url, redirectCount = 0) {
  return new Promise((resolve, reject) => {
    if (redirectCount > 8) return reject(new Error('Too many redirects'));
    const mod = url.startsWith('https') ? https : http;
    const req = mod.get(url, { timeout: 15000 }, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        return resolve(fetchText(res.headers.location, redirectCount + 1));
      }
      if (res.statusCode !== 200) {
        res.resume();
        return reject(new Error(`HTTP ${res.statusCode}`));
      }
      let data = '';
      res.on('data', (chunk) => (data += chunk));
      res.on('end', () => resolve(data));
    });
    req.on('error', reject);
    req.on('timeout', () => { req.destroy(); reject(new Error('Request timeout')); });
  });
}

/**
 * Chuẩn hóa Google Drive URL về dạng download trực tiếp.
 * Hỗ trợ: /file/d/ID/view, drive.google.com/open?id=, uc?id=, usercontent...
 */
function normalizeDriveUrl(url) {
  // /file/d/FILE_ID/view hoặc /file/d/FILE_ID/edit
  const fileMatch = url.match(/\/file\/d\/([a-zA-Z0-9_-]+)/);
  if (fileMatch) {
    return `https://drive.usercontent.google.com/download?id=${fileMatch[1]}&export=download&authuser=0`;
  }
  // open?id= hoặc uc?id=
  const idMatch = url.match(/[?&]id=([a-zA-Z0-9_-]+)/);
  if (idMatch) {
    return `https://drive.usercontent.google.com/download?id=${idMatch[1]}&export=download&authuser=0`;
  }
  return url;
}
function extractDriveConfirmUrl(html) {
  const actionMatch = html.match(/action="([^"]+)"/);
  const action = actionMatch ? actionMatch[1] : 'https://drive.usercontent.google.com/download';
  const params = new URLSearchParams();
  const inputRe = /<input[^>]+type="hidden"[^>]*>/gi;
  let m;
  while ((m = inputRe.exec(html)) !== null) {
    const nameMatch = m[0].match(/name="([^"]*)"/);
    const valueMatch = m[0].match(/value="([^"]*)"/);
    if (nameMatch && valueMatch) params.set(nameMatch[1], valueMatch[1]);
  }
  if (!params.has('confirm')) return null;
  return `${action}?${params.toString()}`;
}

/**
 * Download file với progress callback.
 * Tự động xử lý Google Drive confirm page (file > 25MB) bằng cách giữ cookie.
 */
function downloadFile(url, destPath, onProgress) {
  return new Promise((resolve, reject) => {
    let cookies = '';

    function doRequest(reqUrl, redirectCount) {
      if (redirectCount > 15) return reject(new Error('Too many redirects'));
      const parsed = new URL(reqUrl);
      const mod = parsed.protocol === 'https:' ? https : http;
      const options = {
        hostname: parsed.hostname,
        path: parsed.pathname + parsed.search,
        method: 'GET',
        timeout: 120000,
        headers: {
          'User-Agent': 'Mozilla/5.0',
          ...(cookies ? { Cookie: cookies } : {}),
        },
      };

      const req = mod.request(options, (res) => {
        // Gom cookie từ response để gửi lại ở request tiếp theo
        const setCookie = res.headers['set-cookie'];
        if (setCookie) {
          const newCookies = setCookie.map((c) => c.split(';')[0]).join('; ');
          cookies = cookies ? `${cookies}; ${newCookies}` : newCookies;
        }

        if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
          res.resume();
          return doRequest(res.headers.location, redirectCount + 1);
        }
        if (res.statusCode !== 200) {
          res.resume();
          return reject(new Error(`HTTP ${res.statusCode}`));
        }

        const contentType = String(res.headers['content-type'] || '');

        // Google Drive confirm page — parse và follow
        if (contentType.includes('text/html')) {
          let html = '';
          res.on('data', (chunk) => (html += chunk));
          res.on('end', () => {
            const confirmUrl = extractDriveConfirmUrl(html);
            if (confirmUrl) return doRequest(confirmUrl, redirectCount + 1);
            // Log 500 ký tự đầu để debug
            const preview = html.slice(0, 500).replace(/\n/g, ' ');
            reject(new Error(`Google Drive trả về HTML thay vì file.\nPreview: ${preview}`));
          });
          return;
        }

        // File thực — stream về disk
        const total = parseInt(res.headers['content-length'] || '0', 10);
        let downloaded = 0;
        const out = fs.createWriteStream(destPath);
        res.on('data', (chunk) => {
          downloaded += chunk.length;
          if (onProgress) {
            onProgress({ downloaded, total, percent: total > 0 ? Math.round((downloaded / total) * 100) : -1 });
          }
        });
        res.pipe(out);
        out.on('finish', () => resolve(destPath));
        out.on('error', reject);
        res.on('error', reject);
      });

      req.on('error', reject);
      req.on('timeout', () => { req.destroy(); reject(new Error('Download timeout')); });
      req.end();
    }

    doRequest(url, 0);
  });
}

/**
 * Kiểm tra update từ Google Sheet.
 * Trả về { hasUpdate, currentVersion, remoteVersion, downloadInfo, platform }
 */
async function checkForUpdate(sheetUrl) {
  const url = sheetUrl || VERSION_SHEET_URL;
  const currentVersion = app.getVersion();

  const csv = await fetchText(url);
  const rows = parseCsv(csv);
  if (!rows.length) throw new Error('Sheet Version trống hoặc không đọc được');

  const row = rows[0]; // hàng đầu tiên sau header = version mới nhất
  const remoteVersion = String(row.version || '').trim();
  if (!remoteVersion) throw new Error('Không tìm thấy cột "version" trong sheet');

  const platform = process.platform;
  const downloadInfo = platform === 'darwin'
    ? { url: String(row.mac_url || '').trim(), filename: String(row.mac_filename || '').trim() }
    : { url: String(row.windows_url || '').trim(), filename: String(row.windows_filename || '').trim() };

  return {
    hasUpdate: isNewerVersion(remoteVersion, currentVersion),
    currentVersion,
    remoteVersion,
    downloadInfo: downloadInfo.url ? downloadInfo : null,
    platform,
  };
}

/**
 * Tải file update về thư mục temp.
 */
async function downloadUpdate(downloadInfo, onProgress) {
  if (!downloadInfo?.url || !downloadInfo?.filename) {
    throw new Error('Thiếu thông tin download');
  }
  const tempDir = path.join(app.getPath('temp'), 'manga-crawler-update');
  fs.mkdirSync(tempDir, { recursive: true });
  const destPath = path.join(tempDir, downloadInfo.filename);
  if (fs.existsSync(destPath)) fs.unlinkSync(destPath);
  const downloadUrl = normalizeDriveUrl(downloadInfo.url);
  await downloadFile(downloadUrl, destPath, onProgress);
  return destPath;
}

/**
 * Cài đặt update sau khi tải xong.
 * Windows: chạy NSIS installer với --updated flag để tự động restart sau khi cài đặt.
 * macOS DMG: mount → copy .app → relaunch.
 */
async function installUpdate(filePath) {
  const platform = process.platform;

  if (platform === 'win32') {
    // Windows: chạy NSIS installer với các flag phù hợp
    // /S = Silent mode (không hiện UI)
    // --updated = Flag đặc biệt của electron-builder NSIS để xử lý update
    // Installer sẽ:
    // 1. Đợi app hiện tại đóng hoàn toàn
    // 2. Cài đặt phiên bản mới
    // 3. Tự động khởi động lại app
    const { spawn } = require('child_process');
    
    try {
      // Spawn installer process với detached mode
      // Không dùng execFile vì cần installer chạy độc lập sau khi app quit
      const child = spawn(filePath, ['/S', '--updated'], {
        detached: true,
        stdio: 'ignore',
      });
      
      // Unref để child process không giữ parent process
      child.unref();
      
      // Đợi một chút để đảm bảo installer đã start
      await new Promise(resolve => setTimeout(resolve, 500));
      
      // Quit app để installer có thể cài đặt
      // Installer sẽ tự động restart app sau khi hoàn thành
      setImmediate(() => {
        app.quit();
      });
      
      return { action: 'installer_started', filePath };
    } catch (err) {
      // Fallback: mở thư mục nếu không chạy được installer
      await shell.openPath(path.dirname(filePath));
      return { action: 'opened_folder', filePath, fallback: true, error: String(err?.message || err) };
    }
  }

  if (platform === 'darwin') {
    const { execFile } = require('child_process');
    const util = require('util');
    const execFileAsync = util.promisify(execFile);
    const mountPoint = `/Volumes/MangaCrawlerUpdate_${Date.now()}`;

    await execFileAsync('hdiutil', ['attach', filePath, '-mountpoint', mountPoint, '-nobrowse', '-quiet']);
    try {
      const entries = fs.readdirSync(mountPoint);
      const appName = entries.find((e) => e.endsWith('.app'));
      if (!appName) throw new Error('Không tìm thấy .app trong DMG');

      const srcApp = path.join(mountPoint, appName);
      const destApp = path.join('/Applications', appName);

      if (fs.existsSync(destApp)) await execFileAsync('rm', ['-rf', destApp]);
      await execFileAsync('cp', ['-R', srcApp, '/Applications/']);
      await execFileAsync('hdiutil', ['detach', mountPoint, '-quiet']).catch(() => {});

      app.relaunch({ execPath: path.join(destApp, 'Contents', 'MacOS', appName.replace('.app', '')) });
      app.exit(0);
      return { action: 'relaunched' };
    } catch (err) {
      await execFileAsync('hdiutil', ['detach', mountPoint, '-quiet']).catch(() => {});
      throw err;
    }
  }

  throw new Error(`Nền tảng không hỗ trợ: ${platform}`);
}

module.exports = { checkForUpdate, downloadUpdate, installUpdate };
