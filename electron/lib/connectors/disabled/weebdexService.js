/**
 * WeebDex Service using ApiConnectorService
 * Migrated from the original weebdexService.js to use the new base class architecture
 */

const { ApiConnectorService } = require('../base/ApiConnectorService');
const { WeebDexApiClient } = require('./weebdexApiClient');

const DOMAIN = 'https://weebdex.org/';
const LABEL = 'WeebDex';

/**
 * WeebDex Service Class
 * Extends ApiConnectorService with WeebDex-specific API client
 */
class WeebDexService extends ApiConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'weebdex',
      apiClient: new WeebDexApiClient(),
      imageReferer: DOMAIN,
    });
  }

  /**
   * Override getReferer to use WeebDex chapter URL as referer for images
   * @param {object} payload - Download payload
   * @returns {string} Referer URL
   */
  getReferer(payload) {
    // Use chapter URL as referer for WeebDex CDN
    return payload.chapterUrl || DOMAIN;
  }

  /**
   * Override getImageHeaders to include WeebDex-specific headers
   * @param {string} referer - Referer URL
   * @returns {object} Headers object
   */
  getImageHeaders(referer) {
    return {
      Referer: referer,
      'User-Agent': this.getUserAgent(),
      Accept: 'image/avif,image/webp,image/*,*/*;q=0.8',
      Origin: 'https://weebdex.org',
    };
  }

  /**
   * Load manga with language selection support
   * Preserves the language selection logic from the original service
   * @param {string} url - Manga URL
   * @param {string} language - Language code (vi/en)
   * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
   */
  async load(url, language = 'vi') {
    // Validate language parameter (WeebDex supports vi/en)
    const validLanguages = ['vi', 'en'];
    const normalizedLang = String(language || 'vi').toLowerCase();
    const lang = validLanguages.includes(normalizedLang) ? normalizedLang : 'vi';
    
    return super.load(url, { mangadexLanguage: lang });
  }
}

// Create service instance
const service = new WeebDexService();

/**
 * Load manga information and chapters
 * @param {string} url - Manga URL
 * @param {string} language - Language code (vi/en)
 * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
 */
function load(url, language = 'vi') {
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
  DOMAIN,
  LABEL,
  load,
  downloadChapter,
  // Export for testing and compatibility
  service,
  WeebDexService,
};