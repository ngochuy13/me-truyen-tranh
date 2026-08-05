/**
 * HappyMH CDN images (ruicdn.happymh.com) are Cloudflare-protected.
 * Node.js fetch is blocked (403); Electron net.fetch uses Chromium TLS and succeeds.
 */
const fs = require('fs');
const path = require('path');

/**
 * Resolve Electron net.fetch, or null outside Electron.
 * @returns {typeof fetch | null}
 */
function getElectronNetFetch() {
  try {
    const electron = require('electron');
    if (electron?.net?.fetch) return electron.net.fetch.bind(electron.net);
  } catch {
    /* not in Electron */
  }
  return null;
}

/**
 * Download one HappyMH image via Chromium network stack.
 * @param {string} image_url
 * @param {string} file_path
 * @param {object} headers
 * @param {AbortSignal} [signal]
 * @param {typeof fetch} [fetch_impl] - injectable for tests
 * @returns {Promise<{ok: boolean, status?: number, error?: string}>}
 */
async function downloadHappymhImageToFile(image_url, file_path, headers, signal, fetch_impl) {
  const fetch_fn = fetch_impl || getElectronNetFetch();
  if (!fetch_fn) {
    return { ok: false, error: 'Electron net.fetch unavailable' };
  }

  try {
    const response = await fetch_fn(image_url, {
      headers: headers || {},
      redirect: 'follow',
      ...(signal ? { signal } : {}),
    });

    if (!response.ok) {
      return { ok: false, status: response.status };
    }

    const buffer = Buffer.from(await response.arrayBuffer());
    if (!buffer.length) {
      return { ok: false, error: 'Empty image body' };
    }

    // Reject Cloudflare HTML challenge pages mistaken for images
    const head_text = buffer.subarray(0, 32).toString('utf8').toLowerCase();
    if (head_text.includes('<!doctype') || head_text.includes('<html')) {
      return { ok: false, status: response.status || 403, error: 'Cloudflare HTML instead of image' };
    }

    fs.mkdirSync(path.dirname(file_path), { recursive: true });
    fs.writeFileSync(file_path, buffer);
    return { ok: true };
  } catch (err) {
    return { ok: false, error: err?.message || String(err) };
  }
}

module.exports = {
  downloadHappymhImageToFile,
  getElectronNetFetch,
};
