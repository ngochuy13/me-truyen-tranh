/**
 * MangaBall connector — mangaball.net
 * Site uses JavaScript (Next.js) to render dynamic content.
 * Uses Electron BrowserWindow to render pages and extract chapters from DOM.
 */
const fs = require('fs');
const path = require('path');
const pLimit = require('p-limit');
const cheerio = require('cheerio');
const { loadOrCreate } = require('../utils/storage/downloadDb');
const cookieManager = require('../utils/storage/cookieManager');
const {
  formatFolderName,
  formatChapterTitle,
  formatChapterFolderName,
  formatChapterPageFileName,
  isFlatChapterLayout,
  MAX_LENGTH_FOLDER_NAME,
} = require('../utils/core/mangaUtils');
const { USER_AGENT } = require('../utils/connector/htmlConnectorUtils');
const logger = require('../utils/core/logger').createLogger('MangaBall');

const SITE_DOMAIN = 'https://mangaball.net';
const IMG_REFERER = 'https://mangaball.net/';
const LABEL = 'MangaBall';

const noop = () => {};

/**
 * Resolve relative API/static paths to absolute URLs; drop scanlation group icons (not page images).
 * Node fetch() throws "Failed to parse URL" for paths like /storage/... without a base.
 */
function normalizeMangaballImageUrl(rawUrl) {
  const trimmed = String(rawUrl || '').trim();
  if (!trimmed) return null;
  const pathOnly = trimmed.split('?')[0].toLowerCase();
  if (pathOnly.includes('/storage/groups/icons/') || pathOnly.includes('/groups/icons/')) {
    return null;
  }
  if (/^https?:\/\//i.test(trimmed)) {
    return trimmed.replace(/^http:\/\//i, 'https://');
  }
  if (trimmed.startsWith('//')) {
    return `https:${trimmed}`;
  }
  if (trimmed.startsWith('/')) {
    return `${SITE_DOMAIN}${trimmed}`;
  }
  if (/\.(jpe?g|png|webp|avif|gif)(\?|$)/i.test(trimmed) && !trimmed.includes('..')) {
    return `${SITE_DOMAIN}/${trimmed.replace(/^\/+/, '')}`;
  }
  return null;
}

function extractTitleInfo(urlString) {
  const s = String(urlString || '').trim();
  const m = s.match(/\/title-detail\/([^/?#]+)/);
  if (!m) return null;

  const fullSlug = m[1];
  const parts = fullSlug.split('-');
  if (parts.length < 2) return null;

  const titleId = parts[parts.length - 1];
  if (!/^[0-9a-f]{24}$/i.test(titleId)) return null;

  return { fullSlug, titleId };
}

async function fetchHtml(url) {
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': USER_AGENT,
        Accept: 'text/html,application/xhtml+xml',
        Referer: SITE_DOMAIN,
      },
    });
    if (!res.ok) return { ok: false, error: `HTTP ${res.status}` };
    return { ok: true, html: await res.text() };
  } catch (e) {
    return { ok: false, error: String(e?.message || e) };
  }
}

async function fetchJson(url) {
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': USER_AGENT,
        Accept: 'application/json',
        Referer: SITE_DOMAIN,
      },
    });
    if (!res.ok) return { ok: false, error: `HTTP ${res.status}` };
    const data = await res.json();
    return { ok: true, data };
  } catch (e) {
    return { ok: false, error: String(e?.message || e) };
  }
}

/**
 * Find largest array in __NEXT_DATA__ where each item has translations[] (MangaBall chapter groups).
 */
function deepFindChapterGroupArray(root) {
  const candidates = [];
  function visit(node, depth) {
    if (depth > 18 || node == null) return;
    if (Array.isArray(node)) {
      if (node.length > 0) {
        const allHaveTranslations = node.every(
          (it) =>
            it &&
            typeof it === 'object' &&
            !Array.isArray(it) &&
            Array.isArray(it.translations),
        );
        if (allHaveTranslations) candidates.push(node);
      }
      for (const item of node) visit(item, depth + 1);
      return;
    }
    if (typeof node === 'object') {
      for (const k of Object.keys(node)) visit(node[k], depth + 1);
    }
  }
  visit(root, 0);
  candidates.sort((a, b) => b.length - a.length);
  return candidates[0] || [];
}

/**
 * Extract a numeric chapter/volume value from a title string for sorting.
 */
function extractChapterSortKey(title) {
  const s = String(title || '').trim();
  if (!s) return null;
  const kwMatch = s.match(
    /(?:chapter|chap|ch\.?|vol\.?)\s*[-#:]?\s*(\d+(?:\.\d+)?)/i,
  );
  if (kwMatch) return { num: parseFloat(kwMatch[1]), raw: kwMatch[0] };
  const plain = s.match(/^(\d+(?:\.\d+)?)\b/);
  if (plain) return { num: parseFloat(plain[1]), raw: plain[0] };
  return null;
}

function browserRowToChapter(row) {
  const chapterId = row.chapterId;
  let fullTitle = row.chapterTitle || '';
  if (row.groupName) fullTitle += ` [${row.groupName}]`;
  const language = row.language || '';
  if (language && language !== 'English') fullTitle += ` (${language})`;
  return {
    url: `${SITE_DOMAIN}/chapter-detail/${chapterId}/`,
    title: formatChapterTitle(fullTitle),
    pages: 0,
    language,
  };
}

function sortChaptersByNumber(chapters) {
  return [...chapters].sort((a, b) => {
    const ka = extractChapterSortKey(a.title);
    const kb = extractChapterSortKey(b.title);
    if (ka && kb) return kb.num - ka.num;
    if (ka && !kb) return -1;
    if (!ka && kb) return 1;
    return 0;
  });
}

function chapterIdFromMangaballUrl(urlString) {
  const m = String(urlString || '').match(/chapter-detail\/([^/?#]+)/i);
  return m ? m[1] : '';
}

function filterMangaballDomChaptersByLang(chapters, lang) {
  if (!chapters.length) return chapters;
  if (!chapters[0].language) return chapters;
  const langMap = {
    en: ['english'],
    vi: ['vietnamese', 'tiếng việt'],
    ja: ['japanese', '日本語'],
  };
  const targetLangs = langMap[lang] || langMap.en;
  const filtered = chapters.filter((ch) => {
    const chLang = (ch.language || '').toLowerCase().trim();
    return targetLangs.some((l) => {
      const targetLower = l.toLowerCase();
      return chLang === targetLower || chLang.startsWith(targetLower);
    });
  });
  if (filtered.length === 0) {
    logger.warn('Language filter removed all chapters; keeping unfiltered list');
    return chapters;
  }
  return filtered.map(({ language: _lang, ...rest }) => rest);
}

// ─── Browser-injected JS snippets ────────────────────────────────────────────

/**
 * Shared findGroupHeading helper — inlined into browser JS snippets.
 * Walks DOM siblings/parents to locate the nearest chapter group heading (e.g. "Ch. 9").
 */
const FIND_GROUP_HEADING_JS = `
  function findGroupHeading(el) {
    let cur = el;
    while (cur) {
      let prev = cur.previousElementSibling;
      while (prev) {
        const tag = prev.tagName;
        if (/^H[1-6]$/.test(tag)) {
          const t = prev.textContent.trim();
          if (/ch(ap(ter)?)?\.?\\s*\\d/i.test(t) || /vol\\.?\\s*\\d/i.test(t) || /^\\d+(\\.\\d+)?$/.test(t)) return t;
        }
        const bold = prev.querySelector('b, strong, [class*="chapter-num"], [class*="chapterNum"]');
        if (bold) {
          const t = bold.textContent.trim();
          if (/ch(ap(ter)?)?\.?\\s*\\d/i.test(t) || /vol\\.?\\s*\\d/i.test(t) || /^\\d+(\\.\\d+)?$/.test(t)) return t;
        }
        const directText = prev.textContent.trim();
        if (directText.length < 30 && (/ch(ap(ter)?)?\.?\\s*\\d/i.test(directText) || /vol\\.?\\s*\\d/i.test(directText))) return directText;
        prev = prev.previousElementSibling;
      }
      cur = cur.parentElement;
    }
    return '';
  }`;

/** Extract chapter rows from rendered DOM, prepending group heading (Ch. X) for consistent naming. */
const CHAPTER_ROWS_EXTRACT_JS = `(function () {
  const rows = [];
  ${FIND_GROUP_HEADING_JS}
  document.querySelectorAll('div.chapter-translation[data-chapter-id]').forEach((div) => {
    const chapterId = div.getAttribute('data-chapter-id');
    if (!chapterId) return;
    const langBadge = div.querySelector('span.badge');
    const language = langBadge ? langBadge.textContent.trim() : '';
    const chapterSpan = div.querySelector('span.group.small.text-primary');
    let chapterTitle = chapterSpan ? chapterSpan.textContent.trim() : '';
    chapterTitle = chapterTitle.replace(/^\\s*Chapter\\s*/i, 'Chapter ').trim();
    const groupSpan = div.querySelector('span.group.small.text-info');
    let groupName = '';
    if (groupSpan) {
      const textNodes = Array.from(groupSpan.childNodes)
        .filter((node) => node.nodeType === Node.TEXT_NODE)
        .map((node) => node.textContent.trim())
        .join(' ');
      groupName = textNodes || groupSpan.textContent.trim();
    }
    const heading = findGroupHeading(div);
    if (heading) {
      const stripped = chapterTitle.replace(/^(chapter|chap|ch\\.?)\\s*\\d+(\\.\\d+)?\\s*/i, '').trim();
      chapterTitle = stripped ? heading + ' ' + stripped : heading;
    }
    rows.push({ chapterId, language, chapterTitle, groupName });
  });
  return rows;
})()`;

const PAGINATION_DETECT_JS = `(function () {
  function pagRoots() {
    const roots = [];
    document.querySelectorAll('[class]').forEach((el) => {
      if (/pagination/i.test(el.getAttribute('class') || '')) roots.push(el);
    });
    return roots;
  }
  let maxPage = 1;
  let param = '';
  const allowedParam = { page: 1, p: 1, chapterpage: 1, translationpage: 1, offset: 1, skip: 1 };
  document.querySelectorAll('a[href]').forEach((a) => {
    const href = a.getAttribute('href') || '';
    const m = href.match(/[?&]([a-zA-Z][a-zA-Z0-9_-]*)=([0-9]+)/);
    if (!m) return;
    const key = m[1].toLowerCase();
    if (!allowedParam[key]) return;
    const pnum = parseInt(m[2], 10);
    if (pnum < 2 || pnum > 600) return;
    param = m[1];
    if (pnum > maxPage && pnum < 200) maxPage = pnum;
  });
  const roots = pagRoots();
  (roots.length ? roots : [document.body]).forEach((root) => {
    root.querySelectorAll('button, a[role="button"], a').forEach((el) => {
      const raw = el.textContent.replace(/\\s+/g, '').trim();
      if (raw === '' || raw === '...' || raw === '>' || raw === '<' || raw === '>>' || raw === '<<') return;
      const num = parseInt(raw, 10);
      if (!Number.isNaN(num) && num > maxPage && num < 200) maxPage = num;
    });
  });
  return { maxPage, param };
})()`;

const PAGINATION_HAS_NEXT_JS = `(function () {
  function pagRoots() {
    const roots = [];
    document.querySelectorAll('[class]').forEach((el) => {
      if (/pagination/i.test(el.getAttribute('class') || '')) roots.push(el);
    });
    return roots;
  }
  const rel = document.querySelector('a[rel="next"]');
  if (rel && rel.offsetParent !== null && rel.getAttribute('aria-disabled') !== 'true') return true;
  const cur = document.querySelector('[aria-current="page"]');
  if (cur) {
    let sib = cur.nextElementSibling;
    while (sib) {
      if (sib.matches && sib.matches('button, a[role="button"], a')) {
        const raw = sib.textContent.replace(/\\s+/g, '').trim();
        if (raw === '>' || raw === '›') {
          if (!sib.disabled && sib.getAttribute('aria-disabled') !== 'true') return true;
        }
        if (/^\\d+$/.test(raw) && !sib.disabled) return true;
      }
      sib = sib.nextElementSibling;
    }
  }
  const roots = pagRoots();
  for (const root of roots.length ? roots : [document.body]) {
    for (const el of root.querySelectorAll('button, a[role="button"]')) {
      const raw = el.textContent.replace(/\\s+/g, '').trim();
      if (raw !== '>' && raw !== '›') continue;
      if (el.disabled || el.getAttribute('aria-disabled') === 'true') continue;
      if (el.classList.contains('disabled')) continue;
      return true;
    }
    for (const el of root.querySelectorAll('button[aria-label*="next" i]')) {
      if (el.disabled || el.getAttribute('aria-disabled') === 'true') continue;
      const lab = (el.getAttribute('aria-label') || '').toLowerCase();
      if (lab.includes('last') || lab.includes('cuối')) continue;
      return true;
    }
  }
  return false;
})()`;

const READ_MANGA_META_JS = `(function () {
  const out = { title: '', coverUrl: '' };
  const absUrl = (u) => {
    if (!u || typeof u !== 'string') return '';
    const s = u.trim();
    if (!s) return '';
    if (/^https?:\\/\\//i.test(s)) return s;
    if (s.startsWith('//')) return 'https:' + s;
    if (s.startsWith('/')) return window.location.origin + s;
    return s;
  };
  const pickFromObject = (obj, titleKeys, coverKeys) => {
    if (!obj || typeof obj !== 'object') return;
    for (const k of titleKeys) {
      const v = obj[k];
      if (typeof v === 'string' && v.trim().length > 2) {
        out.title = v.trim();
        break;
      }
      if (v && typeof v === 'object' && !Array.isArray(v)) {
        const sub =
          v.en || v.vi || v.ja || v.jp || Object.values(v).find((x) => typeof x === 'string');
        if (typeof sub === 'string' && sub.trim().length > 2) {
          out.title = sub.trim();
          break;
        }
      }
    }
    for (const k of coverKeys) {
      const v = obj[k];
      if (typeof v === 'string' && v.trim()) {
        out.coverUrl = absUrl(v.trim());
        break;
      }
    }
  };
  try {
    const el = document.querySelector('#__NEXT_DATA__');
    if (el) {
      const pp = JSON.parse(el.textContent).props?.pageProps;
      if (pp) {
        pickFromObject(pp, ['title', 'name', 'englishTitle', 'mangaTitle'], [
          'coverUrl', 'cover', 'thumbnailUrl', 'thumbnail', 'poster',
        ]);
        const nested = pp.titleDetail || pp.manga || pp.series || pp.data || pp.initialData;
        if (nested && typeof nested === 'object') {
          if (!out.title) pickFromObject(nested, ['title', 'name', 'englishTitle'], []);
          if (!out.coverUrl) pickFromObject(nested, [], ['coverUrl', 'cover', 'thumbnailUrl', 'thumbnail']);
        }
      }
    }
  } catch (e) {}
  try {
    const ogTitle = document.querySelector('meta[property="og:title"]')?.getAttribute('content');
    if (ogTitle && (!out.title || out.title.length < 3)) {
      out.title = ogTitle
        .split('|')[0]
        .split(' - ')[0]
        .replace(/\\s*-\\s*MangaBall\\s*$/i, '')
        .replace(/\\s*MangaBall\\s*$/i, '')
        .trim();
    }
    const ogImage = document.querySelector('meta[property="og:image"]')?.getAttribute('content');
    if (ogImage && !out.coverUrl) out.coverUrl = absUrl(ogImage);
  } catch (e) {}
  if (!out.title || out.title.length < 2) {
    const h = document.querySelector(
      'main h1, article h1, h1.text-3xl, [class*="title-detail"] h1, h1.font-bold',
    );
    if (h) {
      const txt = h.textContent
        .trim()
        .split(/\\n/)
        .map((s) => s.trim())
        .find((s) => s.length > 2);
      if (txt && !/^mangaball$/i.test(txt)) out.title = txt;
    }
  }
  return out;
})()`;

/** Click a specific page number button (or > / Next fallback) in pagination. */
const CLICK_PAGE_JS = (targetPage) => `(function () {
  const target = ${targetPage};
  function pagRoots() {
    const roots = [];
    document.querySelectorAll('[class]').forEach((el) => {
      if (/pagination/i.test(el.getAttribute('class') || '')) roots.push(el);
    });
    return roots;
  }
  const roots = pagRoots();
  const scope = roots.length ? roots : [document.body];
  for (const root of scope) {
    for (const el of root.querySelectorAll('button, a[role="button"], a')) {
      const raw = el.textContent.replace(/\\s+/g, '').trim();
      if (raw === String(target) && !el.disabled && el.getAttribute('aria-disabled') !== 'true') {
        el.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, view: window }));
        return 'clicked_number';
      }
    }
  }
  for (const root of scope) {
    for (const el of root.querySelectorAll('button, a[role="button"], a')) {
      if (el.disabled || el.getAttribute('aria-disabled') === 'true') continue;
      const lbl = (el.getAttribute('aria-label') || '').toLowerCase();
      if (lbl.includes('next') && !lbl.includes('last')) {
        el.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, view: window }));
        return 'clicked_aria_next';
      }
      const hasSvg = el.querySelector('svg');
      const raw = el.textContent.replace(/\\s+/g, '').trim();
      if ((raw === '>' || raw === '›' || (raw === '' && hasSvg)) && !el.disabled) {
        el.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, view: window }));
        return 'clicked_chevron';
      }
    }
  }
  return 'not_found';
})()`;

// ─── Core logic ──────────────────────────────────────────────────────────────

async function fetchChaptersFromApi(titleId, fullSlug, lang = 'en', uiLog = noop) {
  const cookieValue = cookieManager.getEffectiveCookie('mangaball') || '';
  const pageUrl = `${SITE_DOMAIN}/title-detail/${fullSlug}`;

  const { BrowserWindow } = require('electron');
  let win = null;

  try {
    win = new BrowserWindow({
      show: false,
      webPreferences: {
        nodeIntegration: false,
        contextIsolation: true,
        javascript: true,
        partition: 'persist:mangaball',
      },
    });

    win.webContents.setUserAgent(
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    );

    if (cookieValue) {
      const cookies = cookieValue.split(';').map((c) => c.trim());
      const ses = win.webContents.session;
      for (const cookie of cookies) {
        const [name, value] = cookie.split('=');
        if (name && value) {
          try {
            await ses.cookies.set({ url: SITE_DOMAIN, name: name.trim(), value: value.trim() });
          } catch (err) {
            logger.warn(`Failed to set cookie: ${name}`, err.message);
          }
        }
      }
    }

    uiLog('Đang tải trang truyện...', 'info');
    await win.loadURL(pageUrl);
    await new Promise((resolve) => setTimeout(resolve, 3500));

    let mangaMeta = {};
    try {
      mangaMeta = await win.webContents.executeJavaScript(READ_MANGA_META_JS);
    } catch (e) {
      logger.warn('readMangaMeta failed', e.message);
    }

    // Try __NEXT_DATA__ JSON for chapter list
    let jsonChapters = [];
    try {
      const ndText = await win.webContents.executeJavaScript(
        `document.querySelector('#__NEXT_DATA__')?.textContent || ''`,
      );
      if (ndText) {
        const tree = deepFindChapterGroupArray(JSON.parse(ndText));
        if (tree.length) {
          jsonChapters = parseChaptersFromMangaBallApi(tree, lang);
          logger.debug(`__NEXT_DATA__: ${tree.length} groups → ${jsonChapters.length} chapters`);
        }
      }
    } catch (e) {
      logger.warn('__NEXT_DATA__ scan failed', e.message);
    }

    // Detect pagination
    let pagInfo = { maxPage: 1, param: '' };
    try {
      pagInfo = await win.webContents.executeJavaScript(PAGINATION_DETECT_JS);
    } catch (e) {
      logger.warn('pagination detect failed', e.message);
    }

    let hasPagerNext = false;
    try {
      hasPagerNext = await win.webContents.executeJavaScript(PAGINATION_HAS_NEXT_JS);
    } catch (_) { /* ignore */ }

    const mergedById = new Map();
    const paramName = pagInfo.param || 'page';
    const maxPagesToFetch = Math.min(Math.max(Number(pagInfo.maxPage) || 1, 1), 150);
    let urlStall = 0;

    uiLog(`Đang quét chapters (${maxPagesToFetch} trang)...`, 'info');

    // Phase 1: URL-based crawl
    for (let pageNum = 1; pageNum <= maxPagesToFetch; pageNum++) {
      if (pageNum > 1) {
        const sep = pageUrl.includes('?') ? '&' : '?';
        const nextUrl = `${pageUrl}${sep}${encodeURIComponent(paramName)}=${pageNum}`;
        await win.loadURL(nextUrl);
        await new Promise((r) => setTimeout(r, 3000));
      }

      let rows = [];
      try {
        rows = await win.webContents.executeJavaScript(CHAPTER_ROWS_EXTRACT_JS);
      } catch (e) {
        logger.warn(`Row extract page ${pageNum} failed`, e.message);
      }

      let added = 0;
      for (const row of rows) {
        if (!row.chapterId || mergedById.has(row.chapterId)) continue;
        mergedById.set(row.chapterId, browserRowToChapter(row));
        added++;
      }

      if (pageNum > 1 && added === 0) {
        urlStall++;
        if (urlStall >= 2) break;
      } else {
        urlStall = 0;
      }
    }

    const domChapters = [...mergedById.values()];

    const unionById = new Map();
    const mergeChapterList = (list) => {
      for (const ch of list) {
        const id = chapterIdFromMangaballUrl(ch.url);
        if (id && !unionById.has(id)) unionById.set(id, ch);
      }
    };
    mergeChapterList(domChapters);
    mergeChapterList(jsonChapters);

    let chapters = [...unionById.values()];

    // Phase 2: Click-by-page collect for SPA pages that don't respond to URL params
    const shouldRunClickCollect =
      hasPagerNext || pagInfo.maxPage > 1 || urlStall >= 2 || domChapters.length === 0;

    if (shouldRunClickCollect) {
      uiLog(`Đang quét thêm bằng pagination click...`, 'info');
      await win.loadURL(pageUrl);
      await new Promise((r) => setTimeout(r, 3500));

      const clickMaxPage = Math.min(Math.max(Number(pagInfo.maxPage) || 1, 1), 200);
      for (let targetPage = 1; targetPage <= clickMaxPage; targetPage++) {
        if (targetPage > 1) {
          try {
            const clicked = await win.webContents.executeJavaScript(CLICK_PAGE_JS(targetPage));
            if (clicked === 'not_found') break;
            await new Promise((r) => setTimeout(r, 3000));
          } catch (e) {
            logger.warn(`Page ${targetPage} click error`, e.message);
            break;
          }
        }

        let rows = [];
        try {
          rows = await win.webContents.executeJavaScript(CHAPTER_ROWS_EXTRACT_JS);
        } catch (e) {
          logger.warn(`Page ${targetPage} extract error`, e.message);
        }

        for (const row of rows) {
          if (!row.chapterId || unionById.has(row.chapterId)) continue;
          unionById.set(row.chapterId, browserRowToChapter(row));
        }
      }

      chapters = [...unionById.values()];
    }

    chapters = filterMangaballDomChaptersByLang(chapters, lang);
    chapters = sortChaptersByNumber(chapters);

    win.close();

    if (chapters.length === 0) {
      uiLog('Không tìm thấy chapters.', 'warn');
      return {
        ok: false,
        error:
          'Không tìm thấy chapters. Có thể manga này yêu cầu đăng nhập hoặc chapters bị khóa. Hãy kiểm tra cookie đã lưu có đúng không.',
        mangaMeta,
      };
    }

    uiLog(`Tìm thấy ${chapters.length} chapters.`, 'success');
    return { ok: true, chapters, mangaMeta };
  } catch (e) {
    logger.error('fetchChaptersFromApi failed', e.message);
    if (win && !win.isDestroyed()) win.close();
    return { ok: false, error: `Lỗi: ${e.message || String(e)}` };
  }
}

function parseChaptersFromMangaBallApi(data, lang = 'en') {
  const chapters = [];
  const langMap = {
    en: ['en', 'english'],
    vi: ['vi', 'vietnamese'],
    ja: ['ja', 'japanese', 'jp'],
  };
  const targetLangs = langMap[lang] || ['en', 'english'];

  if (!Array.isArray(data)) return chapters;

  for (const chapterGroup of data) {
    if (!chapterGroup || typeof chapterGroup !== 'object') continue;

    const chNum = chapterGroup.number || chapterGroup.number_float || '';
    const groupTitle = chapterGroup.title || '';
    const translations = chapterGroup.translations || [];
    if (!Array.isArray(translations)) continue;

    for (const trans of translations) {
      if (!trans || typeof trans !== 'object') continue;

      const transLang = (trans.language || '').toLowerCase();
      const transLangName = (trans.languageName || '').toLowerCase();

      const langMatch = targetLangs.some(
        (l) => transLang.includes(l) || transLangName.includes(l),
      );
      if (!langMatch) continue;

      const transId = trans.id || '';
      const transName = trans.name || '';
      const groupInfo = trans.group || {};
      const groupName = groupInfo.name || '';
      const pages = trans.pages || 0;
      const volume = trans.volume || '';

      let displayTitle = chNum ? `${chNum}` : 'Chapter';

      if (transName && transName !== groupTitle && transName !== 'OFFICIAL TRANSLATION') {
        displayTitle += ` - ${transName}`;
      } else if (groupTitle && groupTitle !== 'OFFICIAL TRANSLATION') {
        displayTitle += ` - ${groupTitle}`;
      }

      if (groupName) displayTitle += ` [${groupName}]`;
      if (volume && volume !== '0') displayTitle += ` (Vol ${volume})`;

      let chapterUrl = trans.url || '';
      if (!chapterUrl && transId) {
        chapterUrl = `${SITE_DOMAIN}/chapter-detail/${transId}/`;
      }

      if (chapterUrl) {
        chapterUrl = chapterUrl.replace(/^http:\/\//, 'https://');
        chapters.push({
          url: chapterUrl,
          title: formatChapterTitle(displayTitle),
          pages,
          language: transLangName,
        });
      }
    }
  }

  return chapters;
}

async function load(url, lang = 'en', uiLog = noop) {
  const trimmed = String(url || '').trim();
  if (!trimmed) return { ok: false, error: 'URL trống.' };

  const extracted = extractTitleInfo(trimmed);
  if (!extracted) {
    return {
      ok: false,
      error:
        'Không lấy được title ID từ URL. URL phải có dạng: https://mangaball.net/title-detail/<slug>-<titleId>',
    };
  }

  uiLog('Đang lấy thông tin truyện...', 'info');

  let fallbackTitle = extracted.fullSlug;
  let fallbackCover = '';
  const r = await fetchHtml(trimmed);
  if (r.ok) {
    const $ = cheerio.load(r.html);
    $('h6, h1, h2').each((i, el) => {
      const t = $(el).text().trim();
      if (t && t.length > 3 && t.length < 200 && !/^mangaball$/i.test(t)) {
        fallbackTitle = t;
        return false;
      }
    });
    if (fallbackTitle === extracted.fullSlug) {
      const titleText = $('title').text();
      const fromTag = titleText.split('|')[0].split('-')[0].trim();
      if (fromTag && !/^mangaball$/i.test(fromTag)) fallbackTitle = fromTag;
    }
    $('img').each((i, el) => {
      const src = $(el).attr('src') || '';
      if (src && (src.includes('cover') || src.includes('bulbasaur'))) {
        fallbackCover = src;
        return false;
      }
    });
  }

  const chaptersResult = await fetchChaptersFromApi(
    extracted.titleId,
    extracted.fullSlug,
    lang,
    uiLog,
  );

  const mm = chaptersResult.mangaMeta || {};
  let title =
    mm.title && String(mm.title).trim().length > 2 ? String(mm.title).trim() : fallbackTitle;
  if (!title) title = extracted.fullSlug;

  let coverUrl = mm.coverUrl || fallbackCover;
  if (coverUrl) {
    const normalizedCover = normalizeMangaballImageUrl(coverUrl);
    if (normalizedCover) coverUrl = normalizedCover;
  }

  if (!chaptersResult.ok) {
    return {
      ok: true,
      manga: { title, coverUrl, mangaUrl: trimmed, siteId: 'mangaball', sourceLabel: LABEL },
      chapters: [],
      warning: chaptersResult.error || 'Không tìm thấy chapters.',
    };
  }

  return {
    ok: true,
    manga: { title, coverUrl, mangaUrl: trimmed, siteId: 'mangaball', sourceLabel: LABEL },
    chapters: chaptersResult.chapters,
  };
}

// ─── Download ────────────────────────────────────────────────────────────────

function resolveMangaDir(baseSaveDir, mangaTitle) {
  return path.join(baseSaveDir, formatFolderName(mangaTitle, MAX_LENGTH_FOLDER_NAME));
}

function resolveChapterDir(baseSaveDir, mangaTitle, chapterTitle, chapterFolderFormat) {
  const mangaDir = resolveMangaDir(baseSaveDir, mangaTitle);
  if (isFlatChapterLayout(chapterFolderFormat)) {
    return mangaDir;
  }
  return path.join(mangaDir, formatChapterFolderName(chapterTitle, chapterFolderFormat));
}

async function downloadCoverIfNeeded(coverUrl, mangaDir, log) {
  if (!coverUrl) return;
  const resolvedCoverUrl = normalizeMangaballImageUrl(coverUrl);
  if (!resolvedCoverUrl) return;
  fs.mkdirSync(mangaDir, { recursive: true });
  let ext = '.webp';
  try {
    ext = path.extname(new URL(resolvedCoverUrl).pathname).toLowerCase() || '.webp';
  } catch {
    /* */
  }
  const coverPath = path.join(mangaDir, `cover${ext}`);
  if (fs.existsSync(coverPath) && fs.statSync(coverPath).size > 0) return;
  try {
    const res = await fetch(resolvedCoverUrl, {
      headers: { 'User-Agent': USER_AGENT, Referer: IMG_REFERER },
    });
    if (!res.ok) {
      log('Tải cover thất bại.', 'warn');
      return;
    }
    const buf = Buffer.from(await res.arrayBuffer());
    if (buf.length) {
      fs.writeFileSync(coverPath, buf);
      log(`Đã lưu cover: ${path.basename(coverPath)}`, 'success');
    }
  } catch {
    log('Tải cover lỗi.', 'warn');
  }
}

async function downloadImageToFile(imageUrl, filePath) {
  const res = await fetch(imageUrl, {
    headers: {
      Referer: IMG_REFERER,
      'User-Agent': USER_AGENT,
      Accept: 'image/avif,image/webp,image/*,*/*;q=0.8',
    },
    redirect: 'follow',
  });
  if (!res.ok) return { ok: false };
  const buf = Buffer.from(await res.arrayBuffer());
  if (!buf.length) return { ok: false };
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  fs.writeFileSync(filePath, buf);
  return { ok: true };
}

function getFileExt(u) {
  try {
    const p = String(u).split('?')[0];
    const e = p.split('.').pop().toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'avif'].includes(e)) return e;
  } catch {
    /* */
  }
  return 'webp';
}

async function fetchChapterImages(chapterUrl) {
  const chIdMatch = chapterUrl.match(/chapter-detail\/([^/?#]+)/i);
  if (!chIdMatch) {
    return { ok: false, error: 'Không lấy được chapter ID từ URL.' };
  }

  const chapterId = chIdMatch[1];
  const apiEndpoint = `${SITE_DOMAIN}/api/v1/chapter/chapter-detail/${chapterId}`;
  const r = await fetchJson(apiEndpoint);

  if (r.ok && r.data) {
    const urls = extractImageUrlsFromChapterDetail(r.data);
    if (urls.length > 0) return { ok: true, urls };
  }

  const htmlResult = await fetchHtml(chapterUrl);
  if (!htmlResult.ok) return { ok: false, error: htmlResult.error };

  const $ = cheerio.load(htmlResult.html);
  const urls = [];

  $('img').each((i, el) => {
    const src = $(el).attr('src') || $(el).attr('data-src') || '';
    if (src && (src.includes('bulbasaur') || src.match(/\.(jpg|jpeg|png|webp|avif)(\?|$)/i))) {
      const normalizedSrc = normalizeMangaballImageUrl(src);
      if (normalizedSrc && !urls.includes(normalizedSrc)) urls.push(normalizedSrc);
    }
  });

  $('script:not([src])').each((i, el) => {
    const content = $(el).html() || '';
    const arrayMatches = content.match(/\[[\s\S]*?\]/g);
    if (arrayMatches) {
      for (const arr of arrayMatches) {
        const urlMatches = arr.match(
          /https?:\/\/[^\s"']+\.(jpg|jpeg|png|webp|avif)(\?[^\s"']*)?/gi,
        );
        if (urlMatches) {
          urlMatches.forEach((url) => {
            if (!urls.includes(url)) urls.push(url);
          });
        }
      }
    }
  });

  if (urls.length === 0) {
    return {
      ok: false,
      error: 'Không tìm thấy ảnh. Site có thể yêu cầu đăng nhập hoặc chapter bị khóa.',
    };
  }

  return { ok: true, urls };
}

function extractImageUrlsFromChapterDetail(data) {
  const urls = [];
  const possiblePaths = [
    data.images,
    data.pages,
    data.chapter?.images,
    data.chapter?.pages,
    data.data?.images,
    data.data?.pages,
  ];

  for (const images of possiblePaths) {
    if (!images) continue;
    if (Array.isArray(images)) {
      for (const item of images) {
        if (typeof item === 'string' && item.match(/\.(jpg|jpeg|png|webp|avif)(\?|$)/i)) {
          const normalizedItem = normalizeMangaballImageUrl(item);
          if (normalizedItem && !urls.includes(normalizedItem)) urls.push(normalizedItem);
        } else if (item && typeof item === 'object') {
          const url = item.url || item.src || item.image || item.link;
          const normalizedUrl = normalizeMangaballImageUrl(url);
          if (normalizedUrl && !urls.includes(normalizedUrl)) urls.push(normalizedUrl);
        }
      }
    }
    if (urls.length > 0) break;
  }

  return urls;
}

async function downloadChapter(
  {
    mangaTitle,
    mangaUrl,
    chapterUrl,
    chapterTitle,
    baseSaveDir,
    numberOfThreads = 3,
    coverUrl,
    chapterFolderFormat,
    onLog,
    onProgress,
    shouldAbort,
  },
  connector = LABEL,
) {
  const log = (msg, level = 'info') => {
    if (typeof onLog === 'function') onLog(msg, level);
  };
  const report = (payload) => {
    if (typeof onProgress === 'function') onProgress(payload);
  };

  const chapterDir = resolveChapterDir(baseSaveDir, mangaTitle, chapterTitle, chapterFolderFormat);
  const dbChapterTitle = formatChapterTitle(chapterTitle);
  const mangaDir = resolveMangaDir(baseSaveDir, mangaTitle);

  fs.mkdirSync(chapterDir, { recursive: true });
  await downloadCoverIfNeeded(coverUrl, mangaDir, log);
  if (typeof shouldAbort === 'function' && shouldAbort()) return { ok: false, aborted: true };

  const db = loadOrCreate(mangaDir, mangaTitle, mangaUrl, connector);
  if (!db.record.mangaTitle) {
    db.record.mangaTitle = mangaTitle;
    db.record.mangaUrl = mangaUrl;
    db.record.connector = connector;
    db.save();
  }

  if (db.isChapterComplete(dbChapterTitle, chapterDir)) {
    log('Chapter already complete, skipping.', 'info');
    return { ok: true, skipped: true };
  }

  const imgResult = await fetchChapterImages(chapterUrl);
  if (!imgResult.ok) {
    log(`Lỗi lấy ảnh: ${imgResult.error}`, 'error');
    return { ok: false, error: imgResult.error };
  }

  const pageInfos = imgResult.urls.map((imageUrl, i) => {
    const idx = i + 1;
    const ext = getFileExt(imageUrl);
    const fileName = formatChapterPageFileName(chapterTitle, idx, ext, chapterFolderFormat);
    return { index: idx, imageUrl, filePath: path.join(chapterDir, fileName), fileName };
  });

  const existingChapter = db.hasChapter(dbChapterTitle) ? db.record.chapters[dbChapterTitle] : null;
  if (
    existingChapter &&
    existingChapter.status !== 'completed' &&
    existingChapter.expectedFileCount !== pageInfos.length
  ) {
    db.initChapter(
      dbChapterTitle,
      chapterUrl,
      pageInfos.length,
      pageInfos.map((pi) => ({
        index: pi.index,
        fileName: pi.fileName,
        sourceUrl: pi.imageUrl,
        status: 'pending',
      })),
    );
    log(
      `Đã làm mới danh sách trang (${existingChapter.expectedFileCount} → ${pageInfos.length}).`,
      'info',
    );
  }

  if (!db.hasChapter(dbChapterTitle)) {
    db.initChapter(
      dbChapterTitle,
      chapterUrl,
      pageInfos.length,
      pageInfos.map((pi) => ({
        index: pi.index,
        fileName: pi.fileName,
        sourceUrl: pi.imageUrl,
        status: 'pending',
      })),
    );
  }

  if (db.hasChapter(dbChapterTitle)) {
    const missing = db.getMissingPages(dbChapterTitle, chapterDir);
    if (missing.length === 0) {
      db.markChapterCompleted(dbChapterTitle);
      return { ok: true, skipped: true };
    }
    const missingSet = new Set(missing.map((p) => p.index));
    const filtered = pageInfos.filter((pi) => missingSet.has(pi.index));
    log(`Resuming: ${filtered.length} pages.`, 'info');
    pageInfos.splice(0, pageInfos.length, ...filtered);
  }

  const threads = Math.max(1, Math.min(Number(numberOfThreads) || 3, 5));
  const limit = pLimit(threads);
  const totalPages = pageInfos.length;
  const downloadResults = [];
  const failedPageIndices = [];
  const progress = new Int32Array(new SharedArrayBuffer(4));

  report({ mangaTitle, chapterTitle, chapterUrl, current: 0, total: totalPages });

  await Promise.all(
    pageInfos.map((pi) =>
      limit(async () => {
        if (typeof shouldAbort === 'function' && shouldAbort()) {
          downloadResults.push(false);
          return;
        }
        let success = false;
        for (let attempt = 1; attempt <= 3 && !success; attempt++) {
          if (typeof shouldAbort === 'function' && shouldAbort()) break;
          const dl = await downloadImageToFile(pi.imageUrl, pi.filePath);
          if (dl.ok && fs.existsSync(pi.filePath) && fs.statSync(pi.filePath).size > 0) {
            success = true;
            const n = Atomics.add(progress, 0, 1) + 1;
            log(` [${n}/${totalPages}] ${path.basename(pi.filePath)}`, 'info');
            report({ mangaTitle, chapterTitle, chapterUrl, current: n, total: totalPages });
            db.markPageCompleted(dbChapterTitle, pi.index, fs.statSync(pi.filePath).size);
          }
          if (!success && attempt < 3) await new Promise((r) => setTimeout(r, 500));
        }
        downloadResults.push(success);
        if (!success) {
          db.markPageFailed(dbChapterTitle, pi.index);
          failedPageIndices.push(pi.index);
          log(` FAILED: ${path.basename(pi.filePath)}`, 'error');
        }
      }),
    ),
  );

  if (typeof shouldAbort === 'function' && shouldAbort()) {
    db.markChapterIncomplete(dbChapterTitle);
    return { ok: false, aborted: true };
  }

  const allSuccess = downloadResults.every(Boolean);
  if (allSuccess) {
    db.markChapterCompleted(dbChapterTitle);
    log(`Chapter done: ${totalPages} pages.`, 'success');
  } else {
    db.markChapterIncomplete(dbChapterTitle);
    log('Chapter incomplete.', 'warn');
  }

  return {
    ok: allSuccess,
    successCount: downloadResults.filter(Boolean).length,
    totalPages,
    failedPageIndices: allSuccess ? undefined : [...failedPageIndices].sort((a, b) => a - b),
  };
}

module.exports = { SITE_DOMAIN, LABEL, load, downloadChapter };
