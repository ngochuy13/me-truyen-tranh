/**
 * TruyenGiHot service — truyengihot.org
 *
 * Frontend wrapper của OTruyen API (otruyenapi.com).
 *
 * URL patterns:
 *   truyengihot.org/truyen/{slug}
 *   truyengihot.org/doc/{slug}/{chapter}
 */
const path = require('path');
const { ApiConnectorService } = require('../base/ApiConnectorService');
const { formatChapterTitle } = require('../utils/core/mangaUtils');
const { extractOTruyenDescriptionFromContent } = require('./oTruyenService');

const DOMAIN = 'https://truyengihot.org/';
const LABEL = 'TruyenGiHot';
const SITE_ID = 'truyengihot';
const OTRUYEN_API = 'https://otruyenapi.com/v1/api';
const CDN_IMAGE_BASE = 'https://img.otruyenapi.com';
const REFERER = 'https://truyengihot.org/';

class TruyenGiHotApiClient {
  constructor() {
    this.userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
  }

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
   * Trích slug từ URL:
   *   /truyen/{slug}
   *   /doc/{slug}/{chapter}
   */
  extractSlug(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      let m = /\/truyen-tranh\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
      m = /\/truyen\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
      m = /\/doc\/([^/?#]+)\/[^/?#]+/.exec(pathname);
      if (m) return m[1];
    } catch {
      /* */
    }
    return null;
  }

  isChapterUrl(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      return /\/doc\/[^/?#]+\/[^/?#]+/.test(pathname);
    } catch {
      return false;
    }
  }

  extractChapterNumber(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      const m = /\/doc\/[^/?#]+\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
    } catch {
      /* */
    }
    return null;
  }

  async load(url, options = {}) {
    const slug = this.extractSlug(String(url || '').trim());
    if (!slug) return { ok: false, error: 'Không nhận diện được slug truyện từ URL.' };

    const r = await this.fetchJson(`${OTRUYEN_API}/truyen-tranh/${slug}`);
    if (!r.ok) return { ok: false, error: r.error };

    const { item, APP_DOMAIN_CDN_IMAGE } = r.data?.data || {};
    if (!item) return { ok: false, error: 'API không trả về dữ liệu truyện.' };

    const cdnBase = APP_DOMAIN_CDN_IMAGE || CDN_IMAGE_BASE;
    const coverUrl = item.thumb_url
      ? item.thumb_url.startsWith('http')
        ? item.thumb_url
        : `${cdnBase}/uploads/comics/${item.thumb_url}`
      : '';

    const serverData = item.chapters?.[0]?.server_data || [];
    const chapters = serverData.map((ch) => {
      const num = ch.chapter_name || '';
      const titlePart = ch.chapter_title ? ` - ${ch.chapter_title}` : '';
      return {
        url: ch.chapter_api_data,
        title: formatChapterTitle(`Chương ${num}${titlePart}`),
        chapterName: num,
      };
    });

    const description = extractOTruyenDescriptionFromContent(item.content);

    return {
      ok: true,
      manga: {
        title: item.name || slug,
        coverUrl,
        mangaUrl: url,
        siteId: SITE_ID,
        sourceLabel: LABEL,
        description,
      },
      chapters,
    };
  }

  async fetchChapterImages(chapterUrl) {
    let apiChapterUrl = chapterUrl;

    if (this.isChapterUrl(chapterUrl)) {
      const chNum = this.extractChapterNumber(chapterUrl);
      const slug = this.extractSlug(chapterUrl);
      if (slug && chNum) {
        const r = await this.fetchJson(`${OTRUYEN_API}/truyen-tranh/${slug}`);
        if (!r.ok) {
          throw new Error(`Không tải được API truyện: ${r.error}`);
        }
        const serverData = r.data?.data?.item?.chapters?.[0]?.server_data || [];
        const found = serverData.find((ch) => String(ch.chapter_name) === String(chNum));
        if (!found) {
          throw new Error(`Không tìm thấy chapter ${chNum} trong API.`);
        }
        apiChapterUrl = found.chapter_api_data;
      }
    }

    const r = await this.fetchJson(apiChapterUrl);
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

class TruyenGiHotService extends ApiConnectorService {
  constructor() {
    const apiClient = new TruyenGiHotApiClient();
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: SITE_ID,
      imageReferer: REFERER,
      apiClient,
    });
  }

  getUserAgent() {
    return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
  }
}

const service = new TruyenGiHotService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
  extractSlug: (url) => service.config.apiClient.extractSlug(url),
  extractChapterNumber: (url) => service.config.apiClient.extractChapterNumber(url),
  isChapterUrl: (url) => service.config.apiClient.isChapterUrl(url),
};
