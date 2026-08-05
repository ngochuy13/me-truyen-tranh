/**
 * HappyMH (嗨皮漫画) service — ApiConnectorService + BrowserWindow CF bypass.
 * Image CDN requires Electron net.fetch (Node fetch → Cloudflare 403).
 */
const { ApiConnectorService } = require('../base/ApiConnectorService');
const { HappymhApiClient, LABEL, SITE_ORIGIN, getBrowserSession } = require('../api-clients/happymhApiClient');
const { HAPPYMH_IMAGE_REFERER } = require('../utils/connector/connectorReferer');
const { downloadHappymhImageToFile } = require('../utils/connector/happymhImageDownload');

class HappymhService extends ApiConnectorService {
  constructor() {
    const api_client = new HappymhApiClient();
    super({
      domain: SITE_ORIGIN + '/',
      label: LABEL,
      siteId: 'happymh',
      apiClient: api_client,
      imageReferer: HAPPYMH_IMAGE_REFERER,
    });
    this.api_client = api_client;
  }

  getReferer() {
    return HAPPYMH_IMAGE_REFERER;
  }

  getUserAgent() {
    const session = getBrowserSession();
    return session.userAgent || super.getUserAgent();
  }

  getImageHeaders(referer) {
    const headers = super.getImageHeaders(referer || HAPPYMH_IMAGE_REFERER);
    // Prefer JPEG from CDN (Accept: webp + ?q=50 returns webp)
    headers.Accept = 'image/jpeg,image/png,image/webp,image/*,*/*;q=0.8';
    const session = getBrowserSession();
    if (session.cookieHeader) {
      headers.Cookie = session.cookieHeader;
    }
    if (session.userAgent) {
      headers['User-Agent'] = session.userAgent;
    }
    return headers;
  }

  /**
   * Override: Cloudflare on ruicdn blocks Node fetch; use Chromium net.fetch.
   */
  async downloadImageWithRetry(imageUrl, filePath, headers, maxAttempts = 3, imageInfo = {}, shouldAbort) {
    const IMAGE_FETCH_TIMEOUT_MS = 30_000;
    const abort_controller = new AbortController();
    const timer = setTimeout(() => abort_controller.abort(), IMAGE_FETCH_TIMEOUT_MS);
    let poll_interval;
    if (typeof shouldAbort === 'function') {
      poll_interval = setInterval(() => {
        if (shouldAbort()) abort_controller.abort();
      }, 300);
    }

    try {
      return await downloadHappymhImageToFile(
        imageUrl,
        filePath,
        headers,
        abort_controller.signal
      );
    } finally {
      clearTimeout(timer);
      if (poll_interval) clearInterval(poll_interval);
    }
  }
}

const service = new HappymhService();

function load(url, options = {}) {
  return service.load(url, options);
}

function downloadChapter(payload, connector = LABEL) {
  return service.downloadChapter(payload, connector);
}

module.exports = {
  LABEL,
  SITE_ORIGIN,
  load,
  downloadChapter,
  service,
  HappymhService,
};
