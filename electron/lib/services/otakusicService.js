/**
 * Otakusic connector - migrated to HtmlConnectorService
 * 
 * Special characteristics:
 * - Uses FlareSolverr to bypass Cloudflare
 * - Uses API endpoints for manga details and chapter images
 * - Requires user cookies for authentication
 * - Custom image fetching via paginated API
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const cookieManager = require('../utils/storage/cookieManager');
const { fetchHtml } = require('../utils/connector/htmlConnectorUtils');
const { formatChapterTitle } = require('../utils/core/mangaUtils');

const API_BASE = 'https://otakusic.com/api/v1';
const IMG_REFERER = 'https://otakusic.com/';
const DOMAIN = 'https://otakusic.com/';
const LABEL = 'Otakusic';

/**
 * Otakusic service implementation.
 * Extends HtmlConnectorService but overrides most methods due to special API-based nature.
 */
class OtakusicService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'otakusic',
      imageReferer: IMG_REFERER,
      // Dummy selectors since we override load() completely
      selectors: {
        chapterLinks: 'a',
        title: 'h1',
        cover: 'img',
      },
      requiresCookie: true,
    });
  }



  async fetchApiJson(apiUrl, referer, log) {
    const { fetchRenderedHtml } = require('../utils/renderedFetch');
    
    // Sử dụng BrowserWindow ẩn thay vì fetch() để bypass triệt để Cloudflare (vì fetch() bị lộ TLS fingerprint của NodeJS)
    let r = { ok: false, html: '' };
    try {
      const html = await fetchRenderedHtml(apiUrl, { timeout: 30000, waitAfterLoad: 1000 });
      r = { ok: true, html };
    } catch (err) {
      r = { ok: false, error: err.message };
    }

    if (typeof log === 'function') {
      log(`[Otakusic] API fetch status: ${r.ok ? 'ok' : r.error} | url: ${apiUrl}`, 'info');
    }

    if (!r.ok) return null;

    const t = (r.html || '').trim();
    if (!t) return null;

    // FlareSolverr browser wraps JSON response in <html><body><pre>...</pre></body></html>
    // Need to extract <pre> content before parsing JSON
    let jsonStr = t;
    if (t.startsWith('<')) {
      const preMatch = t.match(/<pre[^>]*>([\s\S]*?)<\/pre>/i);
      if (preMatch) {
        jsonStr = preMatch[1].trim();
      } else {
        // No <pre> → might be actual Cloudflare challenge page
        process.stderr.write(`[Otakusic] API returned HTML without <pre> (Cloudflare challenge or login redirect)\n`);
        return null;
      }
    }

    try {
      return JSON.parse(jsonStr);
    } catch {
      return null;
    }
  }

  /**
   * Extract manga slug from URL.
   */
  extractMangaSlug(url) {
    const s = String(url || '');
    let m = s.match(/\/chi-tiet\/([^/?#]+)/);
    if (m) return m[1];
    m = s.match(/\/doc-truyen\/([^/?#]+)/);
    if (m) return m[1];
    try {
      const u = new URL(s);
      const parts = u.pathname.split('/').filter(Boolean);
      for (let i = parts.length - 1; i >= 0; i--) {
        if (parts[i] && !parts[i].startsWith('chuong')) return parts[i];
      }
    } catch { /* */ }
    return null;
  }

  /**
   * Find title from HTML using various selectors.
   */
  findTitle($) {
    let t = $('h1').first().text().trim();
    if (t) return t;
    t = $('h1.font-bold').first().text().trim();
    if (t) return t;
    t = $('title').first().text().replace(/\s*\|.*$/, '').trim();
    return t || '';
  }

  /**
   * Find cover URL from HTML using various selectors.
   */
  findCoverUrl($) {
    // Try common selectors in priority order
    const selectors = [
      'img[src*="img.otakusic.com"][src*="/manga/uploads/manga/"]',
      'img[src*="img.otakusic.com"]',
      '.manga-cover img',
      '.book-cover img',
      '.cover img',
      'img.cover',
      'img[class*="cover"]',
      'img[alt*="cover"]',
    ];
    for (const sel of selectors) {
      const src = $(sel).first().attr('src') || '';
      if (src && !src.includes('logo') && !src.includes('avatar')) return src.trim();
    }
    const og = $('meta[property="og:image"]').attr('content');
    if (og && !og.includes('logo')) return og.trim();
    return '';
  }

  /**
   * Override load() method to use Otakusic's API-based approach.
   */
  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };

    const slug = this.extractMangaSlug(trimmed);

    let title = '';
    let coverUrl = '';

    // Step 1a: Try to get title/cover from API detail (faster, no HTML parsing needed)
    if (slug) {
      const detailApiUrl = `${API_BASE}/manga/${encodeURIComponent(slug)}`;
      const detail = await this.fetchApiJson(detailApiUrl, DOMAIN);
      if (detail) {
        const d = detail.data || detail;
        if (d.title) title = String(d.title).trim();
        if (d.name) title = title || String(d.name).trim();
        // Cover can be in various fields
        const rawCover = d.cover_url || d.cover || d.thumbnail || d.image || d.thumb || '';
        if (rawCover) {
          coverUrl = rawCover.startsWith('http') ? rawCover : `https://img.otakusic.com/${rawCover.replace(/^\//, '')}`;
        }
      }
    }

    // Step 1b: Fallback — parse HTML if API doesn't return enough
    if (!title || !coverUrl) {
      const { fetchRenderedHtml } = require('../utils/renderedFetch');
      let pageResult = { ok: false, html: '' };
      try {
        const html = await fetchRenderedHtml(trimmed, { timeout: 30000, waitAfterLoad: 1000 });
        pageResult = { ok: true, html };
      } catch (err) {
        pageResult = { ok: false, error: err.message };
      }
      if (pageResult.ok && pageResult.html) {
        const html = pageResult.html;
        const $ = cheerio.load(html);
        if (!title) title = this.findTitle($);
        if (!coverUrl) coverUrl = this.findCoverUrl($);
      }
    }

    if (!title && slug) title = slug;
    if (!coverUrl && slug) {
      // Try common cover patterns for otakusic
      coverUrl = `https://img.otakusic.com/manga/uploads/manga/${slug}/cover.jpg`;
    }

    // Step 2: Fetch chapters API via FlareSolverr
    const chapters = [];
    if (slug) {
const logger = require('../utils/core/logger').createLogger('Otakusic');

      const apiUrl = `${API_BASE}/manga/chapters/${encodeURIComponent(slug)}`;
      const referer = `https://otakusic.com/chi-tiet/${slug}`;
      const root = await this.fetchApiJson(apiUrl, referer, (msg, level) => logger.debug(msg));
      if (root && root.success && Array.isArray(root.data)) {
        for (const obj of root.data) {
          const chapterSlug = obj.chapter_slug;
          const chapterName = obj.chapter_name != null ? String(obj.chapter_name) : '';
          const chapterTitle = obj.chapter_title != null ? String(obj.chapter_title) : '';
          if (!chapterSlug) continue;
          const isLocked = obj.is_locked === true;
          const status = obj.status != null ? String(obj.status) : 'active';
          if (isLocked || status !== 'active') continue;
          let ct = `Chương ${chapterName}`;
          if (chapterTitle) ct += ` - ${chapterTitle}`;
          chapters.push({
            url: `https://otakusic.com/doc-truyen/${slug}/${chapterSlug}`,
            title: formatChapterTitle(ct),
          });
        }
      }
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'otakusic',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Extract images API URL from chapter URL.
   */
  extractImagesApiUrl(chapterUrl) {
    const m = String(chapterUrl).match(/\/doc-truyen\/([^/?#]+)\/([^/?#]+)/);
    if (!m) return null;
    return `${API_BASE}/manga/${m[1]}/${m[2]}/images`;
  }

  /**
   * Extract image URL from API response element.
   */
  extractImageUrl(el) {
    if (el && typeof el === 'object') {
      for (const k of ['image_url', 'url', 'src']) {
        if (el[k] != null && typeof el[k] === 'string') return el[k];
      }
    }
    if (typeof el === 'string') return el;
    return '';
  }

  /**
   * Fetch all chapter image URLs from paginated API.
   */
  async fetchAllChapterImageUrls(imagesApiUrl, log) {
    const urls = [];
    let pageNum = 1;
    let hasMore = true;
    while (hasMore) {
      const root = await this.fetchApiJson(`${imagesApiUrl}?page=${pageNum}`, null, log);
      if (!root || !Array.isArray(root.data)) break;
      for (const el of root.data) {
        const u = this.extractImageUrl(el);
        if (u) urls.push(u);
      }
      hasMore = root.has_more === true;
      pageNum += 1;
      if (pageNum > 200) break; // Safety limit
    }
    return urls;
  }

  /**
   * Get file extension from URL.
   */
  getFileExt(u) {
    try {
      const pathOnly = String(u).split('?')[0];
      const seg = pathOnly.split('.').pop() || '';
      const e = seg.toLowerCase();
      if (['jpg', 'jpeg', 'png', 'gif', 'webp'].includes(e)) return e;
    } catch { /* */ }
    return 'webp';
  }

  /**
   * Override fetchChapterImages() to use Otakusic's API-based image fetching.
   */
  async fetchChapterImages(chapterUrl, referer) {
    const imagesApiUrl = this.extractImagesApiUrl(chapterUrl);
    if (!imagesApiUrl) {
      throw new Error('Không suy ra được API ảnh từ URL chương.');
    }

const logger = require('../utils/core/logger').createLogger('Otakusic');

    const rawList = await this.fetchAllChapterImageUrls(imagesApiUrl, (msg, level) => {
      logger.debug(msg);
    });

    if (!rawList.length) {
      throw new Error('API không trả về ảnh. Cập nhật cookie Otakusic trong sidebar.');
    }

    // Convert to expected format
    return rawList.map(imageUrl => ({
      imageUrl,
      ext: this.getFileExt(imageUrl),
    }));
  }

  /**
   * Override getReferer() to use Otakusic's image referer.
   */
  getReferer(payload) {
    return IMG_REFERER;
  }
}

const service = new OtakusicService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};