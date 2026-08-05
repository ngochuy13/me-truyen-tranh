/**
 * Baozimh (包子漫畫) — www.baozimh.com, mirror www.twmanga.com
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const {
  fetchHtml,
  USER_AGENT_JSOUP,
  resolveUrl,
  isValidImgSrc,
  getFileExt,
  getImageSrcFromEl,
} = require('../utils/connector/htmlConnectorUtils');

const LABEL = 'Baozimh';
const SITE_ID = 'baozimh';

function isBaozimhComicDetailPath(pathname) {
  const parts = String(pathname || '').split('/').filter(Boolean);
  return parts[0] === 'comic' && parts.length >= 2 && parts[1] !== 'chapter';
}

function pageDirectToChapterUrl(pageOrigin, href) {
  const trimmed = String(href || '').trim();
  if (!trimmed.includes('page_direct')) return '';
  let abs;
  try {
    abs = new URL(trimmed.replace(/&amp;/g, '&'), pageOrigin);
  } catch {
    return '';
  }
  const comicId = abs.searchParams.get('comic_id');
  const section = abs.searchParams.get('section_slot');
  const slot = abs.searchParams.get('chapter_slot');
  if (!comicId || section === null || section === '' || slot === null || slot === '') return '';
  const { origin } = abs;
  return `${origin}/comic/chapter/${comicId}/${section}_${slot}.html`;
}

function parseChapterSlotFromChapterUrl(urlString) {
  try {
    const u = new URL(String(urlString || '').trim());
    const m = /\/comic\/chapter\/[^/]+\/(\d+)_(\d+)\.html$/i.exec(u.pathname);
    if (!m) return Number.NaN;
    return parseInt(m[2], 10);
  } catch {
    return Number.NaN;
  }
}

function isAllowedBaozimhHost(hostname) {
  const h = String(hostname || '').toLowerCase();
  return h.includes('baozimh') || h.includes('twmanga');
}

class BaozimhService extends HtmlConnectorService {
  constructor() {
    super({
      domain: 'https://www.baozimh.com/',
      label: LABEL,
      siteId: SITE_ID,
      selectors: {
        chapterLinks: 'a.comics-chapters__item',
        title: 'h1.comics-detail__title',
        cover: 'meta[property="og:image"]',
      },
    });
  }

  extractCoverUrl($, pageUrl) {
    const og = ($('meta[property="og:image"]').attr('content') || '').trim();
    if (og && isValidImgSrc(og)) return resolveUrl(pageUrl, og);
    const $amp = $('.comics-detail amp-img').first();
    if ($amp.length) {
      const u = getImageSrcFromEl($amp);
      if (u && isValidImgSrc(u)) return resolveUrl(pageUrl, u);
    }
    return '';
  }

  parseChapters($, pageUrl) {
    let pageOrigin;
    try {
      pageOrigin = new URL(pageUrl).origin;
    } catch {
      return [];
    }
    const seen = new Map();
    $('a.comics-chapters__item[href*="page_direct"]').each((_, el) => {
      const $a = $(el);
      const href = ($a.attr('href') || '').trim().replace(/&amp;/g, '&');
      const title = $a.text().replace(/\s+/g, ' ').trim();
      const chapterUrl = pageDirectToChapterUrl(pageOrigin, href);
      if (!chapterUrl || seen.has(chapterUrl)) return;
      seen.set(chapterUrl, { url: chapterUrl, title: title || chapterUrl });
    });
    const arr = [...seen.values()];
    arr.sort((a, b) => {
      const sa = parseChapterSlotFromChapterUrl(a.url);
      const sb = parseChapterSlotFromChapterUrl(b.url);
      if (!Number.isNaN(sa) && !Number.isNaN(sb) && sa !== sb) return sa - sb;
      return 0;
    });
    return arr;
  }

  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };
    let pageUrl;
    try {
      pageUrl = new URL(trimmed);
    } catch {
      return { ok: false, error: 'URL không hợp lệ.' };
    }
    if (!isAllowedBaozimhHost(pageUrl.hostname)) {
      return { ok: false, error: 'Chỉ hỗ trợ baozimh.com / twmanga.com.' };
    }
    if (!isBaozimhComicDetailPath(pageUrl.pathname)) {
      return {
        ok: false,
        error: 'Dán URL trang truyện (vd. …/comic/slug), không phải URL đọc chương.',
      };
    }

    const fetched = await fetchHtml(trimmed, {
      userAgent: options.userAgent || USER_AGENT_JSOUP,
    });
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };
    }

    const $ = cheerio.load(fetched.html);
    const title =
      $('h1.comics-detail__title').first().text().trim() ||
      ($('meta[property="og:novel:book_name"]').attr('content') || '').trim() ||
      '';

    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }

    const coverUrl = this.extractCoverUrl($, trimmed);
    const chapters = this.parseChapters($, trimmed);

    if (!chapters.length) {
      return { ok: false, error: 'Không tìm thấy danh sách chương.' };
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        mangaUrl: trimmed,
        mangaId: '',
        siteId: SITE_ID,
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  async fetchChapterImages(chapterUrl, referer) {
    const fetched = await fetchHtml(chapterUrl, { referer });
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }
    const $ = cheerio.load(fetched.html);
    const rows = [];
    $('amp-img.comic-contain__item').each((i, el) => {
      const $el = $(el);
      let src = getImageSrcFromEl($el);
      if (!src || !isValidImgSrc(src)) return;
      src = resolveUrl(chapterUrl, src);
      const ext = getFileExt(src) || 'jpg';
      const lower = src.toLowerCase();
      if (!lower.includes('bzcdn.net') && !lower.includes('/scomic/')) return;

      let sort = i;
      const fnMatch = /\/(\d+)\.(jpg|jpeg|png|webp)(\?|$)/i.exec(src);
      if (fnMatch) {
        sort = parseInt(fnMatch[1], 10);
      } else {
        const idAttr = ($el.attr('id') || '').trim();
        const idMatch = /^chapter-img-(\d+)-(\d+)$/i.exec(idAttr);
        if (idMatch) {
          sort = parseInt(idMatch[1], 10) * 1000 + parseInt(idMatch[2], 10);
        }
      }
      rows.push({ sort, imageUrl: src, ext });
    });
    rows.sort((a, b) => a.sort - b.sort);
    const deduped = [];
    const seenUrl = new Set();
    for (const row of rows) {
      if (seenUrl.has(row.imageUrl)) continue;
      seenUrl.add(row.imageUrl);
      deduped.push({ imageUrl: row.imageUrl, ext: row.ext });
    }
    if (!deduped.length) {
      throw new Error('Không tìm thấy ảnh trong chương.');
    }
    return deduped;
  }
}

const service = new BaozimhService();

function load(url, options) {
  return service.load(url, options);
}

function downloadChapter(payload, connectorLabel) {
  return service.downloadChapter(payload, connectorLabel || LABEL);
}

module.exports = {
  LABEL,
  load,
  downloadChapter,
};
