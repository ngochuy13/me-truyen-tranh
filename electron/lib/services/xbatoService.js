/**
 * xBato Service - HTML connector
 * Site: xbato.co.uk (Batoto)
 * 
 * Manga: /manga/{slug}
 * Chapter: /read/{manga-slug}/{chapter-slug}
 * Images: Lazy-loaded via data-src attributes from CDN (cdn2.merrypsycho.xyz)
 */
const cheerio = require('cheerio');
const { HtmlConnectorService } = require('../base/HtmlConnectorService');
const {
  USER_AGENT_JSOUP,
  fetchHtml,
  getImageSrcFromEl,
  resolveUrl,
} = require('../utils/connector/htmlConnectorUtils');

const DOMAIN = 'https://xbato.co.uk/';
const ORIGIN_BASE = DOMAIN.replace(/\/$/, '');
const LABEL = 'xBato';

const SELECTORS = {
  // Chapter links trong manga page
  chapterLinks: 'a[href*="/read/"]',
  // Title trong manga page
  title: 'h1',
  // Cover trong manga page - xBato uses div.poster img.image-thumb
  cover: 'div.poster img.image-thumb, img[src*="thumb/"], img[data-src*="thumb/"]',
};

function parseXbatoMangaPage(html, pageUrl) {
  const $ = cheerio.load(html);
  
  // Title
  const title = $('h1').first().text().trim() || $('title').first().text().trim() || '';
  
  // Cover - xBato uses lazy loading, so data-src has the real URL, src has placeholder
  let coverUrl = '';
  
  // Priority: data-src (real URL) over src (placeholder)
  const selectors = [
    'div.poster img.image-thumb',
    'div.poster img',
    'img.image-thumb',
  ];
  
  for (const sel of selectors) {
    const $img = $(sel).first();
    if ($img.length) {
      // Try data-src first (lazy-loaded images)
      const dataSrc = String($img.attr('data-src') || '').trim();
      const src = String($img.attr('src') || '').trim();
      
      // Prefer data-src if it's a CDN URL
      let raw = '';
      if (dataSrc && dataSrc.includes('cdn2.merrypsycho.xyz')) {
        raw = dataSrc;
      } else if (src && !src.startsWith('data:image/svg') && !src.includes('image-default')) {
        raw = src;
      } else if (dataSrc && !dataSrc.startsWith('data:image/svg')) {
        raw = dataSrc;
      }
      
      if (raw) {
        coverUrl = resolveUrl(pageUrl, raw);
        if (coverUrl && !coverUrl.includes('image-default')) {
          break; // Found a valid cover
        }
      }
    }
  }
  
  // Chapters - xBato có link format: /read/{manga-slug}/{chapter-slug}
  const chapters = [];
  
  // First, try to parse from JavaScript variable (if site embeds data)
  const scriptText = $('script').map((_, el) => $(el).html()).get().join('\n');
  
  // Look for chapter data in JavaScript
  // Common patterns: var chapters = [...], window.chapters = [...], etc.
  const chapterDataMatch = scriptText.match(/(?:var|let|const|window\.)\s*chapters\s*=\s*(\[[\s\S]*?\]);/);
  if (chapterDataMatch) {
    try {
      const chapterData = JSON.parse(chapterDataMatch[1]);
      if (Array.isArray(chapterData)) {
        chapterData.forEach(ch => {
          if (ch.url && ch.title) {
            const href = resolveUrl(pageUrl, ch.url);
            if (!chapters.find(existing => existing.url === href)) {
              chapters.push({ url: href, title: ch.title });
            }
          }
        });
      }
    } catch (e) {
      // Failed to parse, fall through to HTML parsing
    }
  }
  
  // If no chapters from JavaScript, parse from HTML
  if (chapters.length === 0) {
    $('a[href*="/read/"]').each((_, el) => {
      const $a = $(el);
      let href = String($a.attr('href') || '').trim();
      if (!href) return;
      
      // Skip duplicate links (READ FIRST, READ LAST buttons)
      if (href.includes('#') || href === 'javascript:void(0)') return;
      
      // Parse chapter title
      let text = $a.text().trim().replace(/\s+/g, ' ');
      
      // If no text, try to extract from href
      if (!text) {
        const parts = href.split('/').filter(Boolean);
        if (parts.length >= 3) {
          text = parts[2].replace(/-/g, ' ');
        }
      }
      
      href = resolveUrl(pageUrl, href);
      
      // Avoid duplicates
      if (!chapters.find(ch => ch.url === href)) {
        chapters.push({ url: href, title: text || href });
      }
    });
  }
  
  // Description
  const description = $('div.description, div[class*="summary"], p[class*="description"]')
    .first()
    .text()
    .trim()
    .replace(/\s+/g, ' ')
    .slice(0, 1000);
  
  return { title, coverUrl, chapters, description };
}

/**
 * xBato connector service extending HtmlConnectorService.
 * Images are lazy-loaded with data-src attributes.
 */
class XbatoService extends HtmlConnectorService {
  constructor() {
    super({
      domain: DOMAIN,
      label: LABEL,
      siteId: 'xbato',
      selectors: SELECTORS,
      imageReferer: DOMAIN, // Add explicit image referer
    });
  }

  /**
   * Override getImageHeaders to ensure proper referer for xBato CDN
   */
  getImageHeaders(referer) {
    const headers = {
      Referer: referer || DOMAIN,
      'User-Agent': USER_AGENT_JSOUP,
      Accept: 'image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8',
      'Accept-Language': 'en-US,en;q=0.9',
      'Sec-Fetch-Dest': 'image',
      'Sec-Fetch-Mode': 'no-cors',
      'Sec-Fetch-Site': 'cross-site',
    };
    
    // Merge user cookie if available
    const userCookie = this._effectiveUserCookie();
    if (userCookie) {
      headers.Cookie = userCookie;
    }
    
    return headers;
  }

  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) {
      return { ok: false, error: 'URL trống.' };
    }

    // Extract manga slug from URL: /manga/{slug}
    const slugMatch = trimmed.match(/\/manga\/([^/?#]+)/);
    if (!slugMatch) {
      return { ok: false, error: 'URL không hợp lệ (không tìm thấy slug).' };
    }
    const mangaSlug = slugMatch[1];

    const userCookie = this._effectiveUserCookie();
    
    // Fetch manga page for title, cover, description
    let fetched;
    try {
      fetched = await fetchHtml(trimmed, {
        userAgent: options.userAgent || USER_AGENT_JSOUP,
        acceptLanguage: 'en-US,en;q=0.9',
        ...(userCookie ? { cookie: userCookie } : {}),
      });
    } catch (err) {
      return { ok: false, error: String(err?.message || err) };
    }
    
    if (!fetched.ok) {
      return { ok: false, error: fetched.error || 'Không tải được trang truyện.' };
    }

    // Parse title, cover, description from HTML (not chapters yet)
    const { title, coverUrl, description } = parseXbatoMangaPage(
      fetched.html,
      trimmed,
    );
    
    if (!title) {
      return { ok: false, error: 'Không đọc được tên truyện.' };
    }

    // Fetch full chapter list from API
    const apiUrl = `${ORIGIN_BASE}/get-chapter-list?slug=${mangaSlug}`;
    let chapters = [];
    
    try {
      const axios = require('axios');
      const apiResponse = await axios.get(apiUrl, {
        headers: {
          'User-Agent': USER_AGENT_JSOUP,
          'Accept': 'application/json',
          'Accept-Language': 'en-US,en;q=0.9',
          'Referer': trimmed,
          ...(userCookie ? { 'Cookie': userCookie } : {}),
        },
        timeout: 10000,
      });

      // Parse API response - format: {success: true, data: [...]}
      const responseData = apiResponse.data;
      const chapterList = responseData?.data || responseData;
      
      if (Array.isArray(chapterList)) {
        for (const ch of chapterList) {
          const chapterSlug = ch.chapter_slug || '';
          const chapterName = ch.chapter_name || ch.chapter_slug || '';
          if (chapterSlug) {
            const chapterUrl = `${ORIGIN_BASE}/read/${mangaSlug}/${chapterSlug}`;
            chapters.push({ url: chapterUrl, title: chapterName });
          }
        }
      }
    } catch (err) {
      // Fallback to HTML parsing if API fails
      const htmlResult = parseXbatoMangaPage(fetched.html, trimmed);
      chapters = htmlResult.chapters || [];
    }

    return {
      ok: true,
      manga: {
        title,
        coverUrl,
        description: description || '',
        mangaUrl: trimmed,
        mangaId: '',
        siteId: 'xbato',
        sourceLabel: LABEL,
      },
      chapters,
    };
  }

  /**
   * Override to handle lazy-loaded images with data-src and SVG placeholders
   */
  async fetchChapterImages(chapterUrl, referer) {
    const userCookie = this._effectiveUserCookie();
    const fetched = await fetchHtml(chapterUrl, {
      referer,
      acceptLanguage: 'en-US,en;q=0.9',
      ...(userCookie ? { cookie: userCookie } : {}),
    });
    
    if (!fetched.ok) {
      throw new Error(`Không tải được trang chương: ${fetched.error}`);
    }

    const $ = cheerio.load(fetched.html);
    const images = [];
    
    // xBato lazy-loads images: first image has real src, rest have data:image/svg placeholders
    // Real image URLs follow pattern: https://cdn2.merrypsycho.xyz/{manga-slug}/{chapter}/{page}.webp
    
    // Strategy: Find the first loaded image to get the base URL pattern
    let baseUrl = '';
    let foundFirstImage = false;
    
    $('img').each((i, el) => {
      const $img = $(el);
      const src = String($img.attr('src') || '').trim();
      
      // Find first real CDN image to establish pattern
      if (!foundFirstImage && src && src.startsWith('https://cdn2.merrypsycho.xyz/') && src.match(/\/\d+\.webp$/)) {
        foundFirstImage = true;
        // Extract base URL without the page number
        // e.g., https://cdn2.merrypsycho.xyz/regressing-with-the-kings-power/147/0.webp
        //    -> https://cdn2.merrypsycho.xyz/regressing-with-the-kings-power/147/
        const lastSlash = src.lastIndexOf('/');
        baseUrl = src.substring(0, lastSlash + 1);
      }
    });
    
    if (!baseUrl) {
      // Fallback: try to construct from chapter URL
      // /read/{manga-slug}/{chapter-slug} -> https://cdn2.merrypsycho.xyz/{manga-slug}/{chapter}/
      const urlParts = chapterUrl.split('/').filter(Boolean);
      if (urlParts.length >= 4) {
        const mangaSlug = urlParts[urlParts.length - 2];
        const chapterSlug = urlParts[urlParts.length - 1];
        
        const chapterMatch = chapterSlug.match(/chapter-(\d+(?:\.\d+)?)/);
        if (chapterMatch) {
          const chapterNum = chapterMatch[1];
          baseUrl = `https://cdn2.merrypsycho.xyz/${mangaSlug}/${chapterNum}/`;
        }
      }
    }
    
    if (!baseUrl) {
      throw new Error('Không xác định được pattern URL ảnh.');
    }
    
    // Count actual chapter images (exclude ads, UI elements)
    // xBato chapter images are in the main content area, typically have sequential alt text
    let pageCount = 0;
    $('img').each((i, el) => {
      const $img = $(el);
      const alt = String($img.attr('alt') || '').toLowerCase();
      const src = String($img.attr('src') || '').trim();
      
      // Chapter images usually have alt like "Read X chapter Y image Z"
      // or have data:image/svg placeholders in src
      if (alt.includes('chapter') && alt.includes('image') || 
          src.startsWith('data:image/svg+xml') ||
          (src.startsWith('https://cdn2.merrypsycho.xyz/') && src.match(/\/\d+\.webp$/))) {
        pageCount++;
      }
    });
    
    // Fallback: if we can't determine page count, try to probe
    if (pageCount === 0) {
      // Count img tags that are likely chapter images (have lazy class or in main content)
      pageCount = $('img[class*="lazy"], .reader img, .chapter-content img, main img').length;
    }
    
    if (pageCount === 0) {
      throw new Error('Không xác định được số trang của chương.');
    }
    
    // Generate image URLs for all pages (0-indexed)
    for (let i = 0; i < pageCount; i++) {
      const imageUrl = `${baseUrl}${i}.webp`;
      images.push({ imageUrl, ext: 'webp' });
    }
    
    return images;
  }
}

const service = new XbatoService();

function load(url, options) {
  return service.load(url, options);
}

function downloadChapter(payload, connector) {
  return service.downloadChapter(payload, connector || LABEL);
}

/**
 * Fetch search results from xBato search API
 * @param {string} query - Search keyword
 * @param {object} options - Additional options
 * @returns {Promise<object>} Search results
 */
async function fetchSearchResults(query, options = {}) {
  console.log('[xBato] fetchSearchResults called with query:', query);
  
  if (!query || !query.trim()) {
    return { ok: false, error: 'Search query is empty' };
  }

  const searchUrl = `${ORIGIN_BASE}/ajax/search-suggest?keyword=${encodeURIComponent(query)}`;
  console.log('[xBato] Search URL:', searchUrl);
  
  try {
    // Use fetchHtml utility which handles headers properly
    const fetched = await fetchHtml(searchUrl, {
      userAgent: options.userAgent || USER_AGENT_JSOUP,
      acceptLanguage: 'en-US,en;q=0.9',
      headers: {
        'Accept': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
      },
    });

    console.log('[xBato] Search response ok:', fetched.ok);

    if (!fetched.ok) {
      console.error('[xBato] Search fetch failed:', fetched.error);
      return { ok: false, error: fetched.error || 'Search failed' };
    }

    // Parse JSON from HTML response
    let jsonData;
    try {
      jsonData = JSON.parse(fetched.html);
      console.log('[xBato] Parsed JSON successfully');
    } catch (parseErr) {
      console.error('[xBato] JSON parse error:', parseErr);
      console.error('[xBato] Response body:', fetched.html?.substring(0, 200));
      return { ok: false, error: 'Failed to parse JSON response' };
    }
    
    const items = [];
    
    // Response format: {data: [{...}, {...}]}
    const dataArray = Array.isArray(jsonData?.data) ? jsonData.data : [];
    console.log('[xBato] Data array length:', dataArray.length);

    for (const item of dataArray) {
      const slug = String(item.slug || '').trim();
      if (!slug) continue;

      const title = String(item.name || slug).trim();
      const mangaUrl = `${ORIGIN_BASE}/manga/${slug}`;
      
      // Cover URL from API or fallback to pattern
      let coverUrl = String(item.cover_url || '').trim();
      if (!coverUrl) {
        coverUrl = `https://cdn2.merrypsycho.xyz/thumb/${slug}.webp`;
      }
      
      // Latest chapter info - API has chapter_latest as number
      let latestChapterLabel = '';
      if (item.chapter_latest != null) {
        latestChapterLabel = `Chapter ${item.chapter_latest}`;
      }

      items.push({
        title,
        mangaUrl,
        coverUrl,
        latestChapterLabel,
      });
    }

    console.log('[xBato] Returning', items.length, 'search results');
    return {
      ok: true,
      siteId: 'xbato',
      page: 1,
      totalPages: 1, // Search returns single page
      items,
    };
  } catch (err) {
    console.error('[xBato] Search error:', err);
    return { ok: false, error: String(err?.message || err) };
  }
}

/**
 * Fetch latest updates from xBato /newest page or search via API
 */
async function fetchLatestUpdates(options = {}) {
  console.log('[xBato] fetchLatestUpdates called with options:', options);
  
  const rawSearch = options.latestUpdatesSearch ?? options.searchQuery;
  const searchQuery = String(rawSearch || '').trim();
  
  // If search query provided, use search API
  if (searchQuery) {
    console.log('[xBato] Using search API with query:', searchQuery);
    return await fetchSearchResults(searchQuery, options);
  }
  
  console.log('[xBato] Fetching latest updates listing');
  
  // Otherwise, fetch latest updates listing
  const page = Math.max(1, Math.floor(Number(options.page) || 1));
  const listingUrl = page === 1 
    ? `${ORIGIN_BASE}/newest` 
    : `${ORIGIN_BASE}/newest/page/${page}`;

  let fetched;
  try {
    fetched = await fetchHtml(listingUrl, {
      userAgent: options.userAgent || USER_AGENT_JSOUP,
      acceptLanguage: 'en-US,en;q=0.9',
    });
  } catch (err) {
    return { ok: false, error: String(err?.message || err) };
  }

  if (!fetched.ok) {
    return { ok: false, error: fetched.error || 'Không tải được danh sách mới cập nhật.' };
  }

  const $ = cheerio.load(fetched.html);
  const itemsMap = new Map(); // Use map to merge duplicate manga entries

  // Parse manga items from listing page
  // Note: xBato lists each manga twice - once with image, once with title link
  $('a[href*="/manga/"]').each((_, el) => {
    const $link = $(el);
    const href = String($link.attr('href') || '').trim();
    
    if (!href || !href.includes('/manga/')) return;
    
    const mangaUrl = resolveUrl(listingUrl, href);
    
    // Get or create item for this manga URL
    let item = itemsMap.get(mangaUrl);
    if (!item) {
      item = {
        title: '',
        mangaUrl,
        coverUrl: '',
        latestChapterLabel: '',
      };
      itemsMap.set(mangaUrl, item);
    }
    
    // Get title if not already set
    if (!item.title) {
      let title = $link.text().trim();
      if (!title || title.length < 3) {
        title = $link.find('h3, h4').first().text().trim();
      }
      if (title && title.length >= 3) {
        item.title = title;
      }
    }
    
    // Get cover image if not already set
    if (!item.coverUrl) {
      const $img = $link.find('img').first();
      if ($img.length) {
        const dataSrc = String($img.attr('data-src') || '').trim();
        const src = String($img.attr('src') || '').trim();
        
        // Prefer data-src for xBato lazy-loaded images
        const raw = dataSrc || src;
        
        if (raw && raw.startsWith('http') && !raw.startsWith('data:image/') && !raw.includes('image-default')) {
          item.coverUrl = resolveUrl(listingUrl, raw);
        }
      }
    }
    
    // Get latest chapter info if not already set
    if (!item.latestChapterLabel) {
      const $parent = $link.closest('div, article');
      const $chapterLink = $parent.find('a[href*="/read/"]').first();
      if ($chapterLink.length) {
        item.latestChapterLabel = $chapterLink.text().trim();
      }
    }
  });

  // Convert map to array, filter out items without title
  const items = Array.from(itemsMap.values()).filter(item => item.title);

  // Parse pagination to get total pages
  let totalPages = 1;
  $('a[href*="/newest/page/"]').each((_, el) => {
    const href = String($(el).attr('href') || '');
    const match = href.match(/\/page\/(\d+)/);
    if (match) {
      const pageNum = parseInt(match[1], 10);
      if (pageNum > totalPages) totalPages = pageNum;
    }
  });

  return {
    ok: true,
    siteId: 'xbato',
    page,
    totalPages,
    items,
  };
}

module.exports = {
  DOMAIN,
  LABEL,
  load,
  downloadChapter,
  fetchLatestUpdates,
  parseXbatoMangaPage,
};
