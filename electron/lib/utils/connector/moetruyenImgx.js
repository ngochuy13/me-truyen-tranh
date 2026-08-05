/**
 * MoeTruyen IMGX v2 image protection.
 *
 * Chapters uploaded after the site enabled "IMGX" no longer expose direct image
 * URLs. Instead each `<img class="page-media">` carries a placeholder SVG and the
 * real page is an obfuscated binary served as a `.js` file from the image CDN.
 * The reader fetches per-page "grants" from a `page-access` endpoint and decodes
 * the binary client-side (WASM, with a JS fallback). This module reimplements the
 * JS fallback decode pipeline so the desktop downloader can produce the original
 * WebP bytes without a browser.
 *
 * Two codec versions exist (the grant advertises `codecVersions`/`defaultCodecVersion`):
 *
 *   v2 (legacy, header byte 4 === 2):
 *     1. validate 13-byte header: magic "IMGX" + version
 *     2. payload = bytes.slice(13)
 *     3. derive 32-byte key by unwrapping `wrappedDecodeKey` with grant + storageKey
 *     4. undo byte permutation (seeded Fisher-Yates) using the key
 *     5. XOR payload with the repeating key
 *
 *   v3 (header byte 4 === 3, contentAlgorithm "IMGX-AES-256-GCM-HKDF-v3"):
 *     1. 13-byte header: magic + version + width(uint32 BE) + height(uint32 BE)
 *     2. derive 32-byte content key by unwrapping `wrappedContentKey`
 *     3. iv = bytes[13:25], ciphertext+tag = bytes[25:]
 *     4. AES-256-GCM decrypt with AAD = "IMGX-v3.<imageId>.<storageKey>.<width>.<height>"
 *
 * Access control (added by the site mid-2026): the `page-access` endpoint now
 * requires a per-request "Reader JS proof". Without it the server returns 500
 * ("Đã xảy ra lỗi hệ thống") or 403 ("Reader JS proof required."), so no grants
 * are issued and decoding fails. The proof is a SHA-256 over a newline-joined
 * tuple (version, token, access path, user agent, page indexes, issuedAt, nonce)
 * and must be sent both in the body (`pageAccessProof`) and as headers, alongside
 * the session cookie set by the chapter page and browser `Sec-Fetch-*` headers.
 */

const crypto = require('crypto');

const IMGX_MAGIC = [73, 77, 71, 88]; // "IMGX"
const IMGX_VERSION_V2 = 2;
const IMGX_VERSION_V3 = 3;
const IMGX_GCM_IV_LENGTH = 12; // AES-GCM nonce
const IMGX_GCM_TAG_LENGTH = 16; // 128-bit auth tag (appended after the ciphertext)
const GOLDEN = 2654435769; // 0x9E3779B9
const MAX_PAGES_PER_REQUEST = 5; // server rejects larger batches ("Too many pages requested.")
const PROOF_VERSION = 'imgx-page-access-proof-v1';

/**
 * Decode a base64url string to a Uint8Array.
 *
 * @param {string} value
 * @returns {Uint8Array}
 */
function base64UrlToBytes(value) {
  const normalized = String(value || '').replace(/-/g, '+').replace(/_/g, '/');
  const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '=');
  return new Uint8Array(Buffer.from(padded, 'base64'));
}

/**
 * xorshift32 PRNG step.
 *
 * @param {number} state
 * @returns {number}
 */
function xorshift32(state) {
  let value = state >>> 0;
  value ^= (value << 13) >>> 0;
  value ^= value >>> 17;
  value ^= (value << 5) >>> 0;
  return value >>> 0;
}

/**
 * Seed for the permutation PRNG: first 4 key bytes as big-endian uint32.
 *
 * @param {Uint8Array} key
 * @returns {number}
 */
function permutationSeed(key) {
  if (!key || key.byteLength < 4) throw new Error('IMGX key invalid');
  const view = new DataView(key.buffer, key.byteOffset, key.byteLength);
  return view.getUint32(0, false) || GOLDEN;
}

/**
 * FNV-1a 32-bit hash.
 *
 * @param {Uint8Array} bytes
 * @returns {number}
 */
function fnv1a32(bytes) {
  let hash = 2166136261;
  for (let i = 0; i < bytes.byteLength; i += 1) {
    hash ^= bytes[i];
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  return hash || GOLDEN;
}

/**
 * UTF-8 encode a string.
 *
 * @param {string} value
 * @returns {Uint8Array}
 */
function utf8Bytes(value) {
  return new Uint8Array(Buffer.from(String(value || ''), 'utf-8'));
}

/**
 * Strip leading slashes (matches the site's storageKey normalization).
 *
 * @param {string} value
 * @returns {string}
 */
function stripLeadingSlashes(value) {
  return String(value || '').trim().replace(/^\/+/, '');
}

/**
 * Build the deterministic wrap string used to derive the key-unwrapping keystream.
 *
 * @param {object} grant
 * @param {string} storageKey
 * @returns {string}
 */
function grantWrapString(grant, storageKey) {
  return [
    'IMGX-GRANT-WRAP-v1',
    grant && grant.version,
    grant && grant.algorithm,
    grant && grant.imageId,
    grant && grant.issuedAt,
    grant && grant.expiresAt,
    grant && grant.nonce,
    grant && grant.keyNonce,
    grant && grant.signature,
    stripLeadingSlashes(storageKey),
  ]
    .map((part) => (part == null ? '' : String(part)))
    .join('.');
}

/**
 * Derive a keystream of `length` bytes from a seed string.
 *
 * @param {string} seedString
 * @param {number} [length=32]
 * @returns {Uint8Array}
 */
function deriveKeystream(seedString, length = 32) {
  const size = Math.max(0, Math.floor(Number(length) || 0));
  const out = new Uint8Array(size);
  let state = fnv1a32(utf8Bytes(seedString));
  for (let i = 0; i < size; i += 1) {
    if (i % 4 === 0) state = xorshift32((state + i + GOLDEN) >>> 0);
    out[i] = (state >>> ((i % 4) * 8)) & 255;
  }
  return out;
}

/**
 * Unwrap a 32-byte key from a wrapped grant field (matches the reader's `xn`).
 *
 * @param {object} grant
 * @param {string} storageKey
 * @param {string} field - 'wrappedDecodeKey' (v2) or 'wrappedContentKey' (v3).
 * @param {string} label - Error prefix.
 * @returns {Uint8Array}
 */
function unwrapGrantKey(grant, storageKey, field, label) {
  const wrapped = base64UrlToBytes(grant && grant[field]);
  if (wrapped.byteLength !== 32) throw new Error(`${label} invalid`);
  const keystream = deriveKeystream(grantWrapString(grant, storageKey), wrapped.byteLength);
  for (let i = 0; i < wrapped.byteLength; i += 1) wrapped[i] ^= keystream[i];
  return wrapped;
}

/**
 * Derive the 32-byte v2 decode key from a grant and the page storage key.
 *
 * @param {object} grant
 * @param {string} storageKey
 * @returns {Uint8Array}
 */
function deriveDecodeKey(grant, storageKey) {
  if (grant && grant.wrappedDecodeKey) {
    return unwrapGrantKey(grant, storageKey, 'wrappedDecodeKey', 'IMGX wrapped grant');
  }
  return base64UrlToBytes(grant && grant.decodeKey);
}

/**
 * Derive the 32-byte v3 content key (AES-256-GCM) from a grant and storage key.
 *
 * @param {object} grant
 * @param {string} storageKey
 * @returns {Uint8Array}
 */
function deriveContentKey(grant, storageKey) {
  if (grant && grant.wrappedContentKey) {
    return unwrapGrantKey(grant, storageKey, 'wrappedContentKey', 'IMGX wrapped content grant');
  }
  return base64UrlToBytes(grant && grant.contentKey);
}

/**
 * Undo the seeded Fisher-Yates byte permutation in place.
 *
 * @param {Uint8Array} bytes
 * @param {Uint8Array} key
 */
function undoPermutation(bytes, key) {
  const swaps = new Uint32Array(bytes.byteLength);
  let state = permutationSeed(key);
  for (let i = bytes.byteLength - 1; i > 0; i -= 1) {
    state = xorshift32(state);
    swaps[i] = state % (i + 1);
  }
  for (let i = 1; i < bytes.byteLength; i += 1) {
    const target = swaps[i];
    if (target === i) continue;
    const tmp = bytes[i];
    bytes[i] = bytes[target];
    bytes[target] = tmp;
  }
}

/**
 * XOR payload with the repeating key in place.
 *
 * @param {Uint8Array} bytes
 * @param {Uint8Array} key
 */
function applyXorKey(bytes, key) {
  if (!key || !key.byteLength) throw new Error('IMGX key missing');
  for (let i = 0; i < bytes.byteLength; i += 1) bytes[i] ^= key[i % key.byteLength];
}

/**
 * Parse and validate the 13-byte IMGX header (matches the reader's `wn`).
 *
 * @param {Uint8Array} bytes
 * @returns {{version: number, width: number, height: number}}
 */
function parseImgxHeader(bytes) {
  if (!bytes || bytes.byteLength <= 13) throw new Error('IMGX payload empty');
  if (
    bytes[0] !== IMGX_MAGIC[0] ||
    bytes[1] !== IMGX_MAGIC[1] ||
    bytes[2] !== IMGX_MAGIC[2] ||
    bytes[3] !== IMGX_MAGIC[3]
  ) {
    throw new Error('IMGX magic invalid');
  }
  const version = Number(bytes[4]) || 0;
  if (version !== IMGX_VERSION_V2 && version !== IMGX_VERSION_V3) {
    throw new Error('IMGX version invalid');
  }
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const width = view.getUint32(5, false);
  const height = view.getUint32(9, false);
  if (!width || !height) throw new Error('IMGX dimensions invalid');
  return { version, width, height };
}

/**
 * Decode a v2 payload: undo the seeded permutation, then XOR with the decode key.
 *
 * @param {Uint8Array} bytes - Full payload including the 13-byte header.
 * @param {object} grant
 * @param {string} storageKey
 * @returns {Buffer}
 */
function decodeImgxV2(bytes, grant, storageKey) {
  const payload = bytes.slice(13);
  const key = deriveDecodeKey(grant, storageKey);
  if (key.byteLength !== 32) throw new Error('IMGX grant invalid');
  undoPermutation(payload, key);
  applyXorKey(payload, key);
  return Buffer.from(payload.buffer, payload.byteOffset, payload.byteLength);
}

/**
 * Build the AES-GCM additional authenticated data for v3 (matches the reader's `En`).
 *
 * @param {object} grant
 * @param {string} storageKey
 * @param {{width: number, height: number}} header
 * @returns {Buffer}
 */
function buildV3AdditionalData(grant, storageKey, header) {
  const imageId = (grant && grant.imageId ? String(grant.imageId) : '').trim();
  if (!imageId) throw new Error('IMGX v3 image id missing');
  const aad = [
    'IMGX-v3',
    imageId,
    stripLeadingSlashes(storageKey),
    Math.max(1, Math.floor(Number(header && header.width) || 0)),
    Math.max(1, Math.floor(Number(header && header.height) || 0)),
  ].join('.');
  return Buffer.from(aad, 'utf-8');
}

/**
 * Decode a v3 payload: AES-256-GCM decrypt using the unwrapped content key.
 *
 * @param {Uint8Array} bytes - Full payload including the 13-byte header.
 * @param {object} grant
 * @param {string} storageKey
 * @param {{width: number, height: number}} header
 * @returns {Buffer}
 */
function decodeImgxV3(bytes, grant, storageKey, header) {
  if (bytes.byteLength <= 41) throw new Error('IMGX v3 payload empty');
  const key = deriveContentKey(grant, storageKey);
  if (key.byteLength !== 32) throw new Error('IMGX content grant invalid');

  const iv = Buffer.from(bytes.slice(13, 13 + IMGX_GCM_IV_LENGTH));
  const body = bytes.slice(13 + IMGX_GCM_IV_LENGTH);
  if (body.byteLength <= IMGX_GCM_TAG_LENGTH) throw new Error('IMGX v3 payload empty');
  const ciphertext = Buffer.from(body.slice(0, body.byteLength - IMGX_GCM_TAG_LENGTH));
  const authTag = Buffer.from(body.slice(body.byteLength - IMGX_GCM_TAG_LENGTH));
  const aad = buildV3AdditionalData(grant, storageKey, header);

  const decipher = crypto.createDecipheriv('aes-256-gcm', Buffer.from(key), iv);
  decipher.setAAD(aad);
  decipher.setAuthTag(authTag);
  return Buffer.concat([decipher.update(ciphertext), decipher.final()]);
}

/**
 * Decode an IMGX-protected payload into the original image bytes (usually WebP).
 *
 * Dispatches on the header version: v2 uses permutation + XOR, v3 uses AES-256-GCM.
 *
 * @param {ArrayBuffer|Buffer|Uint8Array} input - Raw bytes fetched from the CDN.
 * @param {object} grant - The page grant ({ wrappedDecodeKey, wrappedContentKey, ... }).
 * @param {string} storageKey - The page storage key.
 * @returns {Buffer} Decoded image bytes.
 */
function decodeImgxPayload(input, grant, storageKey) {
  const bytes = input instanceof Uint8Array ? new Uint8Array(input) : new Uint8Array(Buffer.from(input));
  const header = parseImgxHeader(bytes);
  if (header.version === IMGX_VERSION_V3) {
    return decodeImgxV3(bytes, grant, storageKey, header);
  }
  return decodeImgxV2(bytes, grant, storageKey);
}

/**
 * Encode bytes as a base64url string without padding (matches the reader's `pn`).
 *
 * @param {Buffer|Uint8Array} bytes
 * @returns {string}
 */
function bytesToBase64Url(bytes) {
  return Buffer.from(bytes).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

/**
 * Build the per-request "Reader JS proof" required by the page-access endpoint.
 *
 * Ported 1:1 from reader.js (`gn`/`_n`): proof = base64url(SHA-256(utf8(tuple)))
 * where the tuple is newline-joined [version, token, access pathname, user agent,
 * page indexes, issuedAt, nonce]. The server recomputes this using the request's
 * User-Agent header, so the caller MUST send the same UA used here.
 *
 * @param {object} options
 * @param {string} options.token - data-reader-imgx-proof-token from the chapter page.
 * @param {string} options.accessUrl - Absolute page-access URL (only its pathname is hashed).
 * @param {string} options.userAgent
 * @param {number[]} options.pageIndexes
 * @returns {{version: string, token: string, issuedAt: number, nonce: string, proof: string}}
 */
function buildPageAccessProof(options) {
  const { token, accessUrl, userAgent, pageIndexes } = options || {};
  if (!token) throw new Error('IMGX proof token missing');

  let accessPath = String(accessUrl || '');
  try {
    accessPath = new URL(accessUrl).pathname;
  } catch {
    accessPath = String(accessUrl || '').split('?')[0] || '';
  }

  const issuedAt = Date.now();
  const nonce = crypto.randomBytes(16).toString('hex');
  const indexes = Array.isArray(pageIndexes)
    ? pageIndexes.map((n) => Math.floor(Number(n))).join(',')
    : '';
  const tuple = [
    PROOF_VERSION,
    String(token),
    accessPath,
    String(userAgent || '').trim(),
    indexes,
    Math.max(0, Math.floor(issuedAt)),
    String(nonce).trim().toLowerCase(),
  ].join('\n');
  const digest = crypto.createHash('sha256').update(Buffer.from(tuple, 'utf-8')).digest();
  return {
    version: PROOF_VERSION,
    token: String(token),
    issuedAt,
    nonce,
    proof: bytesToBase64Url(digest),
  };
}

/**
 * Detect and parse the IMGX reader configuration from a chapter page.
 *
 * @param {string} html
 * @param {string} pageUrl - Used to resolve the relative access URL.
 * @returns {{accessUrl: string, totalPages: number, initialPages: Array, proofToken: string}|null}
 */
function parseImgxReaderConfig(html, pageUrl) {
  const source = String(html || '');
  const accessMatch = /data-reader-imgx-access-url="([^"]+)"/.exec(source);
  if (!accessMatch) return null;

  let accessUrl = '';
  try {
    accessUrl = new URL(decodeURIComponent(accessMatch[1]), pageUrl).href;
  } catch {
    accessUrl = accessMatch[1];
  }
  if (!accessUrl) return null;

  let initialPages = [];
  const initMatch = /data-reader-imgx-initial-pages="([^"]+)"/.exec(source);
  if (initMatch) {
    try {
      const parsed = JSON.parse(decodeURIComponent(initMatch[1]));
      if (Array.isArray(parsed)) initialPages = parsed;
    } catch {
      initialPages = [];
    }
  }

  let proofToken = '';
  const proofMatch = /data-reader-imgx-proof-token="([^"]+)"/.exec(source);
  if (proofMatch) {
    try {
      proofToken = decodeURIComponent(proofMatch[1]).trim();
    } catch {
      proofToken = proofMatch[1].trim();
    }
  }

  const totalPages = (source.match(/data-imgx-page-index="/g) || []).length;
  return { accessUrl, totalPages: Math.max(totalPages, initialPages.length), initialPages, proofToken };
}

/**
 * Request one batch of page grants from the page-access endpoint.
 *
 * Each request carries a freshly computed Reader JS proof (body + headers). The
 * proof token and the session cookie must both originate from the chapter page
 * fetch, otherwise the server rejects the request.
 *
 * @param {object} options
 * @param {string} options.accessUrl
 * @param {number[]} options.pageIndexes
 * @param {object} options.baseHeaders - Shared headers (cookie, UA, Sec-Fetch, ...).
 * @param {string} options.proofToken
 * @param {string} options.userAgent
 * @returns {Promise<Array>} Array of grant page objects (may be empty on failure).
 */
async function requestGrantBatch(options) {
  const { accessUrl, pageIndexes, baseHeaders, proofToken, userAgent } = options || {};
  const proof = buildPageAccessProof({ token: proofToken, accessUrl, userAgent, pageIndexes });
  const headers = {
    ...baseHeaders,
    'X-IMGX-Reader-Proof': proof.proof,
    'X-IMGX-Reader-Proof-Version': proof.version,
  };
  const res = await fetch(accessUrl, {
    method: 'POST',
    headers,
    body: JSON.stringify({ pageIndexes, pageAccessProof: proof }),
  });
  const body = await res.json().catch(() => null);
  if (!res.ok || !body || body.ok !== true || !Array.isArray(body.pages)) {
    const error = (body && body.error) || `HTTP ${res.status}`;
    throw new Error(`IMGX access failed: ${error}`);
  }
  return body.pages;
}

/**
 * Fetch grants for every page of a chapter, batching within the server limit.
 *
 * Grants are short-lived but the decode is fully offline once the wrapped key is
 * captured, so collecting them up front is safe. Pages that fail to resolve fall
 * back to the embedded initial-pages payload when available.
 *
 * @param {object} options
 * @param {string} options.accessUrl
 * @param {number} options.totalPages
 * @param {Array} [options.initialPages]
 * @param {string} [options.referer]
 * @param {string} [options.userAgent]
 * @param {string} [options.proofToken] - data-reader-imgx-proof-token from the chapter page.
 * @param {string} [options.cookie] - Session cookie set by the chapter page (bfang.sid).
 * @returns {Promise<Array<{pageIndex:number,pageNumber:number,storageKey:string,downloadUrl:string,grant:object}>>}
 */
async function fetchImgxPageGrants(options) {
  const { accessUrl, totalPages, initialPages = [], referer, userAgent, proofToken, cookie } = options || {};
  const baseHeaders = {
    Accept: 'application/json',
    'Content-Type': 'application/json',
    'X-Requested-With': 'XMLHttpRequest',
    // Required by the server's access check; without these it returns HTTP 500.
    'Sec-Fetch-Site': 'same-origin',
    'Sec-Fetch-Mode': 'cors',
    'Sec-Fetch-Dest': 'empty',
  };
  if (referer) baseHeaders.Referer = referer;
  if (userAgent) baseHeaders['User-Agent'] = userAgent;
  if (cookie) baseHeaders.Cookie = cookie;
  try {
    baseHeaders.Origin = new URL(accessUrl).origin;
  } catch {
    /* leave Origin unset if accessUrl is malformed */
  }

  const byIndex = new Map();
  for (const page of initialPages) {
    if (page && Number.isFinite(Number(page.pageIndex))) byIndex.set(Number(page.pageIndex), page);
  }

  const canRequestGrants = Boolean(proofToken);
  const total = Math.max(0, Math.floor(Number(totalPages) || 0));
  for (let start = 0; canRequestGrants && start < total; start += MAX_PAGES_PER_REQUEST) {
    const indexes = [];
    for (let i = start; i < Math.min(total, start + MAX_PAGES_PER_REQUEST); i += 1) indexes.push(i);
    try {
      const pages = await requestGrantBatch({
        accessUrl,
        pageIndexes: indexes,
        baseHeaders,
        proofToken,
        userAgent,
      });
      for (const page of pages) {
        if (page && Number.isFinite(Number(page.pageIndex))) byIndex.set(Number(page.pageIndex), page);
      }
    } catch {
      // Keep whatever the initial payload provided for these indexes; missing
      // pages will surface as download failures and be retried by the caller.
    }
  }

  return Array.from(byIndex.values())
    .filter((page) => page && page.downloadUrl && page.grant)
    .sort((a, b) => Number(a.pageIndex) - Number(b.pageIndex));
}

module.exports = {
  decodeImgxPayload,
  parseImgxReaderConfig,
  fetchImgxPageGrants,
  buildPageAccessProof,
  deriveDecodeKey,
  MAX_PAGES_PER_REQUEST,
  PROOF_VERSION,
};
