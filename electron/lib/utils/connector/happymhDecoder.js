/**
 * HappyMH (嗨皮漫画) scan decryption + URL helpers.
 * Ported from keiyoushi Happymh Decoder / Happymh.kt (SHA-256 CTR + raw deflate).
 */
const crypto = require('crypto');
const zlib = require('zlib');

const SCAN_SECRET = 'PRO_SCAN_SECRET_20260712_watching_you_DEBUG';
const SCAN_DOMAIN = 'happymh.com';

/** Digit → value lookup from site main.*.js VB(). */
const GA_CHECKSUM_TABLE = [335, 984, 248, 485, 524, 559, 486, 165, 114, 103];

/**
 * Generate 13-digit pseudo-ms timestamp used in _ga_HVJMXGJXFJ cookie.
 * @returns {number}
 */
function generateGaTimestamp() {
  const seconds_text = String(Math.floor(Date.now() / 1000));
  const text_length = seconds_text.length;
  const checksum_sum =
    GA_CHECKSUM_TABLE[seconds_text[text_length - 3] - '0'] +
    GA_CHECKSUM_TABLE[seconds_text[text_length - 2] - '0'] +
    GA_CHECKSUM_TABLE[seconds_text[text_length - 1] - '0'];
  return Number(seconds_text + String(checksum_sum).slice(0, 3));
}

/**
 * Build _ga_HVJMXGJXFJ cookie value for reading API.
 * @param {number} [ga_timestamp]
 * @returns {string}
 */
function buildGaCookieValue(ga_timestamp = generateGaTimestamp()) {
  return `GS2.1.s${ga_timestamp}$o9$g1$t${ga_timestamp + 99999}$j43$l0$h0`;
}

/**
 * @param {string} url_string
 * @returns {string}
 */
function extractMangaCode(url_string) {
  const trimmed = String(url_string || '').trim();
  if (!trimmed) return '';
  try {
    const path_parts = new URL(trimmed).pathname.split('/').filter(Boolean);
    const manga_idx = path_parts.indexOf('manga');
    if (manga_idx >= 0 && path_parts[manga_idx + 1]) {
      return path_parts[manga_idx + 1];
    }
    const read_idx = path_parts.findIndex((p) => p === 'mangaread' || p === 'reads');
    if (read_idx >= 0 && path_parts[read_idx + 1]) {
      return path_parts[read_idx + 1];
    }
  } catch {
    /* ignore */
  }
  return '';
}

/**
 * @param {string} chapter_url
 * @returns {{ manga_code: string, chapter_id: string } | null}
 */
function parseChapterIds(chapter_url) {
  const trimmed = String(chapter_url || '').trim();
  if (!trimmed) return null;
  try {
    const path_parts = new URL(trimmed).pathname.split('/').filter(Boolean);
    const read_idx = path_parts.findIndex((p) => p === 'mangaread' || p === 'reads');
    if (read_idx >= 0 && path_parts[read_idx + 1] && path_parts[read_idx + 2]) {
      return {
        manga_code: path_parts[read_idx + 1],
        chapter_id: path_parts[read_idx + 2],
      };
    }
  } catch {
    /* ignore */
  }
  return null;
}

/**
 * Decrypt encoded scans payload from /v2.0/apis/manga/reading.
 * @param {string} encrypted_scans
 * @returns {string} JSON array string
 */
function decodeScans(encrypted_scans) {
  const encrypted_text = String(encrypted_scans || '');
  if (!encrypted_text) {
    throw new Error('Empty encrypted scans');
  }

  const encrypted_buf = Buffer.from(encrypted_text, 'utf8');
  const digest = crypto
    .createHash('sha256')
    .update(Buffer.concat([Buffer.from(SCAN_SECRET, 'utf8'), encrypted_buf.subarray(0, 8), Buffer.from(SCAN_DOMAIN, 'utf8')]))
    .digest();

  const offset_one = (digest[0] % 24) + 8;
  const offset_two = (digest[1] % 24) + 8;
  const offset_three = (digest[2] % 24) + 8;

  const key_hex = encrypted_text.substring(offset_one + 8, offset_one + 72);
  const nonce_hex = encrypted_text.substring(
    offset_one + 72 + offset_two,
    offset_one + 72 + offset_two + 32
  );
  const cipher_b64 = encrypted_text.substring(offset_one + 72 + offset_two + 32 + offset_three);

  const key_bytes = Buffer.from(key_hex, 'hex');
  const nonce_bytes = Buffer.from(nonce_hex, 'hex');
  let cipher_bytes;
  try {
    cipher_bytes = Buffer.from(cipher_b64, 'base64');
  } catch {
    throw new Error('Failed to decode scan data');
  }

  const state_bytes = Buffer.alloc(52);
  key_bytes.copy(state_bytes, 0);
  nonce_bytes.copy(state_bytes, 32);

  const plain_bytes = Buffer.alloc(cipher_bytes.length);
  for (let block_start = 0; block_start < cipher_bytes.length; block_start += 32) {
    const block_index = block_start / 32;
    state_bytes.writeUInt32BE(block_index >>> 0, 48);
    const keystream = crypto.createHash('sha256').update(state_bytes).digest();
    const block_size = Math.min(32, cipher_bytes.length - block_start);
    for (let j = 0; j < block_size; j += 1) {
      plain_bytes[block_start + j] = cipher_bytes[block_start + j] ^ keystream[j];
    }
  }

  if (plain_bytes.subarray(0, 4).toString('utf8') !== 'SC01') {
    throw new Error('Decrypting scans failed');
  }

  const decompressed = zlib.inflateRawSync(plain_bytes.subarray(4));
  return decompressed.toString('utf8');
}

/**
 * Parse decrypted scans JSON into image list (skip n===1 next-chapter previews).
 * @param {string} decoded_json
 * @returns {Array<{ imageUrl: string, ext: string }>}
 */
function parseScanPages(decoded_json) {
  let pages;
  try {
    pages = JSON.parse(decoded_json);
  } catch {
    throw new Error('Invalid scan JSON');
  }
  if (!Array.isArray(pages)) {
    throw new Error('Scan payload is not an array');
  }

  const results = [];
  for (const page of pages) {
    if (!page || page.n === 1) continue;
    const raw_url = String(page.url || '').split('?')[0];
    if (!raw_url) continue;
    const path_name = raw_url.split('/').pop() || '';
    const dot_index = path_name.lastIndexOf('.');
    const file_ext = dot_index > 0 ? path_name.slice(dot_index + 1).toLowerCase() : 'jpg';
    results.push({ imageUrl: raw_url, ext: file_ext || 'jpg' });
  }
  return results;
}

module.exports = {
  SCAN_SECRET,
  SCAN_DOMAIN,
  generateGaTimestamp,
  buildGaCookieValue,
  extractMangaCode,
  parseChapterIds,
  decodeScans,
  parseScanPages,
};
