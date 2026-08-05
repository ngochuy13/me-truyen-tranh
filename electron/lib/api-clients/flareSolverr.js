/**
 * FlareSolverr API — tương đương Otakusic.java / GocTruyenTranh.java (request.get → solution).
 * Chạy: docker run -d --name=flaresolverr -p 8191:8191 ghcr.io/flaresolverr/flaresolverr:latest
 * Hoặc đặt biến môi trường FLARESOLVERR_URL (vd. http://127.0.0.1:8191/v1).
 */
const DEFAULT_BASE = process.env.FLARESOLVERR_URL || 'http://127.0.0.1:8191/v1';
const DEFAULT_MAX_TIMEOUT_MS = 60000;

/**
 * @param {string} url - URL cần tải (Cloudflare sẽ được giải trong FlareSolverr)
 * @param {{ baseUrl?: string, maxTimeout?: number, waitForSelector?: string, cookies?: Array<{name:string,value:string}> }} [options]
 * @returns {Promise<{ ok: true, solution: object } | { ok: false, error: string }>}
 */
async function requestGet(url, options = {}) {
  const baseUrl = options.baseUrl || DEFAULT_BASE;
  const maxTimeout = options.maxTimeout ?? DEFAULT_MAX_TIMEOUT_MS;
  const body = {
    cmd: 'request.get',
    url: String(url).trim(),
    maxTimeout,
  };
  if (options.waitForSelector) {
    body.waitForSelector = options.waitForSelector;
  }
  // FlareSolverr hỗ trợ cookies field để inject cookie vào browser request
  if (Array.isArray(options.cookies) && options.cookies.length > 0) {
    body.cookies = options.cookies;
  }
  // Note: FlareSolverr v2 removed support for the `headers` field — omitted.
  const payload = JSON.stringify(body);
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), maxTimeout + 20000);
  try {
    const res = await fetch(baseUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: payload,
      signal: controller.signal,
    });
    clearTimeout(timer);
    const body = await res.text();
    let root;
    try {
      root = JSON.parse(body);
    } catch {
      return { ok: false, error: `FlareSolverr: không parse được JSON (HTTP ${res.status}).` };
    }
    if (root.status !== 'ok') {
      const msg = root.message || root.status || 'unknown';
      return { ok: false, error: `FlareSolverr: ${msg}` };
    }
    const solution = root.solution;
    if (!solution || typeof solution !== 'object') {
      return { ok: false, error: 'FlareSolverr: thiếu solution.' };
    }
    return { ok: true, solution };
  } catch (e) {
    clearTimeout(timer);
    const msg = e && e.name === 'AbortError' ? 'timeout' : String(e.message || e);
    if (/fetch failed|ECONNREFUSED|ENOTFOUND|connect/i.test(msg)) {
      return {
        ok: false,
        error: `Không kết nối được FlareSolverr tại ${baseUrl}. Chạy: docker run -d -p 8191:8191 ghcr.io/flaresolverr/flaresolverr:latest`,
      };
    }
    return { ok: false, error: `FlareSolverr: ${msg}` };
  }
}

/**
 * @param {Array<{ name: string, value: string }>} cookies
 * @returns {string}
 */
function cookiesToHeader(cookies) {
  if (!Array.isArray(cookies)) return '';
  return cookies
    .map((c) => {
      const n = c && c.name != null ? String(c.name) : '';
      const v = c && c.value != null ? String(c.value) : '';
      if (!n) return '';
      return `${n}=${v}`;
    })
    .filter(Boolean)
    .join('; ');
}

module.exports = {
  requestGet,
  cookiesToHeader,
  DEFAULT_BASE,
  DEFAULT_MAX_TIMEOUT_MS,
};
