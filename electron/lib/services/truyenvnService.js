/**
 * TruyenVN Service — truyenvn.sbs
 *
 * WordPress Madara theme. Chapter images are in `img.wp-manga-chapter-img`
 * with `src` attributes that contain leading whitespace (tabs/newlines) before
 * the actual URL — getImageSrcFromEl trims this automatically.
 * CDN img.pixelimg.net does not require a specific Referer.
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const { fetchHtml, resolveUrl, getImageSrcFromEl, getFileExt } = require('../utils/connector/htmlConnectorUtils');
const logger = require('../utils/core/logger').createLogger('TruyenVnService');

const DOMAIN = 'https://truyenvn.sbs/';
const LABEL = 'TruyenVN';

class TruyenVnService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'truyenvn',
      imageReferer: DOMAIN,
      selectors: {
        title: 'h1',
        cover: '.summary_image img',
        chapterLinks: 'ul.main.version-chap li.wp-manga-chapter a',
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

    // src contains leading whitespace — getImageSrcFromEl trims it
    $('.reading-content img.wp-manga-chapter-img').each((_, el) => {
      const src = getImageSrcFromEl($(el));
      if (!src || /^data:/i.test(src)) return;
      const url = resolveUrl(chapterUrl, src);
      if (!url || seen.has(url)) return;
      seen.add(url);
      images.push({ imageUrl: url, ext: getFileExt(url) || 'jpg' });
    });

    if (!images.length) {
      throw new Error('Không tìm thấy ảnh trong chương.');
    }

    logger.debug(`Found ${images.length} images in chapter`);
    return images;
  }
}

const service = new TruyenVnService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url, options) => service.load(url, options),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};
