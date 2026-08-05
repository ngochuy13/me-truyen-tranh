const { BrowserWindow, session } = require('electron');

const LOGIN_DETECT_JS = `(() => {
  try {
    const isLogin = document.querySelector('input[name="is_login"]');
    if (isLogin) {
      const v = parseInt(String(isLogin.value || '').trim(), 10);
      if (v === 1) return true;
    }
    if (document.querySelector('a[href*="logout"], a[href*="dang-xuat"], .btn-logout, .user-logged')) {
      return true;
    }
    // Locked chapter unlocked: reader images present (ComicVN CDN chapter paths)
    if (document.querySelector('img[src*="/chapter/"], img[src*="static?token="]')) {
      return true;
    }
    // Login wall still visible → not logged in
    if (document.querySelector('h4 .btn-login, .btn-login')) {
      const wall = Array.from(document.querySelectorAll('h4')).some((el) =>
        /đăng nhập|login/i.test(el.textContent || ''),
      );
      if (wall) return false;
    }
    return false;
  } catch (e) {
    return false;
  }
})()`;

const READY_BANNER_JS = `(() => {
  try {
    if (document.getElementById('crawler-cookie-ready-banner')) return true;
    const bar = document.createElement('div');
    bar.id = 'crawler-cookie-ready-banner';
    bar.setAttribute('role', 'status');
    bar.textContent = 'Đã đăng nhập — có thể đóng cửa sổ này để lưu cookie vào app.';
    bar.style.cssText = [
      'position:fixed',
      'top:0',
      'left:0',
      'right:0',
      'z-index:2147483647',
      'background:#0f766e',
      'color:#fff',
      'padding:14px 16px',
      'text-align:center',
      'font:600 14px/1.4 -apple-system,BlinkMacSystemFont,Segoe UI,sans-serif',
      'box-shadow:0 2px 8px rgba(0,0,0,.25)',
    ].join(';');
    (document.body || document.documentElement).appendChild(bar);
    return true;
  } catch (e) {
    return false;
  }
})()`;

/**
 * Collect cookies that would be sent to each URL (deduped).
 * Prefer url filter over domain-of-final-navigation so OAuth redirects
 * (e.g. Facebook) do not replace the target site session cookies.
 */
async function collectCookiesForUrls(cookieStore, urls) {
  const list = [];
  const seen = new Set();
  for (const raw of urls) {
    const url = String(raw || '').trim();
    if (!url || !/^https?:\/\//i.test(url)) continue;
    let batch = [];
    try {
      batch = await cookieStore.get({ url });
    } catch {
      try {
        const host = new URL(url).hostname.replace(/^www\./, '');
        batch = await cookieStore.get({ domain: host });
      } catch {
        batch = [];
      }
    }
    for (const c of batch || []) {
      const key = `${c.name}\n${c.domain || ''}\n${c.path || '/'}`;
      if (seen.has(key)) continue;
      seen.add(key);
      list.push(c);
    }
  }
  return list;
}

function uniqueHttpUrls(...candidates) {
  const out = [];
  const seen = new Set();
  for (const raw of candidates) {
    const s = String(raw || '').trim();
    if (!s || !/^https?:\/\//i.test(s)) continue;
    const add = (url) => {
      if (!url || seen.has(url)) return;
      seen.add(url);
      out.push(url);
    };
    add(s);
    try {
      const u = new URL(s);
      add(`${u.protocol}//${u.host}/`);
    } catch {
      /* ignore */
    }
  }
  return out;
}

function filterCookiesForTargetHost(cookies, targetUrl) {
  let targetHost = '';
  try {
    targetHost = new URL(targetUrl).hostname.replace(/^www\./, '').toLowerCase();
  } catch {
    return cookies;
  }
  if (!targetHost) return cookies;
  const filtered = (cookies || []).filter((c) => {
    const d = String(c.domain || '')
      .replace(/^\./, '')
      .toLowerCase();
    return !d || d === targetHost || d.endsWith(`.${targetHost}`) || targetHost.endsWith(d);
  });
  return filtered.length > 0 ? filtered : cookies;
}

/**
 * Opens a popup for captcha / login. Cookies are taken from the *target* site URL
 * (not only the final navigation host). When login is detected, a banner asks the
 * user to close the window.
 *
 * @param {string} targetUrl
 * @returns {Promise<{ cookies: object[], loginDetected: boolean }>}
 */
async function openLoginPopupAndGetCookies(targetUrl) {
  const target = String(targetUrl || '').trim();
  if (!target || !/^https?:\/\//i.test(target)) {
    throw new Error('targetUrl không hợp lệ.');
  }

  return new Promise((resolve, reject) => {
    const popup = new BrowserWindow({
      width: 1000,
      height: 800,
      show: true,
      webPreferences: {
        nodeIntegration: false,
        contextIsolation: true,
      },
    });

    const { app } = require('electron');
    const ua =
      app.userAgentFallback ||
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/119.0.0.0 Safari/537.36';
    popup.webContents.setUserAgent(ua);

    let settled = false;
    let loginDetected = false;
    let pollTimer = null;

    const stopPolling = () => {
      if (pollTimer) {
        clearInterval(pollTimer);
        pollTimer = null;
      }
    };

    const finish = async () => {
      if (settled) return;
      settled = true;
      stopPolling();
      try {
        let currentUrl = '';
        try {
          currentUrl = popup.webContents.getURL() || '';
        } catch {
          currentUrl = '';
        }
        const urls = uniqueHttpUrls(target, currentUrl);
        const cookies = await collectCookiesForUrls(session.defaultSession.cookies, urls);
        resolve({
          cookies: filterCookiesForTargetHost(cookies, target),
          loginDetected: Boolean(loginDetected),
        });
      } catch (error) {
        reject(error);
      } finally {
        try {
          if (typeof popup.isDestroyed === 'function' ? !popup.isDestroyed() : true) {
            popup.destroy();
          }
        } catch {
          /* ignore */
        }
      }
    };

    session.defaultSession.webRequest.onBeforeSendHeaders((details, callback) => {
      details.requestHeaders['User-Agent'] = ua;
      callback({ cancel: false, requestHeaders: details.requestHeaders });
    });

    popup.on('close', (event) => {
      event.preventDefault();
      finish();
    });

    const pollLogin = async () => {
      if (settled || loginDetected) return;
      try {
        if (typeof popup.isDestroyed === 'function' && popup.isDestroyed()) return;
        const ok = await popup.webContents.executeJavaScript(LOGIN_DETECT_JS, true);
        if (ok) {
          loginDetected = true;
          stopPolling();
          try {
            await popup.webContents.executeJavaScript(READY_BANNER_JS, true);
          } catch {
            /* ignore banner failures */
          }
        }
      } catch {
        /* page may be mid-navigation */
      }
    };

    const startPolling = () => {
      if (settled || pollTimer) return;
      pollLogin();
      pollTimer = setInterval(pollLogin, 1500);
      if (typeof pollTimer.unref === 'function') pollTimer.unref();
    };

    if (typeof popup.webContents.on === 'function') {
      popup.webContents.on('did-finish-load', () => {
        startPolling();
      });
    } else {
      startPolling();
    }

    popup.loadURL(target);
  });
}

module.exports = {
  openLoginPopupAndGetCookies,
  collectCookiesForUrls,
  uniqueHttpUrls,
  filterCookiesForTargetHost,
};
