/**
 * Idotoshi Service — idotoshi.net
 *
 * Vietnamese manga aggregator (TruyenQQ clone). Chapter images use data-src
 * (src is a base64 SVG lazy placeholder).
 *
 * Two CDN variants exist depending on the manga:
 *   - Direct:  https://*.tintruyen.net/...  → requires Referer: truyenqqko.com
 *   - Proxy:   https://www.idotoshi.net/storage/?url=...  → tolerates any Referer
 * Using TRUYENQQNO_IMAGE_REFERER for all cases (proxy accepts it; CDN requires it).
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const { fetchHtml, getFileExt, resolveUrl, isValidImgSrc } = require('../utils/connector/htmlConnectorUtils');
const { TRUYENQQNO_IMAGE_REFERER } = require('../utils/connector/connectorReferer');
const logger = require('../utils/core/logger').createLogger('IdotoshiService');

const DOMAIN = 'https://www.idotoshi.net/';
const LABEL = 'Idotoshi';

class IdotoshiService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'idotoshi',
      imageReferer: TRUYENQQNO_IMAGE_REFERER,
      selectors: {
        title: 'h1.tieu-de-truyen',
        cover: 'div.thumb-main img',
        chapterLinks: '.chapter-list .cl-row .ten-chapter a',
      },
    });
  }

  async fetchChapterImages(chapterUrl) {
    const fetched = await fetchHtml(chapterUrl, { referer: DOMAIN });
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }

    const $ = cheerio.load(fetched.html);
    const images = [];
    const seen = new Set();

    $('div.chapter-images img').each((_, el) => {
      const $el = $(el);
      // data-src holds the real URL; src is a base64 SVG placeholder
      let src = ($el.attr('data-src') || '').trim();
      if (!src || /^data:/i.test(src)) src = ($el.attr('src') || '').trim();
      if (!src || /^data:/i.test(src) || !isValidImgSrc(src)) return;
      const resolved = resolveUrl(chapterUrl, src);
      if (seen.has(resolved)) return;
      seen.add(resolved);
      const ext = getFileExt(resolved) || 'jpg';
      images.push({ imageUrl: resolved, ext });
    });

    if (!images.length) {
      throw new Error('Không tìm thấy ảnh trong chương.');
    }

    logger.debug(`Found ${images.length} images in chapter`);
    return images;
  }
}

const service = new IdotoshiService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};
