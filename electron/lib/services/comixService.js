/**
 * Comix Service - Migrated to BaseConnectorService
 * Site: comix.to
 * 
 * Special features:
 * - FlareSolverr integration for Cloudflare bypass
 * - API-based chapter fetching with JSON endpoints
 * - Regex-based image extraction (not CSS selectors)
 * - Session management (cookies + user agent persistence)
 * 
 * Note: This connector extends BaseConnectorService directly (not HtmlConnectorService)
 * because it uses API calls and FlareSolverr, not standard HTML parsing.
 */
const cheerio = require('cheerio');
const fs = require('fs');
const path = require('path');
const { BaseConnectorService } = require('../base/BaseConnectorService');
const { USER_AGENT, resolveUrl, fetchHtml } = require('../utils/connector/htmlConnectorUtils');
const {
  signComixApiPath,
  decryptComixEncPayload,
  extractComixChapterId,
  buildComixChapterImageUrls,
} = require('../utils/connector/comixCrypto');
const { descrambleComixImageBuffer } = require('../utils/connector/comixDescramble');
const { formatChapterTitle } = require('../utils/core/mangaUtils');
const cookieManager = require('../utils/storage/cookieManager');
const logger = require('../utils/core/logger').createLogger('ComixChapters');

const DOMAIN = 'https://comix.to/';
const LABEL = 'Comix';

/**
 * Parse a "name=value; name2=value2" cookie string into a map.
 */
function parseCookieString(str) {
  const map = {};
  if (!str) return map;
  str.split(';').forEach((p) => {
    const idx = p.indexOf('=');
    if (idx < 0) return;
    const k = p.slice(0, idx).trim();
    const v = p.slice(idx + 1).trim();
    if (k) map[k] = v;
  });
  return map;
}

/**
 * Inject a merged cookie string into a BrowserWindow's session cookie jar.
 * Flare cookies come first; user-stored cookies override them so the authenticated
 * session (session, remember_web_*, cf_clearance) takes precedence.
 */
async function injectCookiesIntoSession(winRef) {
  const userCookieStr = cookieManager.getEffectiveCookie('comix');
  const merged = parseCookieString(userCookieStr);

  const names = Object.keys(merged);
  if (!names.length) {
    logger.warn('injectCookies: NO cookies to inject (no stored comix cookie)');
    return;
  }

  const ses = winRef.webContents.session;
  let okCount = 0;
  for (const [name, value] of Object.entries(merged)) {
    try {
      // Set proper cookie properties for Cloudflare cookies to work
      const cookieDetails = {
        url: 'https://comix.to',
        name,
        value,
        domain: '.comix.to',
        path: '/',
        secure: true,
        httpOnly: name === 'cf_clearance' || name === 'session', // cf_clearance and session should be httpOnly
        sameSite: 'no_restriction',
      };
      await ses.cookies.set(cookieDetails);
      okCount++;
    } catch (err) {
      logger.warn('injectCookies: failed to set ' + name + ': ' + err.message);
    }
  }
  logger.debug('injectCookies: set ' + okCount + '/' + names.length + ' cookies');
}

async function fetchComixHtmlAuthenticated(url) {
  return fetchHtml(url, {
    siteId: 'comix',
    requiresCookie: true,
    referer: DOMAIN,
  });
}

/**
 * Comix sometimes returns pure JSON, sometimes wrapped in HTML: <html>...<pre>{"status":200,...}</pre>.
 * FlareSolverr returns raw body — need to extract JSON before parsing.
 */
function parseComixApiJsonFromResponseBody(body) {
  const s = String(body || '').trim();
  if (!s) return null;
  if (s.startsWith('{') || s.startsWith('[')) {
    try {
      return JSON.parse(s);
    } catch {
      /* fall through */
    }
  }
  const pre = s.match(/<pre[^>]*>([\s\S]*?)<\/pre>/i);
  if (pre) {
    try {
      return JSON.parse(pre[1].trim());
    } catch {
      /* fall through */
    }
  }
  const first = s.indexOf('{');
  const last = s.lastIndexOf('}');
  if (first >= 0 && last > first) {
    try {
      return JSON.parse(s.slice(first, last + 1));
    } catch {
      /* */
    }
  }
  return null;
}

/**
 * JSON API (chapters)
 */
async function fetchComixJsonAuthenticated(apiUrl) {
  const fetched = await fetchHtml(apiUrl, {
    siteId: 'comix',
    requiresCookie: true,
    referer: DOMAIN,
    headers: { Accept: 'application/json' },
  });
  if (!fetched.ok) return { ok: false, error: fetched.error };
  
  const j = parseComixApiJsonFromResponseBody(fetched.html);
  if (!j) {
    return {
      ok: false,
      error: 'API không trả về JSON hợp lệ (kỳ vọng JSON hoặc HTML có <pre>JSON</pre>).',
    };
  }
  return { ok: true, json: j };
}

const TITLE_SLUG_RE = /\/title\/([^/]+)/;
const IMAGE_URL_RE =
  /https?:\/\/[^"'<>\s]+\.(webp|jpg|jpeg|png|gif)(?:[?&#][^"'<>\s]*)?/gi;
const IMAGE_INDEX_RE = /\/(\d+)\.(?:webp|jpg|jpeg|png|gif)/i;

function extractTitleSlug(url) {
  const m = String(url || '').match(TITLE_SLUG_RE);
  if (!m) return null;
  return m[1].split('/')[0];
}

function extractMangaIdFromSlug(titleSlug) {
  if (!titleSlug) return null;
  const dash = titleSlug.indexOf('-');
  return dash > 0 ? titleSlug.substring(0, dash) : titleSlug;
}

function isCoverOrThumb(url) {
  return String(url || '')
    .toLowerCase()
    .includes('static.comix.to');
}

function extractImageIndex(url) {
  const m = String(url).match(IMAGE_INDEX_RE);
  return m ? parseInt(m[1], 10) : 0;
}

function getFileExt(src) {
  const noQuery = String(src).split('?')[0];
  const seg = noQuery.split('/').pop() || '';
  const dot = seg.lastIndexOf('.');
  return dot > 0 ? seg.slice(dot + 1).toLowerCase() : 'webp';
}

/**
 * Get first URL from srcset (prefer full URL).
 */
function firstUrlFromSrcset(srcset) {
  if (!srcset || typeof srcset !== 'string') return '';
  const part = srcset.split(',')[0].trim();
  const url = part.split(/\s+/)[0];
  return url || '';
}

/**
 * Cover on comix.to: og:image, img itemprop, src/srcset, or regex static.comix (no @ — Java Comix.java).
 */
function extractComixCoverUrl(html, $) {
  const og =
    $('meta[property="og:image"]').attr('content') ||
    $('meta[property="og:image:url"]').attr('content') ||
    $('meta[name="twitter:image"]').attr('content') ||
    '';
  if (og && String(og).trim() && !String(og).includes('@')) {
    const u = String(og).trim();
    if (/^https?:\/\//i.test(u)) return u;
  }

  const imgSelectors = [
    'img[itemprop=image]',
    'img[itemProp=image]',
    'picture img[src*="comix"]',
    'img[src*="static.comix.to"]',
    'img[data-src*="static.comix.to"]',
    'img[alt][src*="static.comix"]',
    '.cover img',
    '[class*="cover"] img',
  ];
  for (const sel of imgSelectors) {
    const $img = $(sel).first();
    if (!$img.length) continue;
    let src =
      $img.attr('src') ||
      $img.attr('data-src') ||
      $img.attr('data-lazy-src') ||
      firstUrlFromSrcset($img.attr('srcset') || '');
    if (!src) continue;
    if (src.includes('@')) continue;
    if (src.startsWith('//')) src = `https:${src}`;
    else if (!/^https?:\/\//i.test(src)) src = resolveUrl(DOMAIN, src.replace(/^\//, ''));
    if (/\.(webp|jpe?g|png|gif)(\?|$)/i.test(src)) return src;
  }

  const re =
    /https?:\/\/[^"'<>\s]*static\.comix\.to[^"'<>\s]*\.(?:webp|jpe?g|png|gif)(?:\?[^"'<>\s]*)?/gi;
  let m;
  while ((m = re.exec(html)) !== null) {
    const u = m[0];
    if (!u.includes('@')) return u;
  }
  return '';
}

function pickCoverFromMangaApiJson(root) {
  const r = root && root.result && typeof root.result === 'object' ? root.result : root;
  if (!r || typeof r !== 'object') return '';
  /** GET /api/v2/manga/{hash_id} — e.g. yedvn: poster.large no @; small/medium have @100/@280 */
  const poster = r.poster;
  if (poster && typeof poster === 'object') {
    for (const k of ['large', 'original', 'medium', 'small']) {
      const v = poster[k];
      if (typeof v === 'string' && /^https?:\/\//i.test(v) && !v.includes('@')) return v;
    }
    for (const k of ['large', 'original', 'medium', 'small']) {
      const v = poster[k];
      if (typeof v === 'string' && /^https?:\/\//i.test(v)) return v;
    }
  }
  const tryStr = (v) => (typeof v === 'string' && /^https?:\/\//i.test(v) ? v : '');
  const keys = ['cover', 'thumbnail', 'cover_url', 'coverUrl', 'thumb_url', 'image'];
  for (const k of keys) {
    const v = r[k];
    const s = tryStr(v);
    if (s) return s;
    if (v && typeof v === 'object' && typeof v.url === 'string') {
      const u = tryStr(v.url);
      if (u) return u;
    }
  }
  return '';
}

/**
 * Manga page is SPA: FlareSolverr returns HTML before hydrate so no <img itemprop="image">.
 * API manga returns full JSON — scan recursively for static.comix.to URL (except @ thumbnail).
 */
function deepFindComixCoverInJson(node, depth = 0) {
  if (depth > 24) return '';
  if (typeof node === 'string') {
    const s = node.trim();
    if (
      /^https?:\/\//i.test(s) &&
      s.includes('static.comix.to') &&
      /\.(webp|jpe?g|png|gif)(\?|#|$)/i.test(s) &&
      !s.includes('@')
    ) {
      return s;
    }
    return '';
  }
  if (!node || typeof node !== 'object') return '';
  if (Array.isArray(node)) {
    for (const x of node) {
      const f = deepFindComixCoverInJson(x, depth + 1);
      if (f) return f;
    }
    return '';
  }
  for (const k of Object.keys(node)) {
    const f = deepFindComixCoverInJson(node[k], depth + 1);
    if (f) return f;
  }
  return '';
}

/**
 * Next.js embeds state in HTML — may have cover URL before SPA renders <img>.
 */
function extractComixCoverFromEmbeddedJson(html) {
  const m = html.match(/<script[^>]*id=["']__NEXT_DATA__["'][^>]*>([\s\S]*?)<\/script>/i);
  if (!m) return '';
  try {
    const data = JSON.parse(m[1]);
    return deepFindComixCoverInJson(data) || '';
  } catch {
    return '';
  }
}

async function fetchMangaFromPage(url) {
  const fetched = await fetchComixHtmlAuthenticated(url);
  if (!fetched.ok) {
    return { ok: false, error: fetched.error || 'HTTP error' };
  }
  const $ = cheerio.load(fetched.html);
  let title =
    $('h1.title').first().text().trim() ||
    $('.readbar-top h1.title').first().text().trim() ||
    $('h1').first().text().trim() ||
    '';
  if (!title) {
    title = $('title')
      .first()
      .text()
      .replace(/\s*-\s*Comix.*/i, '')
      .trim();
  }

  const titleSlug = extractTitleSlug(url);
  const mangaId = extractMangaIdFromSlug(titleSlug);

  let coverUrl = '';
  if (mangaId) {
    const tryApi = async (pathSegment) => {
      const apiUrl = `${DOMAIN}api/v1/manga/${pathSegment}`;
      const got = await fetchComixJsonAuthenticated(apiUrl);
      if (!got.ok) return '';
      const j = got.json;
      // v1 returns {status:"ok",...}; v2 (legacy) returned {status:200,...}
      if (j && j.status != null && j.status !== 'ok' && Number(j.status) !== 200) return '';
      return pickCoverFromMangaApiJson(j) || deepFindComixCoverInJson(j) || '';
    };
    coverUrl = await tryApi(mangaId);
    if (!coverUrl && titleSlug && titleSlug !== mangaId) {
      coverUrl = await tryApi(encodeURIComponent(titleSlug));
    }
  }
  if (!coverUrl) {
    coverUrl =
      extractComixCoverFromEmbeddedJson(fetched.html) || extractComixCoverUrl(fetched.html, $);
  }
  return { ok: true, title, coverUrl };
}

/**
 * In-page script (runs in the comix.to page context) that scrapes the server-rendered
 * chapter list from the DOM and walks the paginator, letting the site's own JS fetch
 * each page (it carries the security token). Returns an array of { href, num, group }.
 *
 * comix.to renders chapters directly into `.mchap-list`, so DOM scraping is far more
 * robust than intercepting the token-protected `/api/v1/.../chapters` endpoint (whose
 * response body is unreliable to read via CDP and whose token we cannot reproduce).
 */
const COMIX_SCRAPE_CHAPTERS_SCRIPT = `(async () => {
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const out = [];
  const seen = new Set();
  const firstHref = () => {
    const a = document.querySelector('.mchap-list .mchap-item a.mchap-row__primary');
    return a ? a.getAttribute('href') : null;
  };
  const scrape = () => {
    document.querySelectorAll('.mchap-list .mchap-item').forEach((li) => {
      const a = li.querySelector('a.mchap-row__primary');
      if (!a) return;
      const href = a.getAttribute('href') || '';
      if (!href || seen.has(href)) return;
      const chEl = a.querySelector('.mchap-row__ch');
      const num = chEl ? chEl.textContent.replace(/^Ch\\.?\\s*/i, '').trim() : '';
      const grpEl = li.querySelector('.mchap-row__group span, .mchap-row__uploader span');
      const group = grpEl ? grpEl.textContent.trim() : '';
      seen.add(href);
      out.push({ href, num, group });
    });
  };

  // Wait for the chapter list to render (server-rendered, but allow for hydration).
  for (let i = 0; i < 60 && !document.querySelector('.mchap-list .mchap-item'); i++) {
    await sleep(250);
  }
  if (!document.querySelector('.mchap-list .mchap-item')) {
    return { items: [], pages: 0, reason: 'no-chapter-list' };
  }
  scrape();

  // Walk pages by clicking the "Next page" control; the site fetches + re-renders.
  let pagesVisited = 1;
  let guard = 0;
  while (guard++ < 500) {
    let next = null;
    const navs = Array.from(document.querySelectorAll('.npager__nav'));
    for (const nav of navs) {
      const label = (nav.getAttribute('aria-label') || '').toLowerCase();
      if (label.includes('next') || label.includes('sau') || label.includes('tiếp')) {
        next = nav;
        break;
      }
      const svg = nav.innerHTML;
      // Next button has a single right-pointing arrow
      if (svg.includes('9 18 15 12 9 6') && !svg.includes('18 17')) {
        next = nav;
        break;
      }
    }
    if (!next) {
      next = document.querySelector('.npager__nav[aria-label="Next page"]') || document.querySelector('.npager__nav[aria-label="Trang sau"]');
    }
    
    // Fallback: if Next button is missing (comix.to bug near the end of list), 
    // click the exact next page number.
    if (!next) {
      const activeNum = document.querySelector('.npager__num.is-active');
      if (activeNum) {
        const nextNum = parseInt(activeNum.textContent.trim(), 10) + 1;
        const nums = Array.from(document.querySelectorAll('.npager__num'));
        next = nums.find(btn => parseInt(btn.textContent.trim(), 10) === nextNum);
      }
    }

    if (!next || next.disabled || next.getAttribute('aria-disabled') === 'true') break;
    
    const beforeHTML = document.querySelector('.mchap-list') ? document.querySelector('.mchap-list').innerHTML : '';
    next.click();
    let changed = false;
    for (let i = 0; i < 150; i++) {
      await sleep(200);
      const currentList = document.querySelector('.mchap-list');
      if (!currentList) continue;
      
      const currentHTML = currentList.innerHTML;
      const hasItems = currentList.querySelectorAll('.mchap-item').length > 0;
      
      if (currentHTML !== beforeHTML && hasItems) {
        changed = true;
        break;
      }
    }
    if (!changed) break;
    pagesVisited++;
    scrape();
  }
  return { items: out, pages: pagesVisited };
})()`;

/**
 * In-page script: Extract image URLs from DOM in correct page order.
 *
 * Strategy: Wait for all .rpage-page elements to have their img loaded,
 * then read src in DOM order (which is the correct reading order).
 * This solves scrambling because we get URLs in the order they appear in DOM,
 * not derived from a sequential pattern.
 */
const COMIX_SCRAPE_IMAGES_SCRIPT = `(async () => {
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  
  // Wait for React/Next.js to render the reader
  let pages = document.querySelectorAll('.rpage-page');
  let waitCount = 0;
  while (pages.length === 0 && waitCount < 60) {
    await sleep(500);
    pages = document.querySelectorAll('.rpage-page');
    waitCount++;
  }
  
  if (pages.length === 0) {
    return { urls: [], total: 0, source: 'error', reason: 'no-pages-after-wait' };
  }
  
  // Scroll down dynamically to trigger lazy load for all images
  let lastScrollY = -1;
  let stuckCount = 0;
  
  while (stuckCount < 25) {
    window.scrollBy(0, window.innerHeight * 0.8);
    await sleep(200);
    
    if (window.scrollY === lastScrollY) {
      stuckCount++;
    } else {
      stuckCount = 0;
      lastScrollY = window.scrollY;
    }
  }
  
  // Sweep back to top and bottom once more to ensure everything triggers
  window.scrollTo(0, 0);
  await sleep(300);
  window.scrollTo(0, document.body.scrollHeight);
  await sleep(300);
  
  const urls = [];
  document.querySelectorAll('.rpage-page').forEach(page => {
    const img = page.querySelector('img.rpage-page__img');
    if (img) {
      const src = img.src || img.getAttribute('src') || img.getAttribute('data-src') || '';
      if (src && /^https?:\\/\\//i.test(src)) {
        urls.push(src);
      }
    }
  });
  
  if (urls.length > 0) {
    // comix.to now injects ads or empty spacers with .rpage-page, so we can't strictly compare urls.length === pages.length
    return { urls, total: urls.length, source: 'dom-loaded-dynamic' };
  }
  
  return { urls: [], total: pages.length, source: 'error', reason: 'no-images-loaded' };
})()`;

/**
 * Fetch chapter image URLs via the signed /api/v1/chapters/{id} endpoint.
 * Prefer this over DOM scrape: the reader lazy-loads pages, so a hidden
 * BrowserWindow often sees 0 images even when the chapter has 100+ pages.
 * @param {string} chapterUrl
 * @returns {Promise<{ok: boolean, images?: Array<{imageUrl: string, ext: string, scramble?: boolean}>, error?: string}>}
 */
async function fetchComixImagesViaApi(chapterUrl) {
  const chapterId = extractComixChapterId(chapterUrl);
  if (!chapterId) {
    return { ok: false, error: 'Không parse được chapter id từ URL', images: [] };
  }

  const apiPath = `/chapters/${chapterId}`;
  const token = signComixApiPath(apiPath);
  const apiUrl = `${DOMAIN}api/v1/chapters/${chapterId}?_=${encodeURIComponent(token)}`;
  const cookieStr = cookieManager.getEffectiveCookie('comix') || '';
  const headers = {
    Accept: 'application/json',
    Referer: DOMAIN,
    'User-Agent': USER_AGENT,
  };
  if (cookieStr) headers.Cookie = cookieStr;

  let res;
  try {
    res = await fetch(apiUrl, { method: 'GET', headers, redirect: 'follow' });
  } catch (err) {
    return { ok: false, error: err.message || 'Network error', images: [] };
  }
  if (!res.ok) {
    return { ok: false, error: `HTTP ${res.status}`, images: [] };
  }

  let bodyText;
  try {
    bodyText = await res.text();
  } catch {
    return { ok: false, error: 'Không đọc được body API', images: [] };
  }

  let json;
  try {
    json = JSON.parse(bodyText);
  } catch {
    return { ok: false, error: 'API không trả JSON hợp lệ', images: [] };
  }

  let chapterResult = json;
  const isEncrypted = res.headers.get('x-enc') === '1' || (json && typeof json.e === 'string');
  if (isEncrypted) {
    if (!json || typeof json.e !== 'string') {
      return { ok: false, error: 'Thiếu payload mã hóa (e)', images: [] };
    }
    try {
      const plain = decryptComixEncPayload(json.e);
      const parsed = JSON.parse(plain);
      chapterResult =
        parsed && parsed.status === 'ok' && parsed.result && typeof parsed.result === 'object'
          ? parsed.result
          : parsed;
    } catch (err) {
      return { ok: false, error: 'Giải mã chapter API thất bại: ' + (err.message || err), images: [] };
    }
  } else if (json && json.status === 'ok' && json.result) {
    chapterResult = json.result;
  }

  const images = buildComixChapterImageUrls(chapterResult);
  if (!images.length) {
    return { ok: false, error: 'API không có pages', images: [] };
  }
  logger.info('IMAGES API ok chapterId=' + chapterId + ' urls=' + images.length);
  return { ok: true, images };
}

/**
 * Fetch chapter image URLs via a hidden Electron BrowserWindow.
 *
 * The reader renders images client-side (token-gated API + lazy load + canvas),
 * so raw HTML has none. We load the chapter page with cookies injected, let the
 * reader render, then derive the full image list from the DOM.
 * @param {string} chapterUrl
 * @returns {Promise<{ok: boolean, urls?: string[], error?: string}>}
 */
async function fetchComixImagesViaBrowser(chapterUrl) {
  logger.info('IMAGES START url=' + chapterUrl);
  
  let BrowserWindow;
  try {
    ({ BrowserWindow } = require('electron'));
  } catch {
    return { ok: false, error: 'BrowserWindow unavailable (not in Electron context)' };
  }

  const TIMEOUT_MS = 60000;

  return new Promise((resolve) => {
    let win = null;
    let settled = false;
    let mainTimeoutId = null;

    const finish = (result) => {
      if (settled) return;
      settled = true;
      logger.info('IMAGES FINISH ok=' + result.ok + ' urls=' + (result.urls ? result.urls.length : 0) +
        (result.error ? ' error=' + result.error : ''));
      if (mainTimeoutId) clearTimeout(mainTimeoutId);
      if (win && !win.isDestroyed()) {
        try {
          win.destroy();
        } catch {
          /* ignore */
        }
      }
      resolve(result);
    };

    mainTimeoutId = setTimeout(
      () => finish({ ok: false, error: 'Browser image fetch timed out' }),
      TIMEOUT_MS
    );

    try {
      win = new BrowserWindow({
        show: false,
        webPreferences: {
          nodeIntegration: false,
          contextIsolation: true,
          javascript: true,
        },
      });

      const userAgent = USER_AGENT;
      win.webContents.setUserAgent(userAgent);

      win.webContents.on('did-fail-load', (_event, errorCode, errorDescription) => {
        logger.error('IMAGES did-fail-load code=' + errorCode + ' desc=' + errorDescription);
        finish({ ok: false, error: `Page load failed: ${errorDescription}` });
      });

      win.webContents.on('did-finish-load', async () => {
        if (settled) return;
        const currentUrl = win.webContents.getURL();
        let pageTitle = '';
        try {
          pageTitle = await win.webContents.executeJavaScript('document.title');
        } catch {
          /* ignore */
        }
        const isChallenge = /just a moment|attention required|checking your browser/i.test(pageTitle);
        logger.info('IMAGES did-finish-load url=' + currentUrl + ' title="' + pageTitle + '"' +
          (isChallenge ? ' [CLOUDFLARE CHALLENGE]' : ''));
        if (isChallenge || !currentUrl.includes('/title/')) {
          return;
        }

        try {
          const result = await win.webContents.executeJavaScript(COMIX_SCRAPE_IMAGES_SCRIPT);
          const urls = (result && result.urls) || [];
          logger.info('IMAGES scrape result: source=' + (result && result.source) +
            ' total=' + (result && result.total) +
            ' urls=' + urls.length +
            (result && result.reason ? ' reason=' + result.reason : ''));
          if (!urls.length) {
            finish({ ok: false, error: 'No images found in reader (tried API + DOM fallback)' });
            return;
          }
          finish({ ok: true, urls });
        } catch (err) {
          finish({ ok: false, error: 'Image scrape failed: ' + err.message });
        }
      });

      (async () => {
        try {
          await injectCookiesIntoSession(win);
          win.loadURL(chapterUrl);
        } catch (err) {
          finish({ ok: false, error: err.message });
        }
      })();
    } catch (err) {
      finish({ ok: false, error: err.message });
    }
  });
}

/**
 * Fetch chapter list via a hidden Electron BrowserWindow by scraping the rendered DOM.
 *
 * comix.to removed /api/v2/ and gates the v1 chapters API behind a browser-generated
 * security token. Instead of fighting that token, we load the title page (cookies +
 * cf_clearance injected so Cloudflare passes) and scrape the chapter list the site
 * renders into the DOM, paging through the site's own paginator.
 */
async function fetchComixChaptersViaBrowser(titleUrl, titleSlug, mangaId) {
  logger.info('START url=' + titleUrl + ' slug=' + titleSlug + ' mangaId=' + mangaId);
  
  let BrowserWindow;
  try {
    ({ BrowserWindow } = require('electron'));
  } catch {
    logger.error('BrowserWindow unavailable (not in Electron context)');
    return { ok: false, error: 'BrowserWindow unavailable (not in Electron context)', chapters: [] };
  }

  const TIMEOUT_MS = 300000;

  const toAbsolute = (href) => {
    if (!href) return '';
    if (/^https?:\/\//i.test(href)) return href;
    return `${DOMAIN.replace(/\/$/, '')}/${String(href).replace(/^\//, '')}`;
  };

  const buildChapters = (rawItems) => {
    const seen = new Set();
    const chapters = [];
    for (const item of rawItems || []) {
      const url = toAbsolute(item && item.href);
      if (!url || seen.has(url)) continue;
      seen.add(url);
      const num = item && item.num ? String(item.num).trim() : '';
      const group = item && item.group ? ` [${String(item.group).trim()}]` : '';
      chapters.push({
        url,
        title: formatChapterTitle(`Ch. ${num}${group}`),
      });
    }
    chapters.sort((a, b) => {
      const na = parseFloat(a.title.replace(/^Ch\.\s*/i, '')) || -Infinity;
      const nb = parseFloat(b.title.replace(/^Ch\.\s*/i, '')) || -Infinity;
      return nb - na;
    });
    return chapters;
  };

  return new Promise((resolve) => {
    let win = null;
    let settled = false;
    let mainTimeoutId = null;

    const finish = (result) => {
      if (settled) return;
      settled = true;
      logger.info('FINISH ok=' + result.ok + ' chapters=' + (result.chapters ? result.chapters.length : 0) +
        (result.error ? ' error=' + result.error : ''));
      if (mainTimeoutId) clearTimeout(mainTimeoutId);
      if (win && !win.isDestroyed()) {
        try {
          win.destroy();
        } catch {
          /* ignore */
        }
      }
      resolve(result);
    };

    mainTimeoutId = setTimeout(
      () => finish({ ok: false, error: 'Browser chapter fetch timed out', chapters: [] }),
      TIMEOUT_MS
    );

    try {
      win = new BrowserWindow({
        show: false,
        webPreferences: {
          nodeIntegration: false,
          contextIsolation: true,
          javascript: true,
        },
      });

      const userAgent = USER_AGENT;
      win.webContents.setUserAgent(userAgent);
      logger.debug('Set User-Agent: ' + userAgent.slice(0, 50) + '...');

      win.webContents.on('did-fail-load', (_event, errorCode, errorDescription) => {
        logger.error('did-fail-load code=' + errorCode + ' desc=' + errorDescription);
        finish({ ok: false, error: `Page load failed: ${errorDescription}`, chapters: [] });
      });

      win.webContents.on('did-finish-load', async () => {
        if (settled) return;
        const currentUrl = win.webContents.getURL();
        let pageTitle = '';
        try {
          pageTitle = await win.webContents.executeJavaScript('document.title');
        } catch {
          /* ignore */
        }
        const isChallenge = /just a moment|attention required|checking your browser/i.test(pageTitle);
        logger.info('did-finish-load url=' + currentUrl + ' title="' + pageTitle + '"' +
          (isChallenge ? ' [CLOUDFLARE CHALLENGE]' : ''));
        if (isChallenge || !currentUrl.includes('/title/')) {
          // Wait for Cloudflare/SPA to settle, then the next did-finish-load handles it.
          return;
        }

        try {
          const result = await win.webContents.executeJavaScript(COMIX_SCRAPE_CHAPTERS_SCRIPT);
          const rawItems = (result && result.items) || [];
          logger.info('DOM scrape: pagesVisited=' + (result && result.pages) +
            ' rawItems=' + rawItems.length +
            (result && result.reason ? ' reason=' + result.reason : ''));
          const chapters = buildChapters(rawItems);
          if (chapters.length === 0) {
            finish({ ok: false, error: 'No chapters found in DOM', chapters: [] });
            return;
          }
          finish({ ok: true, chapters });
        } catch (err) {
          finish({ ok: false, error: 'DOM scrape failed: ' + err.message, chapters: [] });
        }
      });

      // Inject FlareSolverr + user cookies before loading so Cloudflare sees a valid
      // cf_clearance and the page loads directly instead of showing a JS challenge.
      (async () => {
        try {
          await injectCookiesIntoSession(win);
          win.loadURL(titleUrl);
        } catch (err) {
          finish({ ok: false, error: err.message, chapters: [] });
        }
      })();
    } catch (err) {
      finish({ ok: false, error: err.message, chapters: [] });
    }
  });
}

async function fetchChaptersList(mangaUrl) {
  const titleSlug = extractTitleSlug(mangaUrl);
  const mangaId = extractMangaIdFromSlug(titleSlug);
  if (!titleSlug || !mangaId) {
    return { ok: false, error: 'Không parse được slug/ID từ URL.', chapters: [] };
  }
  // comix.to removed /api/v2/; v1 chapters endpoint requires a browser-generated
  // security token — use a hidden BrowserWindow to intercept the real API response
  const result = await fetchComixChaptersViaBrowser(mangaUrl, titleSlug, mangaId);
  return { ok: true, chapters: result.chapters || [] };
}

/**
 * Comix Service extending BaseConnectorService.
 * Uses FlareSolverr for Cloudflare bypass and API calls for chapter fetching.
 */
class ComixService extends BaseConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'comix',
      requiresCookie: true,
    });
  }

  /**
   * Load manga information from URL.
   * Uses FlareSolverr and API calls.
   */
  async load(url) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };
    const meta = await fetchMangaFromPage(trimmed);
    if (!meta.ok || !meta.title) {
      return { ok: false, error: meta.error || 'Không đọc được trang truyện.' };
    }
    const ch = await fetchChaptersList(trimmed);
    return {
      ok: true,
      manga: {
        title: meta.title,
        coverUrl: meta.coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'comix',
        sourceLabel: 'Comix',
      },
      chapters: ch.chapters || [],
    };
  }

  /**
   * Fetch chapter images from chapter URL.
   *
   * Primary: signed /api/v1/chapters/{id} (full page list, no lazy-load gaps).
   * Fallback: BrowserWindow DOM scrape, then regex over HTML.
   */
  async fetchChapterImages(chapterUrl, referer) {
    const apiResult = await fetchComixImagesViaApi(chapterUrl);
    if (apiResult.ok && apiResult.images && apiResult.images.length > 0) {
      return apiResult.images.map((item) => ({
        imageUrl: item.imageUrl,
        // Descramble output is webp; keep CDN ext for non-scramble pages.
        ext: item.scramble ? 'webp' : item.ext || getFileExt(item.imageUrl),
        scramble: !!item.scramble,
      }));
    }
    logger.warn('IMAGES API path empty, falling back to browser: ' +
      (apiResult.error || 'no urls'));

    const browserResult = await fetchComixImagesViaBrowser(chapterUrl);
    if (browserResult.ok && browserResult.urls.length > 0) {
      return browserResult.urls.map((imageUrl) => ({
        imageUrl,
        ext: getFileExt(imageUrl),
      }));
    }
    logger.warn('IMAGES browser path empty, falling back to regex: ' +
      (browserResult.error || 'no urls'));

    const fetched = await fetchComixHtmlAuthenticated(chapterUrl);
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error || 'HTTP error'}`);
    }
    const html = fetched.html;
    const urls = [];
    const seen = new Set();
    let m;
    const re = new RegExp(IMAGE_URL_RE.source, 'gi');
    while ((m = re.exec(html)) !== null) {
      const u = m[0];
      if (isCoverOrThumb(u)) continue;
      if (seen.has(u)) continue;
      seen.add(u);
      urls.push(u);
    }
    urls.sort((a, b) => extractImageIndex(a) - extractImageIndex(b));

    // Convert to format expected by BaseConnectorService
    return urls.map((imageUrl) => ({
      imageUrl,
      ext: getFileExt(imageUrl),
    }));
  }

  /**
   * Download image; descramble tile-shuffled pages using CDN scramble headers.
   */
  async downloadImageWithRetry(imageUrl, filePath, headers, maxAttempts = 3, imageInfo = {}, shouldAbort) {
    if (!imageInfo || !imageInfo.scramble) {
      return super.downloadImageWithRetry(imageUrl, filePath, headers, maxAttempts, imageInfo, shouldAbort);
    }

    const IMAGE_FETCH_TIMEOUT_MS = 30_000;
    let lastError = '';
    for (let attempt = 1; attempt <= maxAttempts; attempt++) {
      if (typeof shouldAbort === 'function' && shouldAbort()) {
        return { ok: false, aborted: true };
      }
      const ac = new AbortController();
      const timer = setTimeout(() => ac.abort(), IMAGE_FETCH_TIMEOUT_MS);
      try {
        const res = await fetch(imageUrl, {
          headers: headers || this.getImageHeaders(DOMAIN),
          redirect: 'follow',
          signal: ac.signal,
        });
        if (!res.ok) {
          lastError = `HTTP ${res.status}`;
          continue;
        }
        const rawBuf = Buffer.from(await res.arrayBuffer());
        if (!rawBuf.length) {
          lastError = 'empty body';
          continue;
        }
        const fixedBuf = await descrambleComixImageBuffer(rawBuf, {
          hash: res.headers.get('x-scramble-hash'),
          seed: res.headers.get('x-scramble-seed'),
          grid: res.headers.get('x-scramble-grid'),
          algo: res.headers.get('x-scramble-algo'),
        });
        fs.mkdirSync(path.dirname(filePath), { recursive: true });
        fs.writeFileSync(filePath, fixedBuf);
        return { ok: true, fileSize: fixedBuf.length };
      } catch (err) {
        lastError = err && err.message ? err.message : String(err);
      } finally {
        clearTimeout(timer);
      }
      if (attempt < maxAttempts) {
        await new Promise((r) => setTimeout(r, 1000));
      }
    }
    logger.warn('IMAGES scramble download failed: ' + lastError);
    return { ok: false, error: lastError || 'scramble download failed' };
  }
}

// Create singleton instance
const service = new ComixService();

/**
 * Load manga information from URL.
 * @param {string} url - Manga URL
 * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
 */
function load(url) {
  return service.load(url);
}

/**
 * Download a chapter.
 * @param {object} payload - Download configuration
 * @param {string} [connector] - Connector label override
 * @returns {Promise<{ok: boolean, successCount?: number, totalPages?: number, failedPageIndices?: array, skipped?: boolean, aborted?: boolean, error?: string}>}
 */
function downloadChapter(payload, connector) {
  return service.downloadChapter(payload, connector || LABEL);
}

function fetchChapterImages(url, ref) {
  return service.fetchChapterImages(url, ref);
}

module.exports = {
  DOMAIN,
  LABEL,
  load,
  downloadChapter,
  fetchChapterImages,
};
