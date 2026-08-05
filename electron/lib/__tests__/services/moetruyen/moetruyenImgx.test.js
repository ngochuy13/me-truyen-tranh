/**
 * MoeTruyen IMGX v2 decode tests.
 *
 * Validates the offline reimplementation of the site's JS-fallback decode
 * pipeline (header strip -> seeded-permutation undo -> repeating XOR) via a
 * round-trip, plus reader-config parsing.
 */
const crypto = require('crypto');
const {
  decodeImgxPayload,
  parseImgxReaderConfig,
  buildPageAccessProof,
  PROOF_VERSION,
} = require('../../../utils/connector/moetruyenImgx');

const GOLDEN = 2654435769;

function xorshift32(state) {
  let value = state >>> 0;
  value ^= (value << 13) >>> 0;
  value ^= value >>> 17;
  value ^= (value << 5) >>> 0;
  return value >>> 0;
}

function permutationSeed(key) {
  const view = new DataView(key.buffer, key.byteOffset, key.byteLength);
  return view.getUint32(0, false) || GOLDEN;
}

/** Build the swap table exactly like the decoder. */
function buildSwaps(length, key) {
  const swaps = new Uint32Array(length);
  let state = permutationSeed(key);
  for (let i = length - 1; i > 0; i -= 1) {
    state = xorshift32(state);
    swaps[i] = state % (i + 1);
  }
  return swaps;
}

/**
 * Encode original bytes into an IMGX payload (inverse of decodeImgxPayload).
 * Decode applies XOR after un-permuting, so encode permutes after XORing, and
 * the permutation is the inverse swap order.
 */
function encodeImgxPayload(original, key) {
  const xored = new Uint8Array(original.length);
  for (let i = 0; i < original.length; i += 1) xored[i] = original[i] ^ key[i % key.byteLength];

  const swaps = buildSwaps(xored.length, key);
  for (let i = xored.length - 1; i >= 1; i -= 1) {
    const target = swaps[i];
    if (target === i) continue;
    const tmp = xored[i];
    xored[i] = xored[target];
    xored[target] = tmp;
  }

  // IMGX magic + version 2 + width(uint32 BE) + height(uint32 BE)
  const header = Buffer.from([73, 77, 71, 88, 2, 0, 0, 0, 1, 0, 0, 0, 1]);
  return Buffer.concat([header, Buffer.from(xored)]);
}

function toBase64Url(bytes) {
  return Buffer.from(bytes).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

describe('MoeTruyen IMGX decode', () => {
  test('round-trips an encoded payload back to the original bytes', () => {
    const key = new Uint8Array(32);
    for (let i = 0; i < 32; i += 1) key[i] = (i * 37 + 11) & 255;

    const original = Buffer.from('RIFF\x00\x00\x00\x00WEBPVP8 fake-image-payload-1234567890', 'latin1');
    const blob = encodeImgxPayload(original, key);
    const grant = { decodeKey: toBase64Url(key) };

    const decoded = decodeImgxPayload(blob, grant, 'chapters/manga-1/ch-1/001_X.js');
    expect(Buffer.compare(decoded, original)).toBe(0);
    expect(decoded.slice(0, 4).toString()).toBe('RIFF');
    expect(decoded.slice(8, 12).toString()).toBe('WEBP');
  });

  test('rejects payloads with an invalid magic header', () => {
    const bad = Buffer.from([1, 2, 3, 4, 2, 0, 0, 0, 0, 0, 0, 0, 0, 9, 9, 9]);
    expect(() => decodeImgxPayload(bad, { decodeKey: toBase64Url(new Uint8Array(32)) }, 'k')).toThrow(/magic/i);
  });

  test('rejects payloads with an unsupported version', () => {
    const bad = Buffer.from([73, 77, 71, 88, 9, 0, 0, 0, 0, 0, 0, 0, 0, 9, 9, 9]);
    expect(() => decodeImgxPayload(bad, { decodeKey: toBase64Url(new Uint8Array(32)) }, 'k')).toThrow(/version/i);
  });
});

describe('MoeTruyen IMGX v3 (AES-256-GCM) decode', () => {
  const storageKey = 'chapters/manga-1362/ch-6/001_X.js';
  const imageId = 'img-123';
  const width = 1262;
  const height = 1800;

  /** Build a v3 IMGX payload (inverse of decodeImgxV3) using a raw content key. */
  function encodeImgxV3(original, key) {
    const header = Buffer.alloc(13);
    header.set([73, 77, 71, 88, 3]);
    header.writeUInt32BE(width, 5);
    header.writeUInt32BE(height, 9);
    const iv = crypto.randomBytes(12);
    const aad = Buffer.from(['IMGX-v3', imageId, storageKey, width, height].join('.'), 'utf-8');
    const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
    cipher.setAAD(aad);
    const ciphertext = Buffer.concat([cipher.update(original), cipher.final()]);
    const tag = cipher.getAuthTag();
    return Buffer.concat([header, iv, ciphertext, tag]);
  }

  test('round-trips an AES-GCM payload using grant.contentKey', () => {
    const key = crypto.randomBytes(32);
    const original = Buffer.from('RIFF\x00\x00\x00\x00WEBPVP8 v3-fake-image-payload', 'latin1');
    const blob = encodeImgxV3(original, key);
    const grant = {
      imageId,
      contentKey: Buffer.from(key).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''),
    };

    const decoded = decodeImgxPayload(blob, grant, storageKey);
    expect(Buffer.compare(decoded, original)).toBe(0);
    expect(decoded.slice(0, 4).toString()).toBe('RIFF');
  });

  test('fails AES-GCM auth when the storage key (AAD) is wrong', () => {
    const key = crypto.randomBytes(32);
    const blob = encodeImgxV3(Buffer.from('payload-bytes'), key);
    const grant = {
      imageId,
      contentKey: Buffer.from(key).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''),
    };
    expect(() => decodeImgxPayload(blob, grant, 'chapters/wrong/key.js')).toThrow();
  });

  test('rejects a v3 payload that is too short to hold iv + tag', () => {
    const tiny = Buffer.alloc(20);
    tiny.set([73, 77, 71, 88, 3]);
    tiny.writeUInt32BE(width, 5);
    tiny.writeUInt32BE(height, 9);
    expect(() => decodeImgxPayload(tiny, { imageId, contentKey: toBase64Url(new Uint8Array(32)) }, storageKey)).toThrow(/empty/i);
  });
});

describe('MoeTruyen IMGX reader config parsing', () => {
  const initialPages = [
    { pageIndex: 0, pageNumber: 1, storageKey: 'chapters/m-1/ch-1/001.js', downloadUrl: 'https://i.truyen.moe/a.js', grant: { wrappedDecodeKey: 'x' } },
  ];
  const proofToken = 'imgx-page-access-proof-v1.39090.1780643484083.7bd29284.QzeHlPIppa';
  const html = `
    <div data-reader-lazy-pages
         data-reader-imgx-access-url="/manga/1-foo/chapters/30/page-access"
         data-reader-imgx-render-mode="single"
         data-reader-imgx-proof-token="${proofToken}"
         data-reader-imgx-initial-pages="${encodeURIComponent(JSON.stringify(initialPages))}">
      <img class="page-media" data-page-index="0" data-imgx-page-index="0" data-imgx-access-url="/manga/1-foo/chapters/30/page-access" />
      <img class="page-media" data-page-index="1" data-imgx-page-index="1" data-imgx-access-url="/manga/1-foo/chapters/30/page-access" />
      <img class="page-media" data-page-index="2" data-imgx-page-index="2" data-imgx-access-url="/manga/1-foo/chapters/30/page-access" />
    </div>`;

  test('detects IMGX chapters and resolves the access URL', () => {
    const config = parseImgxReaderConfig(html, 'https://moetruyen.net/manga/1-foo/chapters/30');
    expect(config).not.toBeNull();
    expect(config.accessUrl).toBe('https://moetruyen.net/manga/1-foo/chapters/30/page-access');
    expect(config.totalPages).toBe(3);
    expect(config.initialPages).toHaveLength(1);
  });

  test('extracts the reader proof token', () => {
    const config = parseImgxReaderConfig(html, 'https://moetruyen.net/manga/1-foo/chapters/30');
    expect(config.proofToken).toBe(proofToken);
  });

  test('returns null for non-IMGX chapters', () => {
    const plain = '<div data-reader-lazy-pages><img class="page-media" src="https://i.truyen.moe/x.webp" data-page-index="0" /></div>';
    expect(parseImgxReaderConfig(plain, 'https://moetruyen.net/x')).toBeNull();
  });
});

describe('MoeTruyen IMGX page-access proof', () => {
  const token = 'imgx-page-access-proof-v1.39090.1780643484083.abc123.sigsig';
  const accessUrl = 'https://moetruyen.net/manga/1-foo/chapters/30/page-access';
  const userAgent = 'Mozilla/5.0 test-agent';

  test('throws when the proof token is missing', () => {
    expect(() => buildPageAccessProof({ accessUrl, userAgent, pageIndexes: [0] })).toThrow(/token/i);
  });

  test('produces a verifiable SHA-256 proof matching the reader algorithm', () => {
    const result = buildPageAccessProof({ token, accessUrl, userAgent, pageIndexes: [0, 1, 2] });
    expect(result.version).toBe(PROOF_VERSION);
    expect(result.token).toBe(token);
    expect(typeof result.issuedAt).toBe('number');
    expect(result.nonce).toMatch(/^[0-9a-f]{32}$/);

    // Recompute exactly as the server would (reader.js gn/_n) and compare.
    const tuple = [
      PROOF_VERSION,
      token,
      '/manga/1-foo/chapters/30/page-access',
      userAgent,
      '0,1,2',
      result.issuedAt,
      result.nonce,
    ].join('\n');
    const expected = crypto
      .createHash('sha256')
      .update(Buffer.from(tuple, 'utf-8'))
      .digest('base64')
      .replace(/\+/g, '-')
      .replace(/\//g, '_')
      .replace(/=+$/, '');
    expect(result.proof).toBe(expected);
  });

  test('hashes only the access URL pathname, not the full URL', () => {
    const withQuery = buildPageAccessProof({ token, accessUrl: `${accessUrl}?x=1`, userAgent, pageIndexes: [0] });
    const tuple = [PROOF_VERSION, token, '/manga/1-foo/chapters/30/page-access', userAgent, '0', withQuery.issuedAt, withQuery.nonce].join('\n');
    const expected = crypto.createHash('sha256').update(Buffer.from(tuple, 'utf-8')).digest('base64')
      .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    expect(withQuery.proof).toBe(expected);
  });
});
