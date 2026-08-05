const fs = require('fs');
const path = require('path');
const { runStripDescramble } = require('../utils/drmHeavyWorkerPool');
const pLimit = require('p-limit');
const {
  getImageRefererForUrl,
  CUUTRUYEN_IMAGE_REFERER,
} = require('../utils/connector/connectorReferer');
const flareSolverr = require('./flareSolverr');
const { cookiesToHeader } = require('./flareCookieSession');

/** Domain chính: cuutruyen.net; nettrom/hetcuutruyen là mirror fallback. */
const CUUTRUYEN_SITE_CONFIG = [
  { origin: 'https://cuutruyen.net', apiBase: 'https://cuutruyen.net/api/v2' },
  { origin: 'https://nettrom.com', apiBase: 'https://nettrom.com/api/v2' },
  { origin: 'https://hetcuutruyen.net', apiBase: 'https://hetcuutruyen.net/api/v2' },
];

const NETTROM_ORIGIN = 'https://nettrom.com';
const HETCUUTRUYEN_ORIGIN = 'https://hetcuutruyen.net';

const CUUTRUYEN_SITE_ORIGINS = CUUTRUYEN_SITE_CONFIG.map((c) => c.origin);
const CUUTRUYEN_API_BASES = CUUTRUYEN_SITE_CONFIG.map((c) => c.apiBase);
const API_BASE = CUUTRUYEN_API_BASES[0];
const XOR_KEY = '3141592653589793';

/** CuuTruyen CDN alias → B2 direct (DNS for storage-ct.lrclib.net removed ~Aug 2026). */
const CUUTRUYEN_CDN_REWRITES = [
  { from: 'storage-ct.lrclib.net', to: 'f000.backblazeb2.com' },
];

function rewriteCuuTruyenImageUrl(imageUrl) {
  if (!imageUrl) return imageUrl;
  for (const { from, to } of CUUTRUYEN_CDN_REWRITES) {
    if (imageUrl.includes(from)) {
      return imageUrl.replace(from, to);
    }
  }
  return imageUrl;
}

const USER_AGENT =
  'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

const CF_STORE_FILENAME = 'cuutruyen-cf-sessions.json';
/** cf_clearance thường sống vài giờ; 6h là buffer hợp lý trước khi bỏ cookie disk. */
const CF_COOKIE_TTL_MS = 6 * 60 * 60 * 1000;

/** Per-host Cloudflare session (cookies + UA from FlareSolverr) — avoids repeated 60s browser solves. */
const cfSessionsByHost = new Map();

/** API base that last returned JSON — try first on later calls in this process. */
let cachedWorkingApiBase = null;

let cfStorePath = null;
let cfStoreHydrated = false;

function hydrateCfStoreFromDisk() {
  if (cfStoreHydrated) return;
  cfStoreHydrated = true;
  if (!cfStorePath) return;
  try {
    const raw = fs.readFileSync(cfStorePath, 'utf8');
    const data = JSON.parse(raw);
    if (data.cachedWorkingApiBase) {
      cachedWorkingApiBase = data.cachedWorkingApiBase;
    }
    const hosts = data.hosts && typeof data.hosts === 'object' ? data.hosts : {};
    const now = Date.now();
    for (const [host, entry] of Object.entries(hosts)) {
      if (!entry || !entry.cookieHeader) continue;
      const savedAt = Number(entry.savedAt) || 0;
      if (savedAt && now - savedAt > CF_COOKIE_TTL_MS) continue;
      cfSessionsByHost.set(host, {
        userAgent: entry.userAgent || USER_AGENT,
        cookieHeader: entry.cookieHeader,
        savedAt: savedAt || now,
      });
    }
  } catch (err) {
    if (err.code !== 'ENOENT' && !(err instanceof SyntaxError)) {
      throw err;
    }
  }
}

function persistCfStoreToDisk() {
  if (!cfStorePath) return;
  const hosts = {};
  for (const [host, session] of cfSessionsByHost.entries()) {
    if (!session.cookieHeader) continue;
    hosts[host] = {
      userAgent: session.userAgent || USER_AGENT,
      cookieHeader: session.cookieHeader,
      savedAt: session.savedAt || Date.now(),
    };
  }
  const payload = { cachedWorkingApiBase, hosts };
  fs.mkdirSync(path.dirname(cfStorePath), { recursive: true });
  fs.writeFileSync(cfStorePath, JSON.stringify(payload, null, 2), 'utf8');
}

/**
 * Load/save CF clearance cookies (survives app restart — truyện 2+ thường không cần Flare lại).
 * @param {string} userDataPath Electron userData directory
 */
function initCfPersistence(userDataPath) {
  cfStorePath = path.join(String(userDataPath), CF_STORE_FILENAME);
  hydrateCfStoreFromDisk();
}

/** @internal test helper */
function __resetCfPersistenceForTests() {
  cfSessionsByHost.clear();
  cachedWorkingApiBase = null;
  cfStorePath = null;
  cfStoreHydrated = false;
}

function hostFromApiUrl(apiUrl) {
  try {
    return new URL(String(apiUrl).trim()).hostname.toLowerCase();
  } catch {
    return '';
  }
}

function getCfSession(host) {
  hydrateCfStoreFromDisk();
  const key = host || '__default__';
  if (!cfSessionsByHost.has(key)) {
    cfSessionsByHost.set(key, { userAgent: USER_AGENT, cookieHeader: '', savedAt: 0 });
  }
  return cfSessionsByHost.get(key);
}

function applyFlareSolution(apiUrl, solution) {
  if (!solution) return;
  const session = getCfSession(hostFromApiUrl(apiUrl));
  if (solution.userAgent) session.userAgent = solution.userAgent;
  if (Array.isArray(solution.cookies) && solution.cookies.length) {
    const ch = cookiesToHeader(solution.cookies);
    session.cookieHeader = session.cookieHeader ? `${session.cookieHeader}; ${ch}` : ch;
    session.savedAt = Date.now();
    persistCfStoreToDisk();
  }
}

function getCuuTruyenOriginFromUrl(urlString) {
  if (!urlString) return CUUTRUYEN_SITE_ORIGINS[0];
  try {
    const host = new URL(String(urlString).trim()).hostname.toLowerCase();
    for (const origin of CUUTRUYEN_SITE_ORIGINS) {
      const ch = new URL(origin).hostname.toLowerCase();
      if (host === ch || host.endsWith(`.${ch}`)) return origin;
    }
  } catch {
    /* */
  }
  return CUUTRUYEN_SITE_ORIGINS[0];
}

function buildCuuTruyenApiRequestHeaders(apiUrl) {
  let origin = CUUTRUYEN_SITE_ORIGINS[0];
  try {
    const u = new URL(apiUrl);
    origin = `${u.protocol}//${u.host}`;
  } catch {
    /* */
  }
  const session = getCfSession(hostFromApiUrl(apiUrl));
  const headers = {
    Accept: 'application/json, text/plain, */*',
    'User-Agent': session.userAgent || USER_AGENT,
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7',
    Referer: `${origin}/`,
    Origin: origin,
    'Sec-Fetch-Dest': 'empty',
    'Sec-Fetch-Mode': 'cors',
    'Sec-Fetch-Site': 'same-origin',
  };
  if (session.cookieHeader) {
    headers.Cookie = session.cookieHeader;
  }
  return headers;
}

function isCloudflareLikeHtml(text) {
  const s = String(text || '').slice(0, 12000);
  if (!s.trim()) return false;
  const t = s.trim();
  if (t.startsWith('{') || t.startsWith('[')) return false;
  return /cf-ray|__cf_chl|cloudflare|Just a moment|challenge-platform|cdn-cgi\/challenge/i.test(s);
}

function extractJsonStringFromMixedBody(text) {
  const raw = String(text || '').trim();
  if (!raw) return null;
  if (raw.startsWith('{') || raw.startsWith('[')) return raw;
  const pre = raw.match(/<pre[^>]*>([\s\S]*?)<\/pre>/i);
  if (pre) {
    const inner = pre[1].trim();
    if (inner.startsWith('{') || inner.startsWith('[')) return inner;
  }
  const first = raw.indexOf('{');
  const last = raw.lastIndexOf('}');
  if (first >= 0 && last > first) {
    const slice = raw.slice(first, last + 1);
    try {
      JSON.parse(slice);
      return slice;
    } catch {
      /* */
    }
  }
  return null;
}

function flareErrorToHint(flareError) {
  if (!flareError) return null;
  const s = String(flareError);
  if (/ECONNREFUSED|connect|Không kết nối được FlareSolverr/i.test(s)) {
    return 'FlareSolverr chưa chạy — không vượt được Cloudflare. Chạy: docker run -d -p 8191:8191 ghcr.io/flaresolverr/flaresolverr:latest (hoặc FLARESOLVERR_URL).';
  }
  return `FlareSolverr: ${s}`;
}

/** Quick fail when probing mirrors that should not trigger FlareSolverr. */
const API_PROBE_FETCH_TIMEOUT_MS = 10000;

function jsonBodyFromHttpResponse(code, text) {
  if (code < 200 || code >= 300) return null;
  const t = String(text || '').trim();
  if (t.startsWith('{') || t.startsWith('[')) return text;
  return extractJsonStringFromMixedBody(text);
}

async function fetchApiUrlText(apiUrl, timeoutMs) {
  const headers = buildCuuTruyenApiRequestHeaders(apiUrl);
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(apiUrl, { headers, signal: controller.signal });
    const text = await res.text();
    return { code: res.status, text };
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Solve CF on site origin (faster than API path), then fetch API with clearance cookies.
 */
async function tryFlareSolverrForCuuTruyenJson(apiUrl) {
  let originUrl = apiUrl;
  try {
    originUrl = `${new URL(apiUrl).origin}/`;
  } catch {
    /* keep apiUrl */
  }
  const r = await flareSolverr.requestGet(originUrl);
  if (!r.ok) {
    return { body: null, flareError: r.error };
  }
  applyFlareSolution(apiUrl, r.solution);

  try {
    const { code, text } = await fetchApiUrlText(
      apiUrl,
      flareSolverr.DEFAULT_MAX_TIMEOUT_MS || 60000
    );
    const body = jsonBodyFromHttpResponse(code, text);
    if (body) {
      return { body, flareError: null };
    }
  } catch {
    /* fall through to Flare response body */
  }

  const raw = r.solution.response != null ? String(r.solution.response) : '';
  const direct = raw.trim();
  if (direct.startsWith('{') || direct.startsWith('[')) {
    return { body: raw, flareError: null };
  }
  const extracted = extractJsonStringFromMixedBody(raw);
  if (extracted) {
    return { body: extracted, flareError: null };
  }
  return { body: null, flareError: 'FlareSolverr trả body không phải JSON hợp lệ.' };
}

/**
 * Gọi API JSON — fetch thường trước; nếu không có JSON (Cloudflare/HTML/lỗi HTTP) thì fallback FlareSolverr.
 * @param {string} apiUrl
 * @param {{ allowFlare?: boolean }} [options]  false = mirror probe only (no 60s Flare wait)
 */
async function fetchCuuTruyenApiUrl(apiUrl, options = {}) {
  const allowFlare = options.allowFlare !== false;
  const fetchTimeoutMs = allowFlare ? 60000 : API_PROBE_FETCH_TIMEOUT_MS;
  let lastFlareHint = null;

  async function tryFlareOnce() {
    if (!allowFlare) return null;
    const ft = await tryFlareSolverrForCuuTruyenJson(apiUrl);
    if (ft.body) {
      return { statusCode: 200, body: ft.body, failureHint: null };
    }
    lastFlareHint = flareErrorToHint(ft.flareError);
    return null;
  }

  let code = -1;
  let text = '';
  try {
    const got = await fetchApiUrlText(apiUrl, fetchTimeoutMs);
    code = got.code;
    text = got.text;
  } catch {
    const flare = await tryFlareOnce();
    if (flare) return flare;
    return {
      statusCode: -1,
      body: null,
      failureHint: lastFlareHint || 'Lỗi mạng (fetch).',
    };
  }

  const body = jsonBodyFromHttpResponse(code, text);
  if (body) {
    return { statusCode: code, body, failureHint: null };
  }

  const flare = await tryFlareOnce();
  if (flare) return flare;

  if (code >= 200 && code < 300) {
    return {
      statusCode: code,
      body: null,
      failureHint:
        lastFlareHint ||
        (isCloudflareLikeHtml(text)
          ? 'Cloudflare trả HTML challenge thay vì JSON (fetch thường + FlareSolverr đều không lấy được JSON).'
          : 'Phản hồi không phải JSON hợp lệ.'),
    };
  }
  return {
    statusCode: code,
    body: null,
    failureHint:
      lastFlareHint ||
      (isCloudflareLikeHtml(text)
        ? `Cloudflare chặn API (HTTP ${code}).`
        : `HTTP ${code} — không lấy được JSON.`),
  };
}

function apiBaseForOrigin(origin) {
  const hit = CUUTRUYEN_SITE_CONFIG.find((c) => c.origin === origin);
  return hit ? hit.apiBase : CUUTRUYEN_API_BASES[0];
}

function hasCfCookiesForOrigin(origin) {
  const host = hostFromApiUrl(`${origin}/`);
  return !!getCfSession(host).cookieHeader;
}

/** Parallel manga + chapters fetch is safe when we won't trigger duplicate Flare solves. */
function shouldParallelCuuTruyenLoad(contextUrl) {
  hydrateCfStoreFromDisk();
  if (cachedWorkingApiBase) return true;
  const preferred = getCuuTruyenOriginFromUrl(contextUrl);
  if (preferred === CUUTRUYEN_SITE_ORIGINS[0]) return true;
  if (hasCfCookiesForOrigin(preferred)) return true;
  for (const cfg of CUUTRUYEN_SITE_CONFIG) {
    if (hasCfCookiesForOrigin(cfg.origin)) return true;
  }
  return false;
}

function orderApiBases(contextUrl) {
  hydrateCfStoreFromDisk();
  const preferred = getCuuTruyenOriginFromUrl(contextUrl);
  const bases = [...CUUTRUYEN_API_BASES];
  const nettromBase = apiBaseForOrigin(NETTROM_ORIGIN);
  const preferredBase = apiBaseForOrigin(preferred);

  if (cachedWorkingApiBase && bases.includes(cachedWorkingApiBase)) {
    return [cachedWorkingApiBase, ...bases.filter((b) => b !== cachedWorkingApiBase)];
  }

  // hetcuutruyen mirror without CF cookies: try nettrom API first (same IDs, often no Flare).
  if (preferred === HETCUUTRUYEN_ORIGIN && !hasCfCookiesForOrigin(preferred)) {
    const ordered = [nettromBase];
    if (preferredBase && !ordered.includes(preferredBase)) ordered.push(preferredBase);
    for (const b of bases) {
      if (!ordered.includes(b)) ordered.push(b);
    }
    return ordered;
  }

  if (preferred !== CUUTRUYEN_SITE_ORIGINS[0]) {
    return [preferredBase, ...bases.filter((b) => b !== preferredBase)];
  }
  return bases;
}

/** Thử lần lượt các base API tương ứng domain cho đến khi có phản hồi 2xx có body JSON. Ưu tiên domain trùng contextUrl (nếu có). */
async function fetchCuuTruyenApi(path, contextUrl) {
  const p = String(path).replace(/^\/+/, '');
  const preferred = getCuuTruyenOriginFromUrl(contextUrl);
  const preferredBase = apiBaseForOrigin(preferred);
  let last = { statusCode: -1, body: null, failureHint: null };
  for (const base of orderApiBases(contextUrl)) {
    const apiUrl = `${base.replace(/\/+$/, '')}/${p}`;
    const host = hostFromApiUrl(apiUrl);
    const allowFlare =
      base === preferredBase || !!getCfSession(host).cookieHeader;
    const res = await fetchCuuTruyenApiUrl(apiUrl, { allowFlare });
    last = res;
    if (res.body && res.statusCode >= 200 && res.statusCode < 300) {
      cachedWorkingApiBase = base;
      persistCfStoreToDisk();
      return res;
    }
  }
  return last;
}

const MAX_CONCURRENT_IMAGE_DOWNLOADS = 12;
const IMAGE_MAX_RETRIES = 4;
const IMAGE_INITIAL_BACKOFF_MS = 1000;
const IMAGE_MAX_BACKOFF_MS = 15000;

const imageSemaphore = pLimit(MAX_CONCURRENT_IMAGE_DOWNLOADS);

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

function extractMangaId(url) {
  if (!url) return null;
  const m = String(url).match(/\/mangas\/(\d+)/);
  return m ? m[1] : null;
}

function extractChapterId(url) {
  if (!url) return null;
  const m = String(url).match(/\/chapters\/(\d+)/);
  return m ? m[1] : null;
}

function decryptDrmData(base64DrmData) {
  try {
    const raw = Buffer.from(String(base64DrmData).trim(), 'base64');
    let out = '';
    for (let i = 0; i < raw.length; i++) {
      out += String.fromCharCode(raw[i] ^ XOR_KEY.charCodeAt(i % XOR_KEY.length));
    }
    return out;
  } catch {
    return null;
  }
}

async function fetchApi(apiUrl) {
  try {
    const res = await fetch(apiUrl, {
      headers: {
        Accept: 'application/json',
        'User-Agent': USER_AGENT,
      },
    });
    const code = res.status;
    if (res.ok) {
      const body = await res.text();
      return { statusCode: code, body };
    }
    return { statusCode: code, body: null };
  } catch {
    return { statusCode: -1, body: null };
  }
}

function buildImageRequestHeaders(imageUrl) {
  const referer = getImageRefererForUrl(imageUrl) || CUUTRUYEN_IMAGE_REFERER;
  let origin = referer.replace(/\/+$/, '');
  return {
    Referer: referer,
    Origin: origin,
    'User-Agent': USER_AGENT,
    Accept: 'image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9,vi;q=0.8',
    'Sec-Fetch-Dest': 'image',
    'Sec-Fetch-Mode': 'no-cors',
    'Sec-Fetch-Site': 'cross-site',
  };
}

async function downloadImageBytesWithRetry(imageUrl) {
  let backoff = IMAGE_INITIAL_BACKOFF_MS;
  for (let attempt = 1; attempt <= IMAGE_MAX_RETRIES; attempt++) {
    try {
      const res = await fetch(imageUrl, { headers: buildImageRequestHeaders(imageUrl) });
      if (res.ok) {
        const ab = await res.arrayBuffer();
        return Buffer.from(ab);
      }
    } catch {
      /* retry */
    }
    if (attempt < IMAGE_MAX_RETRIES) {
      const jitter = Math.random() * backoff * 0.3;
      await sleep(Math.min(backoff + jitter, IMAGE_MAX_BACKOFF_MS));
      backoff = Math.min(backoff * 2, IMAGE_MAX_BACKOFF_MS);
    }
  }
  return null;
}

async function downloadImageBytes(imageUrl) {
  return imageSemaphore(() => downloadImageBytesWithRetry(imageUrl));
}

async function downloadAndDescramble(pageInfo) {
  const { index, imageUrl: rawImageUrl, drmData, filePath } = pageInfo;
  const imageUrl = rewriteCuuTruyenImageUrl(rawImageUrl);
  try {
    const imageBytes = await downloadImageBytes(imageUrl);
    if (!imageBytes || imageBytes.length === 0) return false;

    fs.mkdirSync(path.dirname(filePath), { recursive: true });

    if (drmData == null || String(drmData).trim() === '') {
      fs.writeFileSync(filePath, imageBytes);
      return true;
    }

    const descrambleData = decryptDrmData(drmData);
    if (descrambleData == null || !descrambleData.startsWith('#v4|')) {
      fs.writeFileSync(filePath, imageBytes);
      return true;
    }

    const jpegBuffer = await runStripDescramble(imageBytes, descrambleData);
    fs.writeFileSync(filePath, jpegBuffer);
    return true;
  } catch (e) {
    return false;
  }
}

module.exports = {
  API_BASE,
  CUUTRUYEN_SITE_ORIGINS,
  CUUTRUYEN_API_BASES,
  XOR_KEY,
  USER_AGENT,
  extractMangaId,
  extractChapterId,
  fetchApi,
  getCuuTruyenOriginFromUrl,
  fetchCuuTruyenApi,
  fetchCuuTruyenApiUrl,
  orderApiBases,
  shouldParallelCuuTruyenLoad,
  hasCfCookiesForOrigin,
  initCfPersistence,
  __resetCfPersistenceForTests,
  decryptDrmData,
  rewriteCuuTruyenImageUrl,
  downloadImageBytes,
  downloadAndDescramble,
};
