/**
 * Truyendex API Client for ApiConnectorService
 * Truyendex uses a proxy to MangaDex API at api-proxy.truyendex.xyz
 */

const API_ROOT = 'https://api-proxy.truyendex.xyz';
const API_PREFIX = `${API_ROOT}/mangadex`;
const SITE_DOMAIN = 'https://truyendex.xyz/';
const FEED_LIMIT = 100;

function extractMangaId(urlString) {
  const sanitized = String(urlString || '')
    .split('?')[0]
    .replace(/\/+$/, '');
  const parts = sanitized.split('/').filter(Boolean);
  return parts.length ? parts[parts.length - 1] : '';
}

function extractChapterId(urlString) {
  return extractMangaId(urlString);
}

async function fetchJson(url) {
  const res = await fetch(url, {
    headers: {
      Accept: 'application/json',
      'User-Agent': 'manga-downloader/1.0',
    },
  });
  if (!res.ok) return { ok: false, error: `HTTP ${res.status}` };
  try {
    const data = await res.json();
    return { ok: true, data };
  } catch {
    return { ok: false, error: 'Invalid JSON' };
  }
}

function getJsonString(obj, key) {
  if (!obj || obj[key] == null) return '';
  return typeof obj[key] === 'string' ? obj[key] : String(obj[key]);
}

function extractVietnameseTitle(attributes) {
  const alt = attributes.altTitles;
  if (!Array.isArray(alt)) return '';
  for (const altObj of alt) {
    if (altObj && altObj.vi) return String(altObj.vi);
  }
  return '';
}

function extractPrimaryTitle(attributes) {
  const titleObj = attributes.title;
  if (!titleObj || typeof titleObj !== 'object') return '';
  const keys = Object.keys(titleObj);
  if (!keys.length) return '';
  return String(titleObj[keys[0]]);
}

function extractCoverUrl(data) {
  const mangaId = data.id;
  const rels = data.relationships;
  if (!Array.isArray(rels)) return '';
  for (const rel of rels) {
    if (rel.type === 'cover_art' && rel.attributes && rel.attributes.fileName) {
      const fn = rel.attributes.fileName;
      const originalUrl = `https://mangadex.org/covers/${mangaId}/${fn}.512.jpg`;
      const encoded = Buffer.from(originalUrl, 'utf8').toString('base64');
      return `https://services.f-ck.me/v1/image/${encoded}`;
    }
  }
  return '';
}

function buildChapterTitle(volume, chapterNumber, rawTitle) {
  const { formatChapterTitle } = require('../utils/core/mangaUtils');
  let s = chapterNumber ? `Chapter ${chapterNumber}` : 'Chapter';
  if (rawTitle) s += ` ${rawTitle}`;
  if (volume) s += ` (Vol ${volume})`;
  return formatChapterTitle(s.trim());
}

function getFileExtFromUrl(imageUrl) {
  const noQuery = String(imageUrl).split('?')[0];
  const seg = noQuery.split('/').pop() || '';
  const dot = seg.lastIndexOf('.');
  if (dot <= 0) return '';
  return seg.slice(dot + 1).toLowerCase();
}

async function fetchManga(url) {
  const mangaId = extractMangaId(url);
  if (!mangaId) {
    return { ok: false, error: 'Không lấy được ID truyện từ URL.' };
  }
  const apiUrl = `${API_PREFIX}/manga/${mangaId}?includes[]=cover_art&includes[]=author&includes[]=artist`;
  const resp = await fetchJson(apiUrl);
  if (!resp.ok || !resp.data) {
    return { ok: false, error: resp.error || 'API truyện lỗi.' };
  }
  const data = resp.data.data;
  if (!data) return { ok: false, error: 'Không có data truyện.' };
  const attributes = data.attributes || {};
  let title = extractVietnameseTitle(attributes);
  if (!title) title = extractPrimaryTitle(attributes);
  const coverUrl = extractCoverUrl(data);
  return {
    ok: true,
    manga: {
      title,
      coverUrl,
      mangaUrl: url,
      mangaId,
      siteId: 'truyendex',
      sourceLabel: 'Truyendex',
    },
  };
}

async function fetchChapters(url) {
  const mangaId = extractMangaId(url);
  if (!mangaId) {
    return { ok: false, error: 'Không lấy được ID truyện.', chapters: [] };
  }
  const chapters = [];
  let offset = 0;
  let total = Infinity;

  while (offset < total) {
    const apiUrl =
      `${API_PREFIX}/manga/${mangaId}/feed` +
      `?offset=${offset}` +
      '&translatedLanguage[]=vi' +
      '&includes[]=scanlation_group&includes[]=user' +
      '&order[volume]=desc&order[chapter]=desc' +
      '&contentRating[]=erotica&contentRating[]=pornographic&contentRating[]=safe&contentRating[]=suggestive' +
      `&limit=${FEED_LIMIT}`;

    const resp = await fetchJson(apiUrl);
    if (!resp.ok || !resp.data) break;
    const root = resp.data;
    total = typeof root.total === 'number' ? root.total : 0;
    const data = root.data;
    if (!Array.isArray(data) || data.length === 0) break;

    for (const obj of data) {
      const chapterId = obj.id;
      const attributes = obj.attributes || {};
      const chapterNumber = attributes.chapter != null ? String(attributes.chapter) : '';
      const volume = attributes.volume != null ? String(attributes.volume) : '';
      const title = attributes.title != null ? String(attributes.title) : '';
      const displayTitle = buildChapterTitle(volume, chapterNumber, title);
      const chapterUrl = new URL(`/nettrom/chuong/${chapterId}`, SITE_DOMAIN).href;
      if (!chapters.some((c) => c.url === chapterUrl)) {
        chapters.push({ url: chapterUrl, title: displayTitle });
      }
    }
    offset += data.length;
    if (offset >= total) break;
  }

  return { ok: true, chapters };
}

/**
 * Truyendex API Client
 * Implements the interface required by ApiConnectorService
 */
class TruyendexApiClient {
  /**
   * Load manga information and chapters
   * @param {string} url - Manga URL
   * @param {object} options - Options (unused for Truyendex, always uses Vietnamese)
   * @returns {Promise<{ok: boolean, manga?: object, chapters?: array, error?: string}>}
   */
  async load(url, options = {}) {
    const trimmed = String(url || '').trim();
    if (!trimmed) return { ok: false, error: 'URL trống.' };
    
    const m = await fetchManga(trimmed);
    if (!m.ok) return m;
    const ch = await fetchChapters(trimmed);
    return {
      ok: true,
      manga: m.manga,
      chapters: ch.chapters || [],
    };
  }

  /**
   * Fetch chapter images using Truyendex at-home proxy API
   * @param {string} chapterUrl - Chapter URL
   * @returns {Promise<Array<{imageUrl: string, ext: string}>>}
   */
  async fetchChapterImages(chapterUrl) {
    const chapterId = extractChapterId(chapterUrl);
    if (!chapterId) {
      throw new Error('Không lấy được chapter ID từ URL.');
    }

    const atHomeUrl = `${API_PREFIX}/at-home/server/${chapterId}?forcePort443=false`;
    const atResp = await fetchJson(atHomeUrl);
    if (!atResp.ok || !atResp.data) {
      throw new Error(`At-home API lỗi: ${atResp.error || 'unknown'}`);
    }
    
    const root = atResp.data;
    const chapter = root.chapter;
    const baseUrl = root.baseUrl;
    if (!chapter || !baseUrl || !chapter.hash) {
      throw new Error('Phản hồi at-home không hợp lệ.');
    }

    let dataArray = chapter.data;
    if (!Array.isArray(dataArray) || dataArray.length === 0) {
      dataArray = chapter.dataSaver;
    }
    if (!Array.isArray(dataArray) || dataArray.length === 0) {
      throw new Error('Không có danh sách ảnh.');
    }

    const hash = chapter.hash;
    
    return dataArray.map((fileName) => {
      const imageUrl = `${baseUrl}/data/${hash}/${fileName}`;
      const ext = getFileExtFromUrl(imageUrl) || 'jpg';
      return { imageUrl, ext };
    });
  }
}

module.exports = {
  TruyendexApiClient,
  API_ROOT,
  API_PREFIX,
  SITE_DOMAIN,
  extractMangaId,
  extractChapterId,
  fetchManga,
  fetchChapters,
};
