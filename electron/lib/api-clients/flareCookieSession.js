/**
 * Gộp cookie FlareSolverr + chuỗi cookie dán tay (Otakusic, v.v.).
 */
const flareSolverr = require('./flareSolverr');

/**
 * Merge hai cookie header strings theo tên — giống Java CookieJar.
 * Cookie trong `extra` ghi đè cookie cùng tên trong `base`.
 */
function mergeCookieHeaders(base, extra) {
  const a = String(base || '').trim();
  const b = String(extra || '').trim();
  if (!a) return b;
  if (!b) return a;

  // Parse thành map name → value, extra thắng khi trùng tên
  const map = new Map();
  for (const part of a.split(/;\s*/)) {
    const eq = part.indexOf('=');
    if (eq > 0) map.set(part.slice(0, eq).trim(), part.slice(eq + 1).trim());
  }
  for (const part of b.split(/;\s*/)) {
    const eq = part.indexOf('=');
    if (eq > 0) map.set(part.slice(0, eq).trim(), part.slice(eq + 1).trim());
  }
  return [...map.entries()].map(([k, v]) => `${k}=${v}`).join('; ');
}

/** Parse XSRF-TOKEN từ header Cookie (Laravel) — giá trị đã URL-encode trong cookie. */
function getXsrfTokenFromCookieHeader(cookieHeader) {
  if (!cookieHeader) return '';
  const m = String(cookieHeader).match(/(?:^|;\s*)XSRF-TOKEN=([^;]+)/i);
  if (!m) return '';
  try {
    return decodeURIComponent(m[1].trim());
  } catch {
    return m[1].trim();
  }
}

module.exports = {
  mergeCookieHeaders,
  getXsrfTokenFromCookieHeader,
  cookiesToHeader: flareSolverr.cookiesToHeader,
};
