/**
 * Truyendex Service using ApiConnectorService
 * Migrated from the original truyendexService.js to use the new base class architecture
 * Truyendex uses a proxy to MangaDex API at api-proxy.truyendex.xyz
 */

const { ApiConnectorService } = require('../base/ApiConnectorService');
const { TruyendexApiClient } = require('./truyendxApiClient');

const API_ROOT = 'https://api-proxy.truyendex.xyz';
const SITE_DOMAIN = 'https://truyendex.xyz/';
const LABEL = 'Truyendex';

/**
 * Truyendex Service Class
 * Extends ApiConnectorService with Truyendex-specific API client
 */
class TruyendexService extends ApiConnectorService {
  constructor() {
    super({
      domain: SITE_DOMAIN,
      label: LABEL,
      siteId: 'truyendex',
      apiClient: new TruyendexApiClient(),
      imageReferer: SITE_DOMAIN,
    });
  }

  /**
   * Override getReferer to use MangaDex chapter URL as referer for images
   * Truyendex uses MangaDex at-home API, so we need MangaDex chapter URL as referer
   * @param {object} payload - Download payload
   * @returns {string} Referer URL
   */
  getReferer(payload) {
    // Extract chapter ID from Truyendex URL and convert to MangaDex URL
    const { extractChapterId } = require('./truyendxApiClient');
    const chapterId = extractChapterId(payload.chapterUrl);
    if (chapterId) {
      return `https://mangadex.org/chapter/${chapterId}`;
    }
    return SITE_DOMAIN;
  }
}

// Create service instance
const service = new TruyendexService();

/**
 * Load manga information and chapters
 * @param {string} url - Manga URL
 * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
 */
function load(url) {
  return service.load(url);
}

/**
 * Download chapter using the base class template method
 * @param {object} payload - Download configuration
 * @param {string} connector - Connector label
 * @returns {Promise<{ok: boolean, successCount?: number, totalPages?: number, failedPageIndices?: array}>}
 */
function downloadChapter(payload, connector = LABEL) {
  return service.downloadChapter(payload, connector);
}

module.exports = {
  API_ROOT,
  SITE_DOMAIN,
  LABEL,
  load,
  downloadChapter,
  // Export for testing and compatibility
  service,
  TruyendexService,
};
