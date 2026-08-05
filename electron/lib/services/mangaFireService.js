/**
 * MangaFire Service using ApiConnectorService
 *
 * Provides access to MangaFire manga site via the new REST API.
 * Supports multiple languages (English by default).
 */

const { ApiConnectorService } = require('../base/ApiConnectorService');
const { MangaFireApiClient, IMG_REFERER } = require('../api-clients/mangaFireClient');

const SITE_DOMAIN = 'https://mangafire.to';
const LABEL = 'MangaFire';

/**
 * MangaFire Service Class
 * Extends ApiConnectorService with MangaFire-specific API client.
 *
 * The new REST API returns direct image URLs — no descrambling,
 * no browser session warmup, no CDP interception needed.
 */
class MangaFireService extends ApiConnectorService {
  constructor() {
    super({
      domain: SITE_DOMAIN,
      label: LABEL,
      siteId: 'mangafire',
      apiClient: new MangaFireApiClient(),
      imageReferer: IMG_REFERER,
    });
  }

  /**
   * Override getReferer to use MangaFire image referer
   * @param {object} payload - Download payload
   * @returns {string} Referer URL
   */
  getReferer(payload) {
    return payload?.chapterUrl || payload?.mangaUrl || IMG_REFERER;
  }

  getImageHeaders(referer) {
    return {
      ...super.getImageHeaders(referer),
      Origin: 'https://mangafire.to',
    };
  }

  /**
   * Load manga with language selection support
   * @param {string} url - Manga URL
   * @param {string} language - Language code (default: 'en')
   * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
   */
  async load(url, language = 'en') {
    const lang = String(language || 'en').toLowerCase();
    return super.load(url, { mangaFireLanguage: lang });
  }
}

// Create service instance
const service = new MangaFireService();

/**
 * Load manga information and chapters
 * @param {string} url - Manga URL
 * @param {string} language - Language code (default: 'en')
 * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
 */
function load(url, language = 'en') {
  return service.load(url, language);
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
  SITE_DOMAIN,
  LABEL,
  load,
  downloadChapter,
  // Export for testing and compatibility
  service,
  MangaFireService,
};
