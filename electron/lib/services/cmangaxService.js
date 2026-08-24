/**
 * CMangaX Service - Migrated to HtmlConnectorService
 * Site: cmangax*.com (Cloudflare-protected Vietnamese manga site)
 * 
 * Features:
 * - API-based chapter list and image fetching
 * - HTML fallback for image scraping
 * - Session-based cookie management
 * - Multi-page chapter list support
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const { formatChapterTitle } = require('../utils/core/mangaUtils');
const {
  USER_AGENT,
  resolveUrl,
  getFileExt,
  isValidImgSrc,
  getImageSrcFromEl,
  fetchHtml,
} = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://cmangax18.com/';
const LABEL = 'CMangaX';

// Basic selectors (not used due to API-based approach)
const SELECTORS = {
  chapterLinks: 'ul.list-chapter li a, #list-chapter li a, .list-chapter a, .chapter-list a',
  title: 'h1.title-manga, h1.manga-title, h1',
  cover: 'img.image-thumb, .book_avatar img, .manga-info img',
};

// ─── URL helpers ─────────────────────────────────────────────────────────────

function extractAlbumId(urlString) {
  const seg = String(urlString || '').split('?')[0].replace(/\/+$/, '').split('/').pop() || '';
  const m = seg.match(/(\d+)$/);
  return m ? m[1] : '';
}

function extractChapterId(urlString) {
  // /chapter-298-3431137 → "3431137" (last number after final dash)
  const seg = String(urlString || '').split('?')[0].replace(/\/+$/, '').split('/').pop() || '';
  const all = seg.match(/\d+/g);
  return all ? all[all.length - 1] : '';
}

function getOrigin(urlString) {
  try {
    const u = new URL(String(urlString).trim());
    return `${u.protocol}//${u.host}/`;
  } catch { return DOMAIN; }
}

/**
 * Fetch JSON API using HtmlConnectorUtils fetchHtml which handles cookies automatically
 */
async function fetchJsonAPI(url, referer) {
  const fetched = await fetchHtml(url, {
    siteId: 'cmangax',
    requiresCookie: true,
    referer,
    headers: {
      Accept: 'application/json, text/plain, */*',
      'X-Requested-With': 'XMLHttpRequest',
    },
  });

  if (!fetched.ok) return fetched;
  
  try {
    return { ok: true, data: JSON.parse(fetched.html) };
  } catch {
    // If returns CF challenge HTML instead of JSON
    if (fetched.html.trim().startsWith('<')) {
      return { ok: false, error: 'CF block on API' };
    }
    return { ok: false, error: 'Invalid JSON' };
  }
}

/**
 * CMangaX connector service extending HtmlConnectorService.
 * Implements API-based chapter fetching.
 */
class CmangaxService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'cmangax',
      selectors: SELECTORS,
      imageReferer: DOMAIN,
      requiresCookie: true,
    });
  }

  /**
   * Override load() for API-based chapter list fetching.
   */
  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    const origin = getOrigin(trimmed);
    const albumId = extractAlbumId(trimmed);
    if (!albumId) {
      return { ok: false, error: 'Không đọc được album ID từ URL.' };
    }

    // Fetch HTML to get title + cover
    const fetched = await fetchHtml(trimmed, {
      siteId: 'cmangax',
      requiresCookie: true,
      referer: origin,
      ...options,
    });
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };
    }

    const $ = cheerio.load(fetched.html);

    let title =
      $('h1.title-manga, h1.manga-title').first().text().trim() ||
      $('h1').first().text().trim() ||
      ($('meta[property="og:title"]').attr('content') || '').trim();
    title = title.replace(/[-–|].*$/, '').trim();
    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }

    let coverUrl =
      ($('meta[property="og:image"]').attr('content') || '').trim() ||
      resolveUrl(trimmed, getImageSrcFromEl($('img.image-thumb, .book_avatar img, .manga-info img').first()) || '');

    let description = $('#book_detail_text').text().trim() || $('#book_detail').text().trim();
    if (!description) {
      description = ($('meta[property="og:description"]').attr('content') || '').trim();
    }

    // Get chapter list via API
    const chapters = [];
    let page = 1;

    do {
      const r = await fetchJsonAPI(
        `${origin}api/chapter_list?album=${albumId}&page=${page}&limit=50&v=0v13`,
        origin
      );
      if (!r.ok) break;

      const d = r.data;
      // Response: { status, data: [ { id_chapter, info: "{...}" }, ... ] }
      const items = Array.isArray(d?.data) ? d.data : (Array.isArray(d) ? d : []);

      if (!items.length) break; // end of pages

      for (const item of items) {
        if (!item) continue;
        const chapterId = item.id_chapter || item.id || '';
        if (!chapterId) continue;

        // Parse info JSON string
        let info = {};
        if (item.info && typeof item.info === 'string') {
          try { info = JSON.parse(item.info); } catch { /* ignore */ }
        } else if (item.info && typeof item.info === 'object') {
          info = item.info;
        }

        const chUrl = `${origin}chapter/${chapterId}`;
        const num = info.num || info.chapter_num || '';
        const name = info.name || '';
        let chTitle = name
          ? `Chapter ${num}: ${name}`
          : num ? `Chapter ${num}` : `Chapter ${chapterId}`;

        if (info.lock || Number(info.level) > 0) {
          chTitle = `[VIP] ${chTitle}`;
        }

        chapters.push({ url: chUrl, title: formatChapterTitle(chTitle) });
      }

      // Stop if less than limit (last page)
      if (items.length < 50) break;
      page++;
    } while (page <= 200); // safety cap

    // Fallback: parse chapter links from HTML if API returns nothing
    if (!chapters.length) {
      const chapterSels = ['ul.list-chapter li a', '#list-chapter li a', '.list-chapter a', '.chapter-list a'];
      for (const sel of chapterSels) {
        $(sel).each((_, el) => {
          const $a = $(el);
          let href = ($a.attr('href') || '').trim();
          if (!href) return;
          href = resolveUrl(trimmed, href);
          chapters.push({ url: href, title: formatChapterTitle($a.text().trim() || href) });
        });
        if (chapters.length) break;
      }
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: albumId,
        siteId: 'cmangax',
        sourceLabel: LABEL,
        description,
      },
      chapters,
    };
  }

  /**
   * Override fetchChapterImages() for API-based image fetching with HTML fallback.
   */
  async fetchChapterImages(chapterUrl, referer) {
    const origin = getOrigin(chapterUrl);
    const chapterId = extractChapterId(chapterUrl);
    if (!chapterId) {
      throw new Error('Không đọc được chapter ID từ URL.');
    }

    // 1. Try API first
    const time = Math.floor(Date.now() / 1000);
    const apiUrl = `${origin}api/chapter_image?chapter=${chapterId}&v=0&time=${time}&user_id=0&user_token=`;

    const r = await fetchJsonAPI(apiUrl, origin);
    if (r.ok) {
      const rawData = r.data?.data || r.data;

      // Xử lý báo lỗi nếu chương bị khoá (VIP/Thành viên)
      if (rawData?.lock || rawData?.status === 0) {
        throw new Error('Chương VIP/Thành viên, vui lòng đăng nhập hoặc trả phí trên web để xem.');
      }

      // Response: { status, data: { status, image: [ url, ... ] } }
      const imageArr = rawData?.image || rawData;
      if (Array.isArray(imageArr) && imageArr.length > 0) {
        const imageUrls = imageArr
          .map((item) => {
            const url = typeof item === 'string' ? item.trim() : (item?.url || item?.image_url || '').trim();
            if (!url) return null;
            // img.cmangapi.com uses URL format index.php?data=... (no ext) — accept directly
            if (url.includes('cmangapi.com')) return url;
            return isValidImgSrc(url) ? url : null;
          })
          .filter(Boolean);

        if (imageUrls.length > 0) {
          return imageUrls.map((imageUrl) => {
            const ext = getFileExt(imageUrl) || 'jpg';
            return { imageUrl, ext };
          });
        }
      }
    }

    // 2. Fallback: scrape HTML chapter
    const fetched = await fetchHtml(chapterUrl, {
      siteId: 'cmangax',
      requiresCookie: true,
      referer: origin,
    });
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }

    const $ = cheerio.load(fetched.html);
    const imageUrls = [];
    const contentSels = ['#chapter-content img', '.chapter-content img', '.reading-content img', '#content-chapter img'];
    
    for (const sel of contentSels) {
      $(sel).each((_, el) => {
        const $el = $(el);
        let src = getImageSrcFromEl($el) || ($el.attr('data-original') || '').trim();
        if (!src || !isValidImgSrc(src)) return;
        imageUrls.push(resolveUrl(chapterUrl, src));
      });
      if (imageUrls.length) break;
    }

    if (imageUrls.length === 0) {
      throw new Error('Không tìm thấy ảnh trong trang chương.');
    }

    return imageUrls.map((imageUrl) => {
      const ext = getFileExt(imageUrl) || 'jpg';
      return { imageUrl, ext };
    });
  }

  /**
   * Override getReferer() to use origin from chapter URL.
   */
  getReferer(payload) {
    return getOrigin(payload.chapterUrl || payload.mangaUrl) || DOMAIN;
  }
}

// Create singleton instance
const service = new CmangaxService();

function load(url, options) {
  return service.load(url, options);
}

function downloadChapter(payload, connector) {
  return service.downloadChapter(payload, connector || LABEL);
}

module.exports = {
  DOMAIN,
  LABEL,
  load,
  downloadChapter,
  extractAlbumId,
  extractChapterId,
  getOrigin,
};