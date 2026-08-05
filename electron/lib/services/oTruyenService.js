/**
 * OTruyen service — otruyen.cc / truyenhay24h.net
 *
 * Frontend wrapper của OTruyen API (otruyenapi.com).
 * Migrated to use ApiConnectorService base class.
 *
 * URL patterns được hỗ trợ:
 *   otruyen.cc/truyen-tranh/{slug}
 *   truyenhay24h.net/truyen/{slug}
 *   truyenhay24h.net/truyen/{slug}/chapter-{n}/  (chapter URL)
 */
const path = require('path');
const cheerio = require('cheerio');
const { ApiConnectorService } = require('../base/ApiConnectorService');
const { formatChapterTitle } = require('../utils/core/mangaUtils');

const DOMAIN = 'https://otruyen.cc/';
const LABEL = 'OTruyen';
const OTRUYEN_API = 'https://otruyenapi.com/v1/api';
const CDN_IMAGE_BASE = 'https://img.otruyenapi.com';
const REFERER = 'https://otruyen.cc/';

/**
 * Plain-text synopsis from API `item.content` (HTML) or frontend `<article><p>`.
 */
function extractOTruyenDescriptionFromContent(html) {
  const raw = String(html || '').trim();
  if (!raw) return '';

  const $ = cheerio.load(raw);
  const $paragraph = $('article p, p').first();
  if ($paragraph.length) {
    return $paragraph.text().trim().replace(/\s+/g, ' ').slice(0, 1000);
  }

  return $.root().text().trim().replace(/\s+/g, ' ').slice(0, 1000);
}

/**
 * OTruyen API client for OTruyen API
 */
class OTruyenApiClient {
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
   * Trích slug từ URL:
   *   /truyen-tranh/{slug}   — otruyen.cc
   *   /truyen/{slug}         — truyenhay24h.net
   *   /truyen/{slug}/chapter-{n}/  — chapter URL truyenhay24h.net (lấy slug phần đầu)
   */
  extractSlug(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      // /truyen-tranh/{slug}
      let m = /\/truyen-tranh\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
      // /truyen/{slug} hoặc /truyen/{slug}/chapter-...
      m = /\/truyen\/([^/?#]+)/.exec(pathname);
      if (m) return m[1];
    } catch { /* */ }
    return null;
  }

  /**
   * Kiểm tra URL có phải là chapter URL của truyenhay24h không
   * Dạng: /truyen/{slug}/chapter-{n}/
   */
  isChapterUrl(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      return /\/truyen\/[^/?#]+\/chapter-/.test(pathname);
    } catch {
      return false;
    }
  }

  /**
   * Trích chapter number từ URL chapter
   * /truyen/{slug}/chapter-5/ → "5"
   */
  extractChapterNumber(urlString) {
    try {
      const { pathname } = new URL(String(urlString || '').trim());
      const m = /\/chapter-([^/?#/]+)/.exec(pathname);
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
      ? (item.thumb_url.startsWith('http')
          ? item.thumb_url
          : `${cdnBase}/uploads/comics/${item.thumb_url}`)
      : '';

    // Lấy chapters từ server đầu tiên
    const serverData = item.chapters?.[0]?.server_data || [];
    const chapters = serverData.map((ch) => {
      const num = ch.chapter_name || '';
      const titlePart = ch.chapter_title ? ` - ${ch.chapter_title}` : '';
      return {
        // chapter_api_data là URL trực tiếp đến sv1.otruyencdn.com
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
        siteId: 'otruyen',
        sourceLabel: LABEL,
        description,
      },
      chapters,
    };
  }

  /**
   * Fetch chapter images from chapter URL
   * @param {string} chapterUrl - Chapter URL (can be chapter_api_data or truyenhay24h chapter URL)
   * @returns {Promise<Array<{imageUrl: string, ext: string}>>}
   */
  async fetchChapterImages(chapterUrl) {
    let apiChapterUrl = chapterUrl;

    // Nếu chapterUrl là URL của truyenhay24h (dạng /truyen/{slug}/chapter-{n}/)
    // cần resolve sang chapter_api_data từ OTruyen API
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

/**
 * OTruyen service using ApiConnectorService
 */
class OTruyenService extends ApiConnectorService {
  constructor() {
    const apiClient = new OTruyenApiClient();
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'otruyen',
      imageReferer: REFERER,
      apiClient,
    });
  }

  /**
   * Override getUserAgent to match OTruyen requirements
   * @returns {string}
   */
  getUserAgent() {
    return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
  }
}

// Create service instance
const service = new OTruyenService();
const apiClient = service.config.apiClient;

const OTRUYEN_LATEST_LIST_PATH = '/danh-sach/truyen-moi';

function normalizeOTruyenOriginBase(origin) {
  return String(origin || 'https://otruyen.cc').trim().replace(/\/$/, '');
}

function normalizeOTruyenCdnBase(cdn) {
  return String(cdn || CDN_IMAGE_BASE).trim().replace(/\/$/, '');
}

function formatOTruyenLatestChapterLabel(chaptersLatest) {
  const latest = Array.isArray(chaptersLatest) ? chaptersLatest[0] : null;
  if (!latest) return '';
  const num = String(latest.chapter_name || '').trim();
  const titlePart = String(latest.chapter_title || '').trim();
  if (num) return titlePart ? `Chương ${num} - ${titlePart}` : `Chương ${num}`;
  return String(latest.filename || '').trim();
}

function mapOTruyenApiItemToLatestRow(item, frontendBase, cdnBase) {
  const slug = String(item?.slug || '').trim();
  if (!slug) return null;
  const frontend = normalizeOTruyenOriginBase(frontendBase);
  const cdn = normalizeOTruyenCdnBase(cdnBase);
  const mangaUrl = `${frontend}/truyen-tranh/${slug}`;
  let coverUrl = '';
  const thumb = String(item?.thumb_url || '').trim();
  if (thumb) {
    coverUrl = thumb.startsWith('http') ? thumb : `${cdn}/uploads/comics/${thumb}`;
  }
  return {
    title: String(item?.name || slug).trim() || slug,
    mangaUrl,
    coverUrl,
    latestChapterLabel: formatOTruyenLatestChapterLabel(item?.chaptersLatest),
  };
}

function parseOTruyenListingPagination(pagination, fallbackPage) {
  const totalItems = Math.max(0, Number(pagination?.totalItems) || 0);
  const perPage = Math.max(1, Number(pagination?.totalItemsPerPage) || 24);
  const currentPage = Math.max(1, Number(pagination?.currentPage) || fallbackPage || 1);
  const totalPages = totalItems > 0 ? Math.max(1, Math.ceil(totalItems / perPage)) : 1;
  return { page: currentPage, totalPages };
}

/**
 * Tab Mới cập nhật — API `danh-sach/truyen-moi` hoặc tìm `tim-kiem?keyword=`.
 */
async function fetchLatestUpdates(options = {}) {
  const rawSearch = options.latestUpdatesSearch ?? options.searchQuery;
  const search_query = String(rawSearch || '').trim();
  const page = Math.max(1, Math.floor(Number(options.page) || 1));

  const apiPath = search_query
    ? `${OTRUYEN_API}/tim-kiem?keyword=${encodeURIComponent(search_query)}&page=${page}`
    : `${OTRUYEN_API}${OTRUYEN_LATEST_LIST_PATH}?page=${page}`;

  const r = await apiClient.fetchJson(apiPath);
  if (!r.ok) {
    return { ok: false, error: r.error || 'Không tải được danh sách OTruyen.' };
  }

  const data = r.data?.data || {};
  const rawItems = Array.isArray(data.items) ? data.items : [];
  const frontendBase = data.APP_DOMAIN_FRONTEND || DOMAIN;
  const cdnBase = data.APP_DOMAIN_CDN_IMAGE || CDN_IMAGE_BASE;
  const items = rawItems
    .map((item) => mapOTruyenApiItemToLatestRow(item, frontendBase, cdnBase))
    .filter(Boolean);
  const { page: resolvedPage, totalPages } = parseOTruyenListingPagination(
    data.params?.pagination,
    page,
  );

  return {
    ok: true,
    siteId: 'otruyen',
    page: resolvedPage,
    totalPages,
    items,
  };
}

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
  fetchLatestUpdates,
  mapOTruyenApiItemToLatestRow,
  formatOTruyenLatestChapterLabel,
  parseOTruyenListingPagination,
  extractOTruyenDescriptionFromContent,
  // Export for backward compatibility
  extractSlug: (url) => service.config.apiClient.extractSlug(url),
};