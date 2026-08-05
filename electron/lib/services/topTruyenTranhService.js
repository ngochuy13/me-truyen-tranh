/**
 * TopTruyenTranh — toptruyentranh.org (WordPress + otruyencdn.com).
 *
 * Manga page:
 *   - Title:    h1
 *   - Cover:    img đầu tiên trong .entry-content (hoặc og:image)
 *   - Chapters: ul#chapter-list li.list-chapter a  (href = {manga}/?tap={n})
 *
 * Chapter page (URL: {manga}/?tap={n}):
 *   - Images:   img.lozad[data-src] từ CDN sv*.otruyencdn.com
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const {
  USER_AGENT_JSOUP,
  fetchHtml,
  resolveUrl,
  getFileExt,
  isValidImgSrc,
} = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://toptruyentranh.org/';
const LABEL = 'TopTruyenTranh';

const SELECTORS = {
  chapterLinks: '#chapter-list li.list-chapter a',
  title: 'h1',
  cover: '.entry-content img',
};

/**
 * TopTruyenTranh service implementation.
 * Extends HtmlConnectorService with custom image parsing for otruyencdn.com.
 */
class TopTruyenTranhService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'toptruyentranh',
      selectors: SELECTORS,
    });
  }

  /**
   * Override load() to handle custom cover extraction and chapter title parsing.
   */
  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };

    const fetched = await fetchHtml(trimmed, {
      userAgent: options.userAgent || USER_AGENT_JSOUP,
    });
    if (!fetched.ok) return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };

    const $ = cheerio.load(fetched.html);

    // Title
    let title = $('h1').first().text().trim();
    if (!title) title = $('title').first().text().replace(/[-–|].*$/, '').trim();
    if (!title) return { ok: false, error: 'Không đọc được tên truyện.' };

    // Cover — ưu tiên og:image (thumbnail WordPress), fallback img đầu trong content
    let coverUrl = '';
    const ogImg = $('meta[property="og:image"]').attr('content') || '';
    if (ogImg) coverUrl = ogImg.trim();
    if (!coverUrl) {
      const $img = $('.entry-content img, .manga-info img, .book_avatar img').first();
      if ($img.length) {
        coverUrl = resolveUrl(trimmed, $img.attr('src') || $img.attr('data-src') || '');
      }
    }

    // Chapters: ul#chapter-list li.list-chapter a
    const chapters = [];
    $('#chapter-list li.list-chapter a').each((_, el) => {
      const $a = $(el);
      let href = ($a.attr('href') || '').trim();
      if (!href) return;
      href = resolveUrl(trimmed, href);
      // Chapter title: lấy text của <p> đầu tiên bên trong <a>
      const chapterText = $a.find('p').first().text().trim() || $a.text().trim();
      chapters.push({ url: href, title: chapterText || href });
    });

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'toptruyentranh',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Override fetchChapterImages() for custom otruyencdn.com image parsing.
   * Uses img.lozad[data-src] from otruyencdn, with fallback to all img[data-src].
   */
  async fetchChapterImages(chapterUrl, referer) {
    const fetched = await fetchHtml(chapterUrl, { referer });
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }

    const $ = cheerio.load(fetched.html);
    const rawList = [];

    // Primary: img.lozad[data-src] từ otruyencdn
    $('img.lozad[data-src]').each((_, el) => {
      const src = ($(el).attr('data-src') || '').trim();
      if (!src || !isValidImgSrc(src)) return;
      const resolved = resolveUrl(chapterUrl, src);
      const ext = getFileExt(resolved) || 'jpg';
      rawList.push({ imageUrl: resolved, ext });
    });

    // Fallback: tất cả img[data-src] từ otruyencdn nếu không có class lozad
    if (!rawList.length) {
      $('img[data-src]').each((_, el) => {
        const src = ($(el).attr('data-src') || '').trim();
        if (!src || !src.includes('otruyencdn')) return;
        const resolved = resolveUrl(chapterUrl, src);
        const ext = getFileExt(resolved) || 'jpg';
        rawList.push({ imageUrl: resolved, ext });
      });
    }

    return rawList;
  }
}

const service = new TopTruyenTranhService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url) => service.load(url),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};
