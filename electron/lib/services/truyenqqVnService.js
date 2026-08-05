/**
 * TruyenQQ.com.vn service — site có Cloudflare protection, ảnh lazy-load từ cdn3t.com
 *
 * Yêu cầu FlareSolverr để:
 * - Bypass Cloudflare
 * - Render JavaScript (lazy-load images)
 *
 * CDN ảnh: s*.cdn3t.com (ví dụ: s11.cdn3t.com)
 * Referer khi tải ảnh: https://truyenqq.com.vn/
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const {
  resolveUrl,
  getImageSrcFromEl,
  isValidImgSrc,
  getFileExt,
  fetchHtml,
} = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://truyenqq.com.vn/';
const LABEL = 'TruyenQQ.vn';

const SELECTORS = {
  chapterLinks: 'a[href*="/chapter-"]',
  title: 'h1',
  cover: 'img[src*="/media/book/"]',
};

function isTruyenqqVnAdImageUrl(urlString) {
  if (!urlString) return false;
  try {
    const parsed_url = new URL(String(urlString).trim());
    const host_name = parsed_url.hostname.toLowerCase();
    const path_name = parsed_url.pathname.toLowerCase();
    return host_name.endsWith('truyenqq.com.vn') && path_name.startsWith('/media/images/');
  } catch {
    return false;
  }
}

class TruyenqqVnService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'truyenqqvn',
      selectors: SELECTORS,
      requiresCookie: true,
    });
  }

  /**
   * Override load() — dùng FlareSolverr để bypass Cloudflare và render JS.
   */
  async load(url) {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    const fetched = await fetchHtml(trimmed, {
      siteId: 'truyenqqvn',
      requiresCookie: true
    });

    if (!fetched.ok) {
      return {
        ok: false,
        error: fetched.error || 'Không tải được trang truyện.',
      };
    }

    const html = fetched.html;
    const { title, coverUrl, chapters } = this._parseMangaPage(html, trimmed);

    if (!title) {
      return {
        ok: false,
        error: 'Không đọc được tên truyện. Có thể FlareSolverr chưa render đủ nội dung.',
      };
    }

    if (!chapters || chapters.length === 0) {
      return { ok: false, error: 'Không tìm thấy chương nào. Có thể selector đã thay đổi.' };
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'truyenqqvn',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Parse trang truyện: title, cover, danh sách chương.
   */
  _parseMangaPage(html, pageUrl) {
    const $ = cheerio.load(html);

    // Title
    let title = $('h1').first().text().trim();
    if (!title) {
      const fullTitle = $('title').first().text().trim();
      title = fullTitle.replace(/\s*\[.*?\]\s*$/, '').trim();
    }

    // Cover
    let coverUrl = '';
    const $coverImg = $('img[src*="/media/book/"]').first();
    if ($coverImg.length) {
      coverUrl = resolveUrl(pageUrl, getImageSrcFromEl($coverImg));
    }
    if (!coverUrl) {
      for (const sel of ['meta[property="og:image"]', 'meta[name="twitter:image"]']) {
        const content = $(sel).attr('content') || '';
        if (content.includes('/media/book/')) {
          coverUrl = resolveUrl(pageUrl, content);
          break;
        }
      }
    }

    // Chapters
    const chapters = [];
    const seen = new Set();
    $('a[href*="/chapter-"]').each((_, el) => {
      const $a = $(el);
      let href = ($a.attr('href') || '').trim();
      if (!href || seen.has(href)) return;
      seen.add(href);
      href = resolveUrl(pageUrl, href);
      const text = $a.text().trim();
      chapters.push({ url: href, title: text || href });
    });

    return { title, coverUrl, chapters };
  }

  /**
   * Override fetchChapterImages() — dùng FlareSolverr, parse data-src và script tags.
   */
  async fetchChapterImages(chapterUrl, referer) {
    const fetched = await fetchHtml(chapterUrl, {
      siteId: 'truyenqqvn',
      requiresCookie: true
    });

    if (!fetched.ok) {
      throw new Error(fetched.error || 'Không tải được trang chương.');
    }

    const html = fetched.html;

    const images = this._collectImages(html, referer);

    if (!images.length) {
      throw new Error(
        'Không tìm thấy ảnh nào. FlareSolverr có thể chưa render đủ nội dung trang.'
      );
    }

    return images;
  }

  /**
   * Thu thập URL ảnh từ HTML đã render.
   *
   * Chiến lược (theo thứ tự ưu tiên):
   * 1. Script tags — chứa toàn bộ danh sách ảnh dạng array hoặc URL trực tiếp
   * 2. img[data-src] / img[data-original] — lazy load chưa trigger
   * 3. img[src] — ảnh đã được render (thường chỉ ảnh đầu tiên)
   */
  _collectImages(html, refererBase) {
    const $ = cheerio.load(html);
    const out = [];
    const seen = new Set();

    const addUrl = (url) => {
      if (!url || seen.has(url)) return;
      if (!isValidImgSrc(url)) return;
      if (url.includes('/icon') || url.includes('/logo') || url.includes('loading.')) return;
      // TruyenQQ.vn injects ad banners from /media/images/ into chapter HTML.
      if (isTruyenqqVnAdImageUrl(url)) return;
      const ext = getFileExt(url);
      if (!ext) return;
      seen.add(url);
      out.push({ imageUrl: url, ext });
    };

    // 1. Script tags
    $('script').each((_, el) => {
      const script = $(el).html() || '';

      // Array variables: var images = [...], var chapter_path = [...], etc.
      const arrayPatterns = [
        /(?:var|let|const)\s+(?:images|chapter_images|pages|listImage|chapter_path|imgList)\s*=\s*(\[[\s\S]*?\]);/,
        /window\.(?:images|chapter_images|pages|listImage|chapter_path|imgList)\s*=\s*(\[[\s\S]*?\]);/,
      ];
      for (const pattern of arrayPatterns) {
        const m = script.match(pattern);
        if (!m) continue;
        try {
          const arr = JSON.parse(m[1]);
          if (Array.isArray(arr)) {
            arr.forEach((item) => {
              const raw = typeof item === 'string' ? item : (item.url || item.src || item.path || '');
              if (raw) addUrl(resolveUrl(refererBase, raw));
            });
          }
        } catch {
          // ignore
        }
      }

      // URL ảnh trực tiếp trong script (cdn3t.com, v.v.)
      const urlRe = /"(https?:\/\/[^"]*\.(?:jpg|jpeg|png|webp|gif)(?:\?[^"]*)?)"/g;
      let m;
      while ((m = urlRe.exec(script)) !== null) {
        addUrl(m[1]);
      }
    });

    // 2. img tags — ưu tiên data-src / data-original (lazy load)
    $('img').each((_, el) => {
      const $el = $(el);

      // Lấy URL thật từ data attributes (lazy load chưa trigger)
      let src =
        ($el.attr('data-src') || '').trim() ||
        ($el.attr('data-original') || '').trim() ||
        ($el.attr('data-lazy-src') || '').trim() ||
        ($el.attr('data-cdn') || '').trim();

      // Fallback: src thông thường (ảnh đã render)
      if (!src) src = ($el.attr('src') || '').trim();

      // Bỏ qua data URI và loading placeholder
      if (!src || /^data:/i.test(src) || src.includes('loading.svg')) return;

      addUrl(resolveUrl(refererBase, src));
    });

    return out;
  }
}

const service = new TruyenqqVnService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};
