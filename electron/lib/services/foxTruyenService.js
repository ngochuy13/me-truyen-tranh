/**
 * FoxTruyen Service - Migrated to HtmlConnectorService
 * Site: foxtruyen2.com
 *
 * Listing: /truyen-moi-cap-nhat  (page n → /truyen-moi-cap-nhat/trang-{n}.html)
 * Search:  POST /frontend/search/search  (body: search, type=0, token=csrf from homepage)
 * Items:   div.item_home  →  a.book_name[title], img[data-src], a.fs14.cl99
 * Pager:   a.page-item[href*="trang-"]
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const {
  USER_AGENT_JSOUP,
  fetchHtml,
  getImageSrcFromEl,
  resolveUrl,
} = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://foxtruyen2.com/';
const ORIGIN_BASE = DOMAIN.replace(/\/$/, '');
const LABEL = 'FoxTruyen';
const LATEST_UPDATES_PATH = '/truyen-moi-cap-nhat';

const SELECTORS = {
  chapterLinks: 'ul.fx-chap-list li a.fx-chap-item__name, ul.fx-chap-list li a',
  title: 'h1[itemprop="name"], .fx-info__title',
  cover: 'div.fx-cover img.fx-cover__img, div.fx-cover img',
};

/**
 * Synopsis on manga detail: `#fx-syn-text` contains title link + `<p>` body.
 * Prefer paragraph text; fall back to full block (strip redundant "Title:" prefix).
 */
function extractFoxTruyenSynopsis(html) {
  const $ = cheerio.load(html);
  const $paragraph = $('#fx-syn-text p, .fx-synopsis__text p').first();
  if ($paragraph.length) {
    return $paragraph.text().trim().replace(/\s+/g, ' ').slice(0, 1000);
  }
  const $block = $('#fx-syn-text, .fx-synopsis__text').first();
  if (!$block.length) return '';
  let text = $block.text().trim().replace(/\s+/g, ' ');
  const titleLink = String($block.find('a').first().text() || '').trim();
  if (titleLink && text.startsWith(`${titleLink}:`)) {
    text = text.slice(titleLink.length + 1).trim();
  } else if (titleLink && text.startsWith(titleLink)) {
    text = text.slice(titleLink.length).replace(/^[\s:]+/, '').trim();
  }
  return text.slice(0, 1000);
}

function parseFoxTruyenMangaPage(html, pageUrl) {
  const $ = cheerio.load(html);
  const title =
    $(SELECTORS.title).first().text().trim() || $('title').first().text().trim() || '';
  let coverUrl = '';
  const $img = $(SELECTORS.cover).first();
  if ($img.length) {
    const raw =
      String($img.attr('src') || '').trim() ||
      String($img.attr('data-src') || '').trim();
    if (raw) coverUrl = resolveUrl(pageUrl, raw);
  }
  const chapters = [];
  $(SELECTORS.chapterLinks).each((_, el) => {
    const $a = $(el);
    let href = String($a.attr('href') || '').trim();
    const text = $a.text().trim().replace(/\s+/g, ' ');
    if (!href) return;
    href = resolveUrl(pageUrl, href);
    chapters.push({ url: href, title: text || href });
  });
  const description = extractFoxTruyenSynopsis(html);
  return { title, coverUrl, chapters, description };
}

function buildFoxTruyenListingUrl(page) {
  const p = Math.max(1, Math.floor(Number(page) || 1));
  if (p <= 1) return `${ORIGIN_BASE}${LATEST_UPDATES_PATH}`;
  return `${ORIGIN_BASE}${LATEST_UPDATES_PATH}/trang-${p}.html`;
}

const FOXTRUYEN_SEARCH_URL = `${ORIGIN_BASE}/frontend/search/search`;

function extractFoxTruyenCsrfToken(html) {
  const $ = cheerio.load(String(html || ''));
  const fromInput = String($('#csrf-token').attr('value') || '').trim();
  if (fromInput) return fromInput;
  const m = /id="csrf-token"\s+value="([^"]+)"/i.exec(String(html || ''));
  return m ? String(m[1] || '').trim() : '';
}

async function fetchFoxTruyenCsrfToken(options = {}) {
  const ua = options.userAgent || USER_AGENT_JSOUP;
  const fetched = await fetchHtml(`${ORIGIN_BASE}/`, {
    userAgent: ua,
    referer: `${ORIGIN_BASE}/`,
  });
  if (!fetched.ok) {
    return { ok: false, error: fetched.error || 'Không tải được trang FoxTruyen.' };
  }
  const token = extractFoxTruyenCsrfToken(fetched.html);
  if (!token) {
    return { ok: false, error: 'Không đọc được token tìm kiếm FoxTruyen.' };
  }
  return { ok: true, token };
}

function buildFoxTruyenSearchPostBody(query, token) {
  const q = encodeURIComponent(String(query || '').trim());
  const t = encodeURIComponent(String(token || '').trim());
  return `search=${q}&type=0&token=${t}`;
}

/**
 * Parse HTML fragment from `POST /frontend/search/search` (dropdown / quick search).
 * @param {string} html
 * @param {string} [originForRelative]
 */
function parseFoxTruyenPostSearchListingHtml(html, originForRelative = DOMAIN) {
  const base_for_resolve = String(originForRelative || DOMAIN).trim() || DOMAIN;
  const wrapped = `<ul id="foxtruyen-search-root">${String(html || '').trim()}</ul>`;
  const $ = cheerio.load(wrapped);
  const items = [];
  $('#foxtruyen-search-root > li').each((_, li) => {
    const $li = $(li);
    if ($li.find('.no_result').length) return;
    const $a = $li.find('a[href*="truyen-tranh"]').first();
    const href = String($a.attr('href') || '').trim();
    if (!href) return;
    const mangaUrl = /^https?:\/\//i.test(href) ? href : resolveUrl(base_for_resolve, href);
    const title =
      $li.find('p.name').first().text().trim().replace(/\s+/g, ' ') || mangaUrl;
    let coverUrl = '';
    const $img = $li.find('div.search_avatar img').first();
    if ($img.length) {
      const raw = getImageSrcFromEl($img);
      coverUrl = raw ? resolveUrl(mangaUrl, raw) : '';
    }
    const latestChapterLabel = $li
      .find('div.search_info p')
      .filter((__, p) => !$(p).hasClass('name') && !$(p).hasClass('name_other'))
      .first()
      .text()
      .trim()
      .replace(/\s+/g, ' ');
    items.push({
      title: title || mangaUrl,
      mangaUrl,
      coverUrl,
      latestChapterLabel,
    });
  });
  return items;
}

function parseFoxTruyenListingMaxPage(html) {
  const $ = cheerio.load(html);
  let maxPage = 1;
  $('a.page-item[href*="trang-"]').each((_, el) => {
    const href = String($(el).attr('href') || '');
    const m = /\/trang-(\d+)/i.exec(href);
    if (m) {
      const n = parseInt(m[1], 10);
      if (Number.isFinite(n) && n > maxPage) maxPage = n;
    }
  });
  return maxPage;
}

function parseFoxTruyenListingHtml(html, pageUrl) {
  const $ = cheerio.load(html);
  const items = [];
  $('div.item_home').each((_, el) => {
    const $el = $(el);
    const $titleLink = $el.find('a.book_name').first();
    const href = String($titleLink.attr('href') || '').trim();
    if (!href) return;
    const mangaUrl = resolveUrl(pageUrl, href);
    const title =
      String($titleLink.attr('title') || '').trim() ||
      $titleLink.text().trim().replace(/\s+/g, ' ') ||
      mangaUrl;
    let coverUrl = '';
    const $img = $el.find('img[data-src]').first();
    if ($img.length) {
      const raw = String($img.attr('data-src') || '').trim();
      if (raw) coverUrl = resolveUrl(pageUrl, raw);
    }
    const $chLink = $el.find('a.fs14.cl99').first();
    const latestChapterLabel =
      $chLink.text().trim().replace(/\s+/g, ' ') ||
      String($chLink.attr('title') || '').trim() ||
      '';
    items.push({ title: title || mangaUrl, mangaUrl, coverUrl, latestChapterLabel });
  });
  return items;
}

/**
 * Tab Mới cập nhật — HTML `/truyen-moi-cap-nhat` hoặc tìm `POST /frontend/search/search`.
 */
async function fetchLatestUpdates(options = {}) {
  const rawSearch = options.latestUpdatesSearch ?? options.searchQuery;
  const search_query = String(rawSearch || '').trim();
  const page = Math.max(1, Math.floor(Number(options.page) || 1));
  const ua = options.userAgent || USER_AGENT_JSOUP;

  if (search_query) {
    const tokenResult = await fetchFoxTruyenCsrfToken({ userAgent: ua });
    if (!tokenResult.ok) {
      return { ok: false, error: tokenResult.error || 'Không lấy được token tìm FoxTruyen.' };
    }

    let fetched;
    try {
      fetched = await fetchHtml(FOXTRUYEN_SEARCH_URL, {
        method: 'POST',
        body: buildFoxTruyenSearchPostBody(search_query, tokenResult.token),
        contentType: 'application/x-www-form-urlencoded',
        accept: 'text/html,*/*',
        userAgent: ua,
        referer: `${ORIGIN_BASE}/`,
        headers: {
          'X-Requested-With': 'XMLHttpRequest',
          Origin: ORIGIN_BASE,
        },
      });
    } catch (err) {
      return { ok: false, error: String(err?.message || err) };
    }
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được kết quả tìm FoxTruyen.' };
    }

    const items = parseFoxTruyenPostSearchListingHtml(fetched.html, `${ORIGIN_BASE}/`);
    return {
      ok: true,
      siteId: 'foxtruyen',
      page: 1,
      totalPages: 1,
      items,
    };
  }

  const listingUrl = buildFoxTruyenListingUrl(page);

  let fetched;
  try {
    fetched = await fetchHtml(listingUrl, {
      userAgent: ua,
      referer: `${ORIGIN_BASE}/`,
      accept: 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    });
  } catch (err) {
    return { ok: false, error: String(err?.message || err) };
  }
  if (!fetched.ok) {
    return { ok: false, error: fetched.error || 'Không tải được danh sách FoxTruyen.' };
  }

  const items = parseFoxTruyenListingHtml(fetched.html, listingUrl);
  const totalPages = Math.max(1, parseFoxTruyenListingMaxPage(fetched.html));

  return {
    ok: true,
    siteId: 'foxtruyen',
    page,
    totalPages,
    items,
  };
}

/**
 * FoxTruyen connector service extending HtmlConnectorService.
 * Uses default HTML parsing and image collection strategies.
 */
class FoxTruyenService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'foxtruyen',
      selectors: SELECTORS,
    });
  }

  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    let fetched;
    try {
      fetched = await fetchHtml(trimmed, {
        userAgent: options.userAgent || USER_AGENT_JSOUP,
      });
    } catch (err) {
      return { ok: false, error: String(err?.message || err) };
    }
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };
    }

    const { title, coverUrl, chapters, description } = parseFoxTruyenMangaPage(
      fetched.html,
      trimmed,
    );
    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        description: description || '',
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'foxtruyen',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }
}

const service = new FoxTruyenService();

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
  fetchLatestUpdates,
  parseFoxTruyenListingHtml,
  parseFoxTruyenListingMaxPage,
  parseFoxTruyenPostSearchListingHtml,
  buildFoxTruyenListingUrl,
  buildFoxTruyenSearchPostBody,
  extractFoxTruyenCsrfToken,
  extractFoxTruyenSynopsis,
  parseFoxTruyenMangaPage,
};
