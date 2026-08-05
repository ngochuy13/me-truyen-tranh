/**
 * LatebookerZA Service — latebooker.co.za
 *
 * WordPress-based Vietnamese manga site.
 * Chapter images are served via an iframe from abc.newfeedcdn.site,
 * which requires Referer: https://latebooker.co.za/ to return HTML.
 * Images themselves are proxied through showimage.php and also need that Referer.
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const { fetchHtml, getFileExt, resolveUrl } = require('../utils/connector/htmlConnectorUtils');
const logger = require('../utils/core/logger').createLogger('LatebookerService');

const DOMAIN = 'https://latebooker.co.za/';
const LABEL = 'LatebookerZA';

class LatebookerService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'latebooker',
      selectors: {
        title: 'h1.title-detail',
        cover: 'img.image-thumb',
        chapterLinks: '#chapter_list .chapter a',
      },
    });
  }

  async fetchChapterImages(chapterUrl) {
    // Step 1: fetch chapter page to find the iframe URL
    const chapterPage = await fetchHtml(chapterUrl, { referer: DOMAIN });
    if (!chapterPage.ok) {
      throw new Error(`Không tải được trang chương: ${chapterPage.error}`);
    }

    const $page = cheerio.load(chapterPage.html);
    const iframeSrc = (
      $page('.reading-detail iframe[src], .box_doc iframe[src]').first().attr('src') || ''
    ).trim();

    if (!iframeSrc) {
      throw new Error('Không tìm thấy iframe trong trang chương.');
    }

    logger.debug(`Chapter iframe: ${iframeSrc}`);

    // Step 2: fetch iframe content — must send Referer: latebooker.co.za or it returns 28 bytes
    const iframePage = await fetchHtml(iframeSrc, { referer: DOMAIN });
    if (!iframePage.ok) {
      throw new Error(`Không tải được nội dung iframe: ${iframePage.error}`);
    }

    // Step 3: parse .page-chapter img[data-src] — images are lazy-loaded via lozad
    const $iframe = cheerio.load(iframePage.html);
    const images = [];

    $iframe('.page-chapter img').each((_, el) => {
      const src = (
        $iframe(el).attr('data-src') ||
        $iframe(el).attr('src') ||
        ''
      ).trim();
      if (!src || !/^https?:\/\//i.test(src)) return;

      // Extension: try to extract from linkimage query param (proxy URL)
      let ext = 'jpg';
      try {
        const linkimage = new URL(src).searchParams.get('linkimage');
        if (linkimage) ext = getFileExt(linkimage) || 'jpg';
      } catch {
        ext = getFileExt(src) || 'jpg';
      }

      images.push({ imageUrl: src, ext });
    });

    if (!images.length) {
      throw new Error('Không tìm thấy ảnh trong chương.');
    }

    logger.debug(`Found ${images.length} images in chapter`);
    return images;
  }
}

const service = new LatebookerService();

module.exports = {
  DOMAIN,
  LABEL,
  load: (url) => service.load(url),
  downloadChapter: (payload, connector) => service.downloadChapter(payload, connector || LABEL),
};
