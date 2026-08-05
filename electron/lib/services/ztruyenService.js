/**
 * ZTruyen service — ztruyen.io.vn
 *
 * Frontend wrapper của OTruyen API (otruyenapi.com).
 * Migrated to use ApiConnectorService base class.
 */
const path = require('path');
const { ApiConnectorService } = require('../base/ApiConnectorService');
const { formatChapterTitle } = require('../utils/core/mangaUtils');

const DOMAIN = 'https://ztruyen.io.vn/';
const LABEL = 'ZTruyen';
const OTRUYEN_API = 'https://otruyenapi.com/v1/api';
const CDN_IMAGE_BASE = 'https://img.otruyenapi.com';
const REFERER = 'https://ztruyen.io.vn/';

/**
 * ZTruyen API client for OTruyen API
 */
class ZTruyenApiClient {
  constructor() {
    this.userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
  }

  /**
   * Fetch JSON from API endpoint
   * @param {string} url - API URL
   * @returns {Promise<{ok: boolean, data?: any, error?: string}>}
   */
  async fetchJson(url) {
    const res = await fetch(url, {
      headers: {
        Accept: 'application/json',
        Referer: REFERER,
        'User-Agent': this.userAgent,
      },
    });
    if (!res.ok) return { ok: false, error: `HTTP ${res.status}` };
    try {
      const data = await res.json();
      return { ok: true, data };
    } catch {
      return { ok: false, error: 'JSON parse error' };
    }
  }

  /**
   * Extract slug from ZTruyen URL
   * @param {string} urlString - ZTruyen URL
   * @returns {string|null} - Extracted slug or null
   */
  extractSlug(urlString) {
    try {
      const { pathname } = new URL(urlString);
      const m = /\/truyen-tranh\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
    } catch { /* */ }
    return null;
  }

  /**
   * Load manga information from URL
   * @param {string} url - Manga URL
   * @param {object} [options] - Load options
   * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
   */
  async load(url, options = {}) {
    const slug = this.extractSlug(String(url || '').trim());
    if (!slug) return { ok: false, error: 'Không nhận diện được slug truyện từ URL.' };

    const r = await this.fetchJson(`${OTRUYEN_API}/truyen-tranh/${slug}`);
    if (!r.ok) return { ok: false, error: r.error };

    const { item, APP_DOMAIN_CDN_IMAGE } = r.data?.data || {};
    if (!item) return { ok: false, error: 'API không trả về dữ liệu truyện.' };

    const cdnBase = APP_DOMAIN_CDN_IMAGE || CDN_IMAGE_BASE;
    const coverUrl = item.thumb_url
      ? (item.thumb_url.startsWith('http') ? item.thumb_url : `${cdnBase}/uploads/comics/${item.thumb_url}`)
      : '';

    // Lấy chapters từ server đầu tiên
    const serverData = item.chapters?.[0]?.server_data || [];
    const chapters = serverData.map((ch) => {
      const num = ch.chapter_name || '';
      const titlePart = ch.chapter_title ? ` - ${ch.chapter_title}` : '';
      return {
        url: ch.chapter_api_data,
        title: formatChapterTitle(`Chương ${num}${titlePart}`),
      };
    });

    return {
      ok: true,
      manga: {
        title: item.name || slug,
        coverUrl: coverUrl,
        mangaUrl: url,
        siteId: 'ztruyen',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Fetch chapter images from chapter API URL
   * @param {string} chapterUrl - Chapter API URL (chapter_api_data)
   * @returns {Promise<Array<{imageUrl: string, ext: string}>>}
   */
  async fetchChapterImages(chapterUrl) {
    // chapterUrl là chapter_api_data URL (sv1.otruyencdn.com/v1/api/chapter/{id})
    const r = await this.fetchJson(chapterUrl);
    if (!r.ok) {
      throw new Error(`Không tải được API chương: ${r.error}`);
    }

    const chItem = r.data?.data?.item;
    const domainCdn = r.data?.data?.domain_cdn || 'https://sv1.otruyencdn.com';
    if (!chItem?.chapter_image?.length) {
      throw new Error('Không lấy được danh sách ảnh chương.');
    }

    const chapterPath = chItem.chapter_path || '';
    return chItem.chapter_image.map((img) => {
      const ext = path.extname(img.image_file).toLowerCase().replace(/^\./, '') || 'jpg';
      const safeExt = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'avif'].includes(ext) ? ext : 'jpg';
      const imageUrl = `${domainCdn}/${chapterPath}/${img.image_file}`;
      return { imageUrl, ext: safeExt };
    });
  }
}

/**
 * ZTruyen service using ApiConnectorService
 */
class ZTruyenService extends ApiConnectorService {
  constructor() {
    const apiClient = new ZTruyenApiClient();
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'ztruyen',
      imageReferer: REFERER,
      apiClient,
    });
  }

  /**
   * Override getUserAgent to match ZTruyen requirements
   * @returns {string}
   */
  getUserAgent() {
    return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
  }
}

// Create service instance
const service = new ZTruyenService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};