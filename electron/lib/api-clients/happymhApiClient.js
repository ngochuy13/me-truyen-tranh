/**
 * HappyMH API client — Cloudflare via Electron BrowserWindow, chapter/images via v2 APIs.
 */
const { mergeCookieHeaders } = require('./flareCookieSession');
const {
  buildGaCookieValue,
  extractMangaCode,
  parseChapterIds,
  decodeScans,
  parseScanPages,
} = require('../utils/connector/happymhDecoder');
const { formatChapterTitle } = require('../utils/core/mangaUtils');
const logger = require('../utils/core/logger').createLogger('HappyMH');

const SITE_ORIGIN = 'https://m.happymh.com';
const LABEL = 'HappyMH';
const BROWSER_USER_AGENT =
  'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

/** @type {{ userAgent: string, cookieHeader: string }} */
let browser_session = { userAgent: BROWSER_USER_AGENT, cookieHeader: '' };

function isChallengeTitle(title) {
  if (!title || typeof title !== 'string') return true;
  return /just a moment|attention required|checking your browser|please wait/i.test(title);
}

/**
 * Load URL in hidden BrowserWindow, wait out Cloudflare, run extract script.
 * @param {string} page_url
 * @param {string} extract_script
 * @param {object} [options]
 */
async function fetchViaBrowser(page_url, extract_script, options = {}) {
  const timeout_ms = options.timeout || 90000;
  const wait_after_load_ms = options.waitAfterLoad || 2500;

  let BrowserWindow;
  try {
    ({ BrowserWindow } = require('electron'));
  } catch {
    return { ok: false, error: 'BrowserWindow không khả dụng (không chạy trong Electron).' };
  }

  return new Promise((resolve) => {
    let win = null;
    let settled = false;
    let main_timeout_id = null;

    const finish = (result) => {
      if (settled) return;
      settled = true;
      if (main_timeout_id) clearTimeout(main_timeout_id);
      if (win && typeof win.isDestroyed === 'function' && !win.isDestroyed()) {
        captureSessionCookies(win).finally(() => {
          try {
            win.destroy();
          } catch {
            /* ignore */
          }
        });
      }
      resolve(result);
    };

    main_timeout_id = setTimeout(() => {
      finish({
        ok: false,
        error: `Timeout sau ${timeout_ms / 1000}s — Cloudflare challenge không giải được hoặc trang load quá lâu.`,
      });
    }, timeout_ms);

    try {
      win = new BrowserWindow({
        show: false,
        width: 1280,
        height: 900,
        webPreferences: {
          nodeIntegration: false,
          contextIsolation: true,
          javascript: true,
        },
      });

      win.webContents.setUserAgent(BROWSER_USER_AGENT);

      win.webContents.on('did-fail-load', (_event, error_code, error_description) => {
        // -3 is aborted (navigation), ignore during CF redirects
        if (error_code === -3) return;
        finish({ ok: false, error: `Không tải được trang: ${error_description} (${error_code})` });
      });

      win.webContents.on('did-finish-load', async () => {
        if (settled) return;

        let page_title = '';
        try {
          page_title = await win.webContents.executeJavaScript('document.title');
        } catch {
          /* ignore */
        }

        let is_challenge = isChallengeTitle(page_title);
        if (!is_challenge) {
          try {
            is_challenge = await win.webContents.executeJavaScript(`
              (() => {
                const html = document.documentElement.innerHTML || '';
                const title = document.title || '';
                if (html.includes('cf-browser-verification')) return true;
                if (/cf_chl_/i.test(html) && /just a moment|checking your browser|please wait/i.test(title)) return true;
                if (html.includes('Sorry, you have been blocked')) return true;
                return false;
              })()
            `);
          } catch {
            /* ignore */
          }
        }

        if (is_challenge) {
          logger.info('Cloudflare challenge — waiting for solve');
          return;
        }

        await new Promise((r) => setTimeout(r, wait_after_load_ms));
        if (settled) return;

        try {
          const data = await win.webContents.executeJavaScript(extract_script);
          finish({ ok: true, data });
        } catch (err) {
          finish({ ok: false, error: 'Lỗi khi trích xuất dữ liệu: ' + (err?.message || err) });
        }
      });

      win.loadURL(page_url);
    } catch (err) {
      finish({ ok: false, error: 'BrowserWindow error: ' + (err?.message || err) });
    }
  });
}

async function captureSessionCookies(win) {
  try {
    const session_cookies = await win.webContents.session.cookies.get({ domain: '.happymh.com' });
    const host_cookies = await win.webContents.session.cookies.get({ domain: 'm.happymh.com' });
    const all_cookies = [...session_cookies, ...host_cookies];
    if (all_cookies.length === 0) return;
    const seen = new Set();
    const parts = [];
    for (const cookie of all_cookies) {
      const key = `${cookie.name}=${cookie.value}`;
      if (seen.has(key)) continue;
      seen.add(key);
      parts.push(key);
    }
    browser_session.cookieHeader = mergeCookieHeaders(browser_session.cookieHeader, parts.join('; '));
    browser_session.userAgent = BROWSER_USER_AGENT;
  } catch (err) {
    logger.warn('Failed to capture session cookies: ' + (err?.message || err));
  }
}

function buildLoadScript() {
  return `
    (async () => {
      const manga_code = (location.pathname.split('/').filter(Boolean).pop() || '').trim();
      const title =
        (document.querySelector('div.mg-property > h2.mg-title') &&
          document.querySelector('div.mg-property > h2.mg-title').textContent.trim()) ||
        (document.querySelector('h2') && document.querySelector('h2').textContent.trim()) ||
        '';
      const cover_el = document.querySelector('div.mg-cover mip-img, div.mg-cover img, meta[property="og:image"]');
      let cover_url = '';
      if (cover_el) {
        cover_url =
          cover_el.getAttribute('src') ||
          cover_el.getAttribute('content') ||
          cover_el.getAttribute('data-src') ||
          '';
      }

      async function fetch_chapter_page(page) {
        const request_id = String(Date.now()) + '-' + page;
        const api_url =
          '/v2.0/apis/manga/chapterByPage?code=' +
          encodeURIComponent(manga_code) +
          '&lang=cn&order=asc&page=' +
          page +
          '&_t=' +
          request_id;
        const response = await fetch(api_url, {
          headers: {
            Accept: 'application/json, text/plain, */*',
            'X-Requested-With': 'XMLHttpRequest',
            'X-Requested-Id': request_id,
          },
          credentials: 'include',
        });
        return response.json();
      }

      const first = await fetch_chapter_page(1);
      if (!first || first.msg !== 'success' || !first.data) {
        return {
          title,
          coverUrl: cover_url,
          manga_code,
          error: (first && (first.msg || first.message)) || 'chapterByPage failed',
          chapters: [],
        };
      }

      const items = Array.isArray(first.data.items) ? first.data.items.slice() : [];
      const chunk_size = items.length;
      const total = typeof first.data.total === 'number' ? first.data.total : items.length;
      const total_pages = chunk_size > 0 ? Math.ceil(total / chunk_size) : 1;

      for (let page = 2; page <= total_pages; page++) {
        const page_json = await fetch_chapter_page(page);
        const page_items = page_json && page_json.data && page_json.data.items;
        if (Array.isArray(page_items)) items.push.apply(items, page_items);
      }

      return {
        title,
        coverUrl: cover_url,
        manga_code,
        chapters: items.map(function (item) {
          return { id: item.id, title: item.chapterName || String(item.id) };
        }),
      };
    })()
  `;
}

function buildReadingScript(manga_code, chapter_id, ga_cookie_value) {
  const safe_code = JSON.stringify(manga_code);
  const safe_cid = JSON.stringify(chapter_id);
  const safe_cookie = JSON.stringify(ga_cookie_value);
  return `
    (async () => {
      const manga_code = ${safe_code};
      const chapter_id = ${safe_cid};
      document.cookie = '_ga_HVJMXGJXFJ=' + ${safe_cookie} + '; path=/; max-age=31536000';
      const request_id = String(Date.now());
      const api_url =
        '/v2.0/apis/manga/reading?code=' +
        encodeURIComponent(manga_code) +
        '&cid=' +
        encodeURIComponent(chapter_id) +
        '&v=v4.300102&_t=' +
        request_id;
      const response = await fetch(api_url, {
        headers: {
          Accept: 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          'X-Requested-Id': request_id,
          Referer: 'https://m.happymh.com/mangaread/' + manga_code + '/' + chapter_id,
        },
        credentials: 'include',
      });
      const json = await response.json();
      return {
        msg: json && json.msg,
        isEncode: !!(json && json.data && json.data.isEncode),
        scans: json && json.data ? json.data.scans : null,
      };
    })()
  `;
}

class HappymhApiClient {
  getSession() {
    return browser_session;
  }

  /**
   * @param {string} url
   * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
   */
  async load(url) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };

    const manga_code = extractMangaCode(trimmed);
    if (!manga_code) {
      return { ok: false, error: 'URL HappyMH không hợp lệ. Dùng dạng https://m.happymh.com/manga/{code}' };
    }

    const manga_url = `${SITE_ORIGIN}/manga/${manga_code}`;
    logger.info('Loading manga via BrowserWindow: ' + manga_url);
    const result = await fetchViaBrowser(manga_url, buildLoadScript(), {
      timeout: 90000,
      waitAfterLoad: 2500,
    });

    if (!result.ok) {
      return { ok: false, error: result.error || 'Không tải được trang truyện.' };
    }

    const data = result.data || {};
    const title = String(data.title || '').trim();
    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }
    if (data.error && (!data.chapters || data.chapters.length === 0)) {
      return { ok: false, error: 'Không lấy được danh sách chương: ' + data.error };
    }

    const chapters = (data.chapters || []).map((ch) => ({
      url: `${SITE_ORIGIN}/mangaread/${manga_code}/${ch.id}`,
      title: formatChapterTitle(ch.title),
    }));

    if (chapters.length === 0) {
      return { ok: false, error: 'Không tìm thấy chương nào.' };
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl: String(data.coverUrl || '').trim(),
        mangaUrl: manga_url,
        mangaId: manga_code,
        siteId: 'happymh',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * @param {string} chapter_url
   * @returns {Promise<Array<{imageUrl: string, ext: string}>>}
   */
  async fetchChapterImages(chapter_url) {
    const ids = parseChapterIds(chapter_url);
    if (!ids) {
      throw new Error('URL chương HappyMH không hợp lệ.');
    }

    const manga_page = `${SITE_ORIGIN}/manga/${ids.manga_code}`;
    const ga_cookie_value = buildGaCookieValue();
    logger.info(`Fetching reading API for ${ids.manga_code}/${ids.chapter_id}`);

    const result = await fetchViaBrowser(
      manga_page,
      buildReadingScript(ids.manga_code, ids.chapter_id, ga_cookie_value),
      { timeout: 90000, waitAfterLoad: 1500 }
    );

    if (!result.ok) {
      throw new Error(result.error || 'Không tải được trang chương.');
    }

    const payload = result.data || {};
    if (payload.msg && payload.msg !== 'success') {
      throw new Error('Reading API: ' + payload.msg);
    }
    if (!payload.scans) {
      throw new Error('Reading API không trả scans.');
    }

    let decoded_json = payload.scans;
    if (payload.isEncode) {
      decoded_json = decodeScans(payload.scans);
    } else if (typeof payload.scans !== 'string' || !payload.scans.trim().startsWith('[')) {
      // Already a JSON string when not encoded
      decoded_json = typeof payload.scans === 'string' ? payload.scans : JSON.stringify(payload.scans);
    }

    const pages = parseScanPages(decoded_json);
    if (pages.length === 0) {
      throw new Error('Không có ảnh trong chương.');
    }
    return pages;
  }
}

module.exports = {
  HappymhApiClient,
  SITE_ORIGIN,
  LABEL,
  getBrowserSession: () => browser_session,
  // exported for tests
  buildLoadScript,
  buildReadingScript,
};
