/**
 * Mangak Service
 * Site: mangak.site
 * 
 * Features:
 * - Session cookie management
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const { USER_AGENT, resolveUrl, fetchHtml } = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://mangak.site/';
const LABEL = 'Mangak';

const SELECTORS = {
  chapterLinks: 'ul.list-chapters li a, div.chapter-list a, .chapter-item a',
  title: 'h1.story-title, h1.manga-title, div.story-info h1, h1',
  cover: 'div.story-cover img, div.manga-cover img, img.cover',
};

/**
 * Mangak connector service extending HtmlConnectorService.
 */
class MangakService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'mangak',
      selectors: SELECTORS,
      requiresCookie: true,
    });
  }

  /**
   * Override load() to parse chapters from Javascript array if HTML fails.
   */
  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    const fetched = await fetchHtml(trimmed, {
      siteId: 'mangak',
      requiresCookie: true,
      ...options,
    });
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };
    }

    const $ = cheerio.load(fetched.html);

    // Parse title
    let title = '';
    const titleSelectors = [
      'h1.story-title',
      'h1.manga-title',
      'div.story-info h1',
      'h1',
      '.story-detail h1',
      '.manga-detail h1',
    ];
    for (const sel of titleSelectors) {
      title = $(sel).first().text().trim();
      if (title) break;
    }

    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }

    // Parse cover
    let coverUrl = '';
    const coverSelectors = [
      'div.story-cover img',
      'div.manga-cover img',
      'img.cover',
      '.story-detail img',
      '.manga-detail img',
    ];
    for (const sel of coverSelectors) {
      const src = $(sel).first().attr('src') || $(sel).first().attr('data-src');
      if (src) {
        coverUrl = /^https?:\/\//i.test(src) ? src : resolveUrl(trimmed, src);
        break;
      }
    }

    // Parse chapters
    const chapters = [];

    const storySlugMatch = /let\s+storySlug\s*=\s*["']([^"']+)["']/.exec(fetched.html);
    const totalChaptersMatch = /let\s+totalChapters\s*=\s*(\d+)/.exec(fetched.html);
    const limitMatch = /let\s+limit\s*=\s*(\d+)/.exec(fetched.html);

    if (storySlugMatch && totalChaptersMatch && limitMatch) {
      try {
        const storySlug = storySlugMatch[1];
        const totalChapters = parseInt(totalChaptersMatch[1], 10);
        const limit = parseInt(limitMatch[1], 10);
        const totalPages = Math.ceil(totalChapters / limit);

        for (let page = 1; page <= totalPages; page++) {
          const apiUrl = `https://mangak.site/ajax/get-chapters?slug=${storySlug}&page=${page}&sort=ASC`;
          const pageRes = await fetchHtml(apiUrl);
          if (pageRes.ok) {
            const json = JSON.parse(pageRes.html);
            if (json.success && Array.isArray(json.chapters)) {
              for (const ch of json.chapters) {
                const chapterNum = ch.chapter_name || ch.name || ch.url;
                const chapterUrl = ch.url;
                if (!chapterNum || !chapterUrl) continue;
                
                const fullUrl = `https://mangak.site/story/${storySlug}/${chapterUrl}`;
                const ctitle = `Chương ${chapterNum}`;
                chapters.push({ url: fullUrl, title: ctitle });
              }
            }
          }
        }
      } catch (e) {
        // Fall back if API fetch fails
      }
    }

    // Fallback: try inline chapters if pagination failed
    if (chapters.length === 0) {
      const inlineChaptersMatch = /let\s+chapters\s*=\s*(\[[\s\S]*?\]);/.exec(fetched.html);
      if (inlineChaptersMatch && storySlugMatch) {
        try {
          const chaptersData = JSON.parse(inlineChaptersMatch[1]);
          const storySlug = storySlugMatch[1];
          if (Array.isArray(chaptersData)) {
            for (const ch of chaptersData) {
              const chapterNum = ch.name || ch.url;
              const chapterUrl = ch.url;
              if (!chapterNum || !chapterUrl) continue;
              const fullUrl = `https://mangak.site/story/${storySlug}/${chapterUrl}`;
              chapters.push({ url: fullUrl, title: `Chương ${chapterNum}` });
            }
          }
        } catch (e) {
          // ignore
        }
      }
    }

    // Fallback: try HTML selectors if no chapters found
    if (chapters.length === 0) {
      const chapterSelectors = [
        'ul.list-chapters li a',
        'div.chapter-list a',
        '.chapter-item a',
        '.list-chapter a',
        'a[href*="chapter"]',
      ];

      for (const sel of chapterSelectors) {
        $(sel).each((_, el) => {
          const $a = $(el);
          let href = ($a.attr('href') || '').trim();
          if (!href) return;
          href = /^https?:\/\//i.test(href) ? href : resolveUrl(trimmed, href);
          const text = $a.text().trim().replace(/\s+/g, ' ');
          chapters.push({ url: href, title: text || href });
        });
        if (chapters.length > 0) break;
      }
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'mangak',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Override fetchChapterImages() to extract images using native requests.
   */
  async fetchChapterImages(chapterUrl, referer) {
    const fetched = await fetchHtml(chapterUrl, {
      siteId: 'mangak',
      requiresCookie: true,
      referer: referer || DOMAIN,
    });

    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }

    const $ = cheerio.load(fetched.html);
    const images = [];
    const seen = new Set();

    // Images are directly in HTML with src attribute
    // Filter by alt text pattern "Trang X - Chương Y" or by CDN domain
    $('img[src]').each((_, el) => {
      const $img = $(el);
      const src = $img.attr('src');
      const alt = $img.attr('alt') || '';

      if (!src) return;

      // Skip logo, icon, favicon, avatar, placeholder
      if (/logo|icon|favicon|avatar|placeholder/i.test(src)) return;
      if (/logo|icon|favicon|avatar|placeholder/i.test(alt)) return;

      // Only accept images from CDN or with chapter page pattern
      const isCdnImage = /otruyencdn\.com|mangak\.site\/uploads/i.test(src);
      const isPageImage = /trang\s+\d+|page[_\s]\d+/i.test(alt);

      if (!isCdnImage && !isPageImage) return;

      const url = /^https?:\/\//i.test(src) ? src : resolveUrl(chapterUrl, src);
      if (seen.has(url)) return;

      seen.add(url);
      const path = require('path');
      const ext = path.extname(url.split('?')[0]).toLowerCase().replace(/^\./, '') || 'jpg';
      images.push({ imageUrl: url, ext });
    });

    if (!images.length) {
      throw new Error('Không tìm thấy ảnh trong trang chương');
    }

    return images;
  }
}

// Create singleton instance
const service = new MangakService();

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
};
