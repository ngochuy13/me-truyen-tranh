/**
 * VnNextStory Service
 * Site: vnnext-story.com
 *
 * Frontend wrapper của OTruyen API (otruyenapi.com).
 * URL pattern: /story/{slug}--{mongodb-id}
 * Chapter URL: /chapter/{chapter-mongodb-id}
 */
const path = require('path');
const { ApiConnectorService } = require('../base/ApiConnectorService');
const { formatChapterTitle } = require('../utils/core/mangaUtils');

const DOMAIN = 'https://vnnext-story.com/';
const LABEL = 'VnNext Story';
const SITE_ID = 'vnnextstory';
const OTRUYEN_API = 'https://otruyenapi.com/v1/api';
const CDN_IMAGE_BASE = 'https://img.otruyenapi.com';
const REFERER = 'https://vnnext-story.com/';

class VnNextStoryApiClient {
  constructor() {
    this.userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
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
   * Trích slug từ /story/{slug}--{mongodb-id}
   * Ví dụ: /story/tom-lai-la-em-de-thuong-duoc-chua--658e76bc68e54cf5b508fcb0
   *   → slug = "tom-lai-la-em-de-thuong-duoc-chua"
   */
  extractSlug(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      const m = /\/story\/([^/?#]+)/.exec(pathname);
      if (m) {
        const full = m[1];
        const doubleDashIdx = full.lastIndexOf('--');
        return doubleDashIdx >= 0 ? full.substring(0, doubleDashIdx) : full;
      }
    } catch { /* */ }
    return null;
  }

  extractChapterId(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      const m = /\/chapter\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
    } catch { /* */ }
    return null;
  }

  isVnNextChapterUrl(urlString) {
    try {
      const u = new URL(String(urlString || '').trim());
      return u.hostname.includes('vnnext-story') && /\/chapter\//.test(u.pathname);
    } catch {
      return false;
    }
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
      ? (item.thumb_url.startsWith('http')
          ? item.thumb_url
          : `${cdnBase}/uploads/comics/${item.thumb_url}`)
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

    return {
      ok: true,
      manga: {
        title: item.name || slug,
        coverUrl,
        mangaUrl: url,
        siteId: SITE_ID,
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  async fetchChapterImages(chapterUrl) {
    let apiChapterUrl = chapterUrl;

    // Resolve vnnext-story frontend chapter URL → CDN API URL
    if (this.isVnNextChapterUrl(chapterUrl)) {
      const chId = this.extractChapterId(chapterUrl);
      if (!chId) throw new Error('Không đọc được chapter ID từ URL.');
      apiChapterUrl = `https://sv1.otruyencdn.com/v1/api/chapter/${chId}`;
    }

    const r = await this.fetchJson(apiChapterUrl);
    if (!r.ok) throw new Error(`Không tải được API chương: ${r.error}`);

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

class VnNextStoryService extends ApiConnectorService {
  constructor() {
    const apiClient = new VnNextStoryApiClient();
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

const service = new VnNextStoryService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
  extractSlug: (url) => service.config.apiClient.extractSlug(url),
};
