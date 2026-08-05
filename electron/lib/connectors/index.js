/**
 * Registry connector — tương đương ConnectorFactory + templates/*.java.
 * Thêm site: tạo file trong ./ (vd. mangadex.js), đăng ký vào REGISTRY.
 */
const logger = require('../utils/core/logger');
const { getImageRefererForUrl } = require('../utils/connector/connectorReferer');
const { enrichDownloadChapterResult } = require('../utils/connector/downloadChapterResult');
const cuuTruyen = require('./cuuTruyen');
const truyenQQ = require('./truyenQQ');
const mangadex = require('./mangadex');
const truyendex = require('./truyendex');
const comix = require('./comix');
const antbyw = require('./antbyw');
const foxTruyen = require('./foxTruyen');
const mangaPlus = require('./mangaPlus');
const comicDays = require('./comicDays');
const minotruyen = require('./minotruyen');
const otakusic = require('./otakusic');
const gocTruyenTranh = require('./gocTruyenTranh');
const comicvn = require('./comicvn');
const moetruyen = require('./moetruyen');
const truyenTranhPhapBi = require('./truyenTranhPhapBi');
const dtvebook = require('./dtvebook');
const manhuagui = require('./manhuagui');
const topTruyenTranh = require('./topTruyenTranh');
const cmangax = require('./cmangax');
const netTruyenViet = require('./netTruyenViet');
const netTruyenAr = require('./netTruyenAr');
const luotTruyen = require('./luotTruyen');
const ztruyen = require('./ztruyen');
const comick = require('./comick');
const dilib = require('./dilib');
const luuTruCuaWibu = require('./luuTruCuaWibu');
const oTruyen = require('./oTruyen');
const truyenqqVn = require('./truyenqqVn');
const sakamotodays = require('./sakamotodays');
const chapVn = require('./chapVn');
const mangaball = require('./mangaball');
const mangaFire = require('./mangaFire');
const truyenTuoiTho = require('./truyenTuoiTho');
const pokemonSpecial = require('./pokemonSpecial');
const tuThienBao = require('./tuThienBao');
const baozimh = require('./baozimh');
const kenhSinhVien = require('./kenhSinhVien');
const mangak = require('./mangak');
const mangaVn = require('./mangaVn');
const manhwaTv = require('./manhwaTv');
const rawkuma = require('./rawkuma');
const vnnextStory = require('./vnnextStory');
const zettruyen = require('./zettruyen');
const bluelake = require('./bluelake');
const latebooker = require('./latebooker');
const topTruyenZone2 = require('./topTruyenZone2');
const idotoshi = require('./idotoshi');
const truyenvn = require('./truyenvn');
const webtoon = require('./webtoon');
const mangapill = require('./mangapill');
const suicaodex = require('./suicaodex');
const xbato = require('./xbato');
const hangTruyen = require('./hangTruyen');
const viviComic = require('./viviComic');
const vietMessenger = require('./vietMessenger');
const truyenGiHot = require('./truyenGiHot');
const netTruyenGg = require('./netTruyenGg');
const yurineko = require('./yurineko');
const kingOfShojo = require('./kingOfShojo');
const batcave = require('./batcave');
const happymh = require('./happymh');

// JS Plugin Manager
const JsPluginManager = require('../plugins/JsPluginManager');
const { getDefaultTestUrl } = require('./defaultTestUrls');

/** Connectors that remain functional (URL detection, download) but are not shown in the UI dropdown. */
const HIDDEN_CONNECTOR_IDS = new Set([
  'kenhsinhvien',
  'latebooker',
  'truyendex',
]);

const REGISTRY = {
  [cuuTruyen.id]: cuuTruyen,
  [truyenQQ.id]: truyenQQ,
  [mangadex.id]: mangadex,
  [truyendex.id]: truyendex,
  [comix.id]: comix,
  [antbyw.id]: antbyw,
  [foxTruyen.id]: foxTruyen,
  [mangaPlus.id]: mangaPlus,
  [comicDays.id]: comicDays,
  [minotruyen.id]: minotruyen,
  [otakusic.id]: otakusic,
  [gocTruyenTranh.id]: gocTruyenTranh,
  [comicvn.id]: comicvn,
  [moetruyen.id]: moetruyen,
  [truyenTranhPhapBi.id]: truyenTranhPhapBi,
  [dtvebook.id]: dtvebook,
  [manhuagui.id]: manhuagui,
  [topTruyenTranh.id]: topTruyenTranh,
  [cmangax.id]: cmangax,
  [netTruyenViet.id]: netTruyenViet,
  [netTruyenAr.id]: netTruyenAr,
  [luotTruyen.id]: luotTruyen,
  [ztruyen.id]: ztruyen,
  [comick.id]: comick,
  [dilib.id]: dilib,
  [luuTruCuaWibu.id]: luuTruCuaWibu,
  [oTruyen.id]: oTruyen,
  [truyenqqVn.id]: truyenqqVn,
  [sakamotodays.id]: sakamotodays,
  [chapVn.id]: chapVn,
  [mangaball.id]: mangaball,
  [mangaFire.id]: mangaFire,
  [truyenTuoiTho.id]: truyenTuoiTho,
  [pokemonSpecial.id]: pokemonSpecial,
  [tuThienBao.id]: tuThienBao,
  [baozimh.id]: baozimh,
  [kenhSinhVien.id]: kenhSinhVien,
  [mangak.id]: mangak,
  [mangaVn.id]: mangaVn,
  [manhwaTv.id]: manhwaTv,
  [rawkuma.id]: rawkuma,
  [vnnextStory.id]: vnnextStory,
  [zettruyen.id]: zettruyen,
  [bluelake.id]: bluelake,
  [latebooker.id]: latebooker,
  [topTruyenZone2.id]: topTruyenZone2,
  [idotoshi.id]: idotoshi,
  [truyenvn.id]: truyenvn,
  [webtoon.id]: webtoon,
  [mangapill.id]: mangapill,
  [suicaodex.id]: suicaodex,
  [xbato.id]: xbato,
  [hangTruyen.id]: hangTruyen,
  [viviComic.id]: viviComic,
  [vietMessenger.id]: vietMessenger,
  [truyenGiHot.id]: truyenGiHot,
  [netTruyenGg.id]: netTruyenGg,
  [yurineko.id]: yurineko,
  [kingOfShojo.id]: kingOfShojo,
  [batcave.id]: batcave,
  [happymh.id]: happymh,
};

function get(siteId) {
  if (!siteId) return null;

  // Check built-in connectors first
  const builtIn = REGISTRY[String(siteId)];
  if (builtIn) return builtIn;

  // Check JS plugins
  const plugin = JsPluginManager.getPlugin(siteId);
  if (plugin && plugin.isEnabled) {
    const connector = JsPluginManager._connectors.get(siteId);
    if (connector) return connector;
  }

  return null;
}

function hostMatchesConnector(host, c) {
  if (Array.isArray(c.hostIncludes)) {
    const h = String(host).toLowerCase();
    for (const sub of c.hostIncludes) {
      if (h.includes(String(sub).toLowerCase())) return true;
    }
  }
  const list = [c.domain];
  if (Array.isArray(c.extraDomains)) {
    list.push(...c.extraDomains);
  }
  for (const u of list) {
    try {
      const ch = new URL(u).hostname.toLowerCase();
      if (host === ch || host.endsWith(`.${ch}`)) {
        return true;
      }
    } catch {
      /* */
    }
  }
  return false;
}

/** Tương đương ConnectorFactory.getConnector(url) + HttpUtils.isSameConnectorDomain — khớp host với domain connector. */
function detectSiteIdFromUrl(urlString) {
  let host = '';
  try {
    host = new URL(String(urlString).trim()).hostname.toLowerCase();
  } catch {
    return null;
  }
  if (!host) return null;

  // Check built-in connectors
  for (const c of Object.values(REGISTRY)) {
    if (hostMatchesConnector(host, c)) {
      return c.id;
    }
  }

  // Check JS plugins
  const plugins = JsPluginManager.getInstalledPlugins();
  for (const info of plugins) {
    if (!info.isEnabled) continue;

    const connector = JsPluginManager._connectors.get(info.metadata.id);
    if (connector && connector.supports(`https://${host}/`)) {
      return info.metadata.id;
    }
  }

  return null;
}

/**
 * Ưu tiên nhận diện từ URL (giống AppFrame khi dán link), sau đó mới dùng site đã chọn.
 */
function resolveSiteForLoad(siteId, urlString) {
  const detected = detectSiteIdFromUrl(urlString);
  if (detected) return detected;
  if (siteId && get(siteId)) return String(siteId);
  return null;
}

function resolveSiteForDownload(siteId, payload) {
  const chapterUrl = payload && payload.chapterUrl ? String(payload.chapterUrl) : '';
  const mangaUrl = payload && payload.mangaUrl ? String(payload.mangaUrl) : '';
  const fromChapter = detectSiteIdFromUrl(chapterUrl);
  if (fromChapter) return fromChapter;
  const fromManga = detectSiteIdFromUrl(mangaUrl);
  if (fromManga) return fromManga;
  if (siteId && get(siteId)) return String(siteId);
  return null;
}

/** Built-in site ids that support search in the Latest updates tab (must match renderer fallbacks). */
const LATEST_UPDATES_SEARCH_SITE_IDS = new Set([
  'moetruyen',
  'cuutruyen',
  'mangadex',
  'truyenqq',
  'minotruyen',
  'nettruyenar',
  'foxtruyen',
  'otruyen',
  'toptruyenzone2',
  'zettruyen',
  'xbato',
  'yurineko',
  'batcave',
]);

function connectorSupportsLatestUpdatesSearch(connector) {
  if (!connector || !connector.id) return false;
  if (typeof connector.supportsLatestUpdatesSearch === 'boolean') {
    return connector.supportsLatestUpdatesSearch;
  }
  return LATEST_UPDATES_SEARCH_SITE_IDS.has(String(connector.id));
}

/** Khớp mobile Home + PC tab Mới cập nhật — tối đa số trang hiển thị/phân trang. */
const LATEST_UPDATES_MAX_LISTING_PAGES = 20;

function clampLatestUpdatesListingPage(pageNum) {
  const n = Math.floor(Number(pageNum) || 1);
  return Math.min(LATEST_UPDATES_MAX_LISTING_PAGES, Math.max(1, n));
}

function clampLatestUpdatesListingTotalPages(totalPages) {
  const n = Math.floor(Number(totalPages) || 1);
  return Math.min(LATEST_UPDATES_MAX_LISTING_PAGES, Math.max(1, n));
}

function listConnectors() {
  const builtInConnectors = Object.values(REGISTRY)
    .filter((c) => !HIDDEN_CONNECTOR_IDS.has(c.id))
    .map((c) => {
      const supportsLatestUpdates = typeof c.fetchLatestUpdates === 'function';
      return {
        id: c.id,
        label: c.label,
        domain: c.domain,
        icon: c.icon || null,
        imageReferer: c.imageReferer || null,
        supportsApiFetch: Boolean(c.supportsApiFetch),
        requiresCookie: Boolean(c.requiresCookie),
        requiresAuthToken: Boolean(c.requiresAuthToken),
        requiresVpn: Boolean(c.requiresVpn),
        suggestsVpn: Boolean(c.suggestsVpn),
        hasLockedChapters: Boolean(c.hasLockedChapters),
        hostIncludes: Array.isArray(c.hostIncludes) ? [...c.hostIncludes] : [],
        supportsLatestUpdates,
        supportsLatestUpdatesSearch:
          supportsLatestUpdates && LATEST_UPDATES_SEARCH_SITE_IDS.has(c.id),
        supportsBulkScan: Boolean(c.supportsBulkScan),
        isJsPlugin: false,
      };
    });

  const builtInSiteIds = new Set(Object.keys(REGISTRY));

  // Omit JS plugins whose id collides with a built-in connector (same id → duplicate dropdown rows + broken select UI)
  const jsPlugins = JsPluginManager.getInstalledPlugins()
    .filter((info) => !builtInSiteIds.has(String(info.metadata.id || '')))
    .map((info) => {
      const connector = JsPluginManager._connectors.get(info.metadata.id);
      const pluginObj = connector && connector.plugin ? connector.plugin : null;
      const supportsLatestUpdates = Boolean(
        info.isEnabled && pluginObj && typeof pluginObj.fetchLatestUpdates === 'function',
      );
      const supportsSearch = Boolean(
        info.isEnabled && pluginObj && typeof pluginObj.searchManga === 'function',
      );
      return {
        id: info.metadata.id,
        label: info.metadata.name,
        domain: info.metadata.baseUrl,
        icon: info.metadata.icon || null,
        imageReferer: info.metadata.baseUrl,
        supportsApiFetch: false,
        requiresCookie: false,
        requiresAuthToken: false,
        requiresVpn: false,
        suggestsVpn: false,
        hasLockedChapters: false,
        supportsLatestUpdates,
        supportsLatestUpdatesSearch: supportsLatestUpdates && supportsSearch,
        supportsBulkScan: false,
        isJsPlugin: true,
        isEnabled: info.isEnabled,
        autoDisabled: info.autoDisabled,
      };
    });

  return [...builtInConnectors, ...jsPlugins]
    .sort((a, b) =>
      String(a.label).localeCompare(String(b.label), undefined, { sensitivity: 'base' }),
    );
}

async function load(siteId, url, options = {}) {
  const resolved = resolveSiteForLoad(siteId, url);
  const c = get(resolved);
  if (!c) {
    return {
      ok: false,
      error:
        'Không nhận diện được site từ URL — chọn Site trong danh sách hoặc dán URL đúng domain (vd. nettrom.com, hetcuutruyen.net, cuutruyen.net, truyenqqko.com).',
    };
  }
  return c.load(url, options);
}

async function downloadChapter(siteId, payload) {
  const resolved = resolveSiteForDownload(siteId, payload);
  const c = get(resolved);
  if (!c) {
    return { ok: false, error: 'Unsupported site' };
  }
  const raw = await c.downloadChapter(payload);
  return enrichDownloadChapterResult(raw);
}

/**
 * @param {string} siteId
 * @param {object} [options] — forwarded to site listing (maxPages, onProgress, …)
 */
async function fetchBulkScan(siteId, options = {}) {
  const id = String(siteId || '').trim();
  const c = get(id);
  if (!c || !c.supportsBulkScan) {
    return {
      ok: false,
      siteId: id || undefined,
      pagesFetched: 0,
      totalPagesDetected: 1,
      items: [],
      error: `Bulk scan is not supported for site: ${id || '(empty)'}`,
    };
  }
  if (id === 'comicvn' && typeof c.fetchMoiNhatListing === 'function') {
    return c.fetchMoiNhatListing(options || {});
  }
  if (typeof c.fetchBulkScanListing === 'function') {
    return c.fetchBulkScanListing(options || {});
  }
  return {
    ok: false,
    siteId: id,
    pagesFetched: 0,
    totalPagesDetected: 1,
    items: [],
    error: `Bulk scan listing missing for site: ${id}`,
  };
}

/**
 * @param {string[]} siteIds
 * @param {object} [options]  forwarded to connector.fetchLatestUpdates (e.g. page, userAgent, cookie, latestUpdatesSearch for MoeTruyen)
 * @returns {Promise<{ ok: boolean, results: object[], error?: string }>}
 */
async function fetchLatestUpdates(siteIds, options = {}) {
  const ids = (Array.isArray(siteIds) ? siteIds : [])
    .map((x) => String(x || '').trim())
    .filter(Boolean);
  if (!ids.length) {
    return { ok: false, error: 'Chưa chọn site.', results: [] };
  }
  const { getCookieForSite, ...restOpts } = options || {};
  const page = clampLatestUpdatesListingPage(restOpts.page);

  async function fetchOneSite(siteId) {
    const c = get(siteId);
    if (!c || typeof c.fetchLatestUpdates !== 'function') {
      return {
        ok: false,
        siteId,
        error: 'Site không hỗ trợ danh sách mới cập nhật.',
        items: [],
        page: 1,
        totalPages: 1,
      };
    }
    const callOpts =
      typeof getCookieForSite === 'function' && c.requiresCookie
        ? { ...restOpts, page, cookie: String(getCookieForSite(siteId) || '') }
        : { ...restOpts, page };
    try {
      const r = await c.fetchLatestUpdates(callOpts);
      if (!r || r.ok !== true) {
        return {
          ok: false,
          siteId,
          error: String(r?.error || 'Không tải được danh sách.'),
          items: [],
          page,
          totalPages: 1,
        };
      }
      return {
        ok: true,
        siteId,
        items: Array.isArray(r.items) ? r.items : [],
        page: clampLatestUpdatesListingPage(typeof r.page === 'number' ? r.page : page),
        totalPages: clampLatestUpdatesListingTotalPages(
          typeof r.totalPages === 'number' && r.totalPages >= 1 ? r.totalPages : 1,
        ),
      };
    } catch (e) {
      return {
        ok: false,
        siteId,
        error: String(e?.message || e),
        items: [],
        page,
        totalPages: 1,
      };
    }
  }

  const results = await Promise.all(ids.map((siteId) => fetchOneSite(siteId)));
  return { ok: true, results };
}

/**
 * JsPluginManager hooks — built-in REGISTRY is static; JS plugins live in JsPluginManager._connectors.
 * These must exist so disable/delete does not throw when the manager calls into the registry.
 */
function registerJsPlugin(_connector) {
  // Intentionally empty: plugin connectors are resolved via JsPluginManager + get().
}

function unregisterJsPlugin(_pluginId) {
  // Intentionally empty: disposal runs in JsPluginManager.disablePlugin / deletePlugin.
}

/**
 * Deep test connector — 3-step pipeline verification:
 *   ① Listing   — fetchLatestUpdates or homepage GET
 *   ② Chapters  — load() a manga page → verify chapters exist
 *   ③ Download  — downloadChapter() to temp dir, abort after 1 image
 *
 * Each step is timed individually. Steps run sequentially; later steps
 * are skipped if an earlier step fails.
 *
 * @param {string} siteId
 * @param {string} [activeDomain]
 * @returns {Promise<{ok: boolean, durationMs: number, error?: string, steps: object}>}
 */
async function testConnector(siteId, activeDomain, onProgress) {
  const c = get(siteId);
  if (!c) {
    return { ok: false, error: `Connector "${siteId}" không tồn tại.`, steps: {} };
  }

  const os = require('os');
  const fs = require('fs');
  const path = require('path');
  const cookieManager = require('../utils/storage/cookieManager');
  const { fetchHtml } = require('../utils/connector/htmlConnectorUtils');

  const cookie = c.requiresCookie ? cookieManager.getEffectiveCookie(c.id) : '';
  const token = c.requiresAuthToken ? cookieManager.getAuthToken(c.id) : '';

  const totalStart = Date.now();
  const steps = {};

  // ── Helper: run a promise with timeout ──
  function withTimeout(promise, ms, label) {
    return Promise.race([
      promise,
      new Promise((_, reject) => setTimeout(() => reject(new Error(`Timeout ${ms / 1000}s (${label})`)), ms)),
    ]);
  }

  // ── Helper: enhance error with VPN / Cookie hints ──
  function enhanceError(errMsg) {
    const isNetworkTimeout = /timeout|failed|network|connrefused/i.test(errMsg);
    const isAuthError = /403|401|cookie|permission/i.test(errMsg);
    if (isNetworkTimeout && c.requiresVpn) {
      return `${errMsg}. Gợi ý: Có thể cần bật VPN/1.1.1.1 để kết nối.`;
    }
    if (isNetworkTimeout && c.suggestsVpn) {
      return `${errMsg}. Gợi ý: Có thể cần bật VPN/1.1.1.1 (trang web có thể bị chặn bởi một số nhà mạng).`;
    }
    if (isAuthError && c.requiresCookie) {
      return `${errMsg}. Gợi ý: Cookie đã hết hạn hoặc chưa cấu hình.`;
    }
    if (isAuthError && c.requiresAuthToken) {
      return `${errMsg}. Gợi ý: Token xác thực đã hết hạn hoặc chưa cấu hình.`;
    }
    return errMsg;
  }

  // ════════════════════════════════════════════════════════════════════
  // 0. Custom testConnection — if connector provides its own, use it
  //    and skip the 3-step deep test entirely.
  // ════════════════════════════════════════════════════════════════════
  // ════════════════════════════════════════════════════════════════════
  // 0. Custom testConnection — if connector provides its own, use it
  //    and skip the 3-step deep test entirely.
  // ════════════════════════════════════════════════════════════════════
  if (typeof c.testConnection === 'function') {
    try {
      const res = await withTimeout(c.testConnection(activeDomain), 15000, 'testConnection');
      const durationMs = Date.now() - totalStart;
      if (res && res.ok) {
        logger.info(`[TestConnector:${siteId}] Kiểm tra tuỳ chỉnh (testConnection) thành công (${durationMs}ms)`);
        if (onProgress) onProgress('custom', 'success', durationMs);
        return { ok: true, durationMs, steps: { custom: { ok: true, durationMs } }, testDetails: {} };
      }
      const err = enhanceError(res?.error || 'Không kiểm tra được kết nối.');
      logger.error(`[TestConnector:${siteId}] Bước [Custom/testConnection] thất bại: ${err}`, {
        siteId,
        domain: activeDomain || c.domain,
        error: res?.error || 'Không kiểm tra được kết nối.',
      });
      if (onProgress) onProgress('custom', 'failed', durationMs);
      return { ok: false, error: err, durationMs, steps: { custom: { ok: false, error: err, durationMs } }, testDetails: {} };
    } catch (err) {
      const durationMs = Date.now() - totalStart;
      const errMsg = enhanceError(err.message || String(err));
      logger.error(`[TestConnector:${siteId}] Bước [Custom/testConnection] thất bại ngoại lệ: ${errMsg}`, {
        siteId,
        domain: activeDomain || c.domain,
        error: errMsg,
        stack: err?.stack || '',
      });
      if (onProgress) onProgress('custom', 'failed', durationMs);
      return { ok: false, error: errMsg, durationMs, steps: { custom: { ok: false, error: errMsg, durationMs } }, testDetails: {} };
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP ① — Listing test (fetchLatestUpdates or fetchHtml fallback)
  // ════════════════════════════════════════════════════════════════════
  let listingItems = [];
  {
    const stepStart = Date.now();
    let stepOk = false;
    let stepError = '';

    try {
      if (typeof c.fetchLatestUpdates === 'function') {
        const options = { page: 1, cookie };
        if (token) options.authToken = token;
        const res = await withTimeout(c.fetchLatestUpdates(options), 15000, 'listing');
        if (res && res.ok === true) {
          stepOk = true;
          if (Array.isArray(res.items)) listingItems = res.items;
        } else {
          stepError = res?.error || 'Không tải được danh sách mới cập nhật.';
        }
      }
    } catch (err) {
      stepError = err.message || String(err);
      if (err.stack) {
        logger.error(`[TestConnector:${siteId}] Lỗi ngoại lệ khi tải danh sách: ${err.message}`, {
          siteId,
          error: err.message,
          stack: err.stack,
        });
      }
    }

    // Fallback: GET domain
    if (!stepOk) {
      try {
        const domain = activeDomain || c.domain || (c.plugin?.metadata?.baseUrl);
        if (domain) {
          const res = await withTimeout(
            fetchHtml(domain, { cookie, referer: domain, timeout: 10000 }),
            10000,
            'homepage',
          );
          if (res.ok) {
            stepOk = true;
            stepError = '';
          } else {
            stepError = stepError ? `${stepError} (Fallback: ${res.error})` : res.error;
          }
        } else {
          stepError = stepError || 'Không xác định được tên miền.';
        }
      } catch (err) {
        const msg = err.message || String(err);
        stepError = stepError ? `${stepError} (Fallback: ${msg})` : msg;
      }
    }

    steps.listing = {
      ok: stepOk,
      durationMs: Date.now() - stepStart,
      ...(stepError ? { error: stepError } : {}),
    };

    if (stepOk) {
      if (onProgress) onProgress('listing', 'success', steps.listing.durationMs);
      logger.info(`[TestConnector:${siteId}] ① Kết nối thành công (${listingItems.length} truyện trong danh sách)`);
    } else {
      if (onProgress) onProgress('listing', 'failed', steps.listing.durationMs);
      logger.error(`[TestConnector:${siteId}] Bước [① Kết nối/Listing] thất bại: ${stepError}`, {
        siteId,
        domain: activeDomain || c.domain,
        error: stepError,
      });
    }
  }

  // Pick a candidate manga URL early so testDetails always has mangaUrl even if step 1 fails
  const defaultTestUrl = getDefaultTestUrl(siteId, activeDomain || c.domain) || c.testMangaUrl || '';
  const candidateUrl =
    defaultTestUrl ||
    (listingItems.length > 0 && listingItems[0].mangaUrl) ||
    activeDomain ||
    c.domain ||
    '';

  // If listing failed, stop early ONLY IF it's a real listing failure or we have no test URL
  const isFallbackListing = typeof c.fetchLatestUpdates !== 'function';
  if (!steps.listing.ok && (!isFallbackListing || !defaultTestUrl)) {
    const durationMs = Date.now() - totalStart;
    return {
      ok: false,
      error: enhanceError(steps.listing.error),
      durationMs,
      steps,
      testDetails: {
        mangaTitle: '',
        mangaUrl: candidateUrl || '',
        coverUrl: '',
        chapterTitle: '',
        chapterUrl: '',
        chapterCount: 0,
      },
    };
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP ② — Chapter fetch (load a manga → verify chapters exist)
  // ════════════════════════════════════════════════════════════════════
  let chapters = [];
  let mangaUrl = '';
  let mangaTitle = '';
  let coverUrl = '';
  {
    const stepStart = Date.now();
    let stepOk = false;
    let stepError = '';
    let chapterCount = 0;

    const candidateUrls = Array.from(new Set([
      defaultTestUrl,
      ...(listingItems.slice(0, 3).map((it) => it.mangaUrl).filter(Boolean)),
      candidateUrl,
      activeDomain,
      c.domain,
    ].filter(Boolean)));

    if (candidateUrls.length === 0) {
      stepError = 'Không có URL truyện để kiểm tra.';
    } else {
      let primaryError = '';
      let attemptIndex = 0;
      for (const url of candidateUrls.slice(0, 3)) {
        try {
          const loadRes = await withTimeout(c.load(url, { cookie }), 15000, 'chapters');
          if (loadRes && loadRes.ok === true) {
            chapters = Array.isArray(loadRes.chapters) ? loadRes.chapters : [];
            chapterCount = chapters.length;
            mangaUrl = loadRes.manga?.mangaUrl || url;
            mangaTitle = loadRes.manga?.title || 'Test';
            coverUrl = loadRes.manga?.coverUrl || '';
            if (chapterCount > 0) {
              stepOk = true;
              stepError = '';
              break;
            } else {
              if (attemptIndex === 0) primaryError = 'Tải trang truyện thành công nhưng không có chương nào.';
            }
          } else {
            if (attemptIndex === 0) primaryError = loadRes?.error || 'Không tải được trang truyện.';
          }
        } catch (err) {
          if (attemptIndex === 0) primaryError = err.message || String(err);
          if (err.stack) {
            logger.error(`[TestConnector:${siteId}] Lỗi ngoại lệ c.load(${url}): ${err.message}`, {
              siteId,
              mangaUrl: url,
              error: err.message,
              stack: err.stack,
            });
          }
        }
        attemptIndex++;
      }
      if (!stepOk) {
        stepError = primaryError || 'Không tải được chương truyện nào.';
        mangaUrl = mangaUrl || candidateUrls[0] || '';
      }
    }

    steps.chapters = {
      ok: stepOk,
      durationMs: Date.now() - stepStart,
      chapterCount,
      mangaTitle: mangaTitle || '',
      mangaUrl: mangaUrl || candidateUrl || '',
      coverUrl: coverUrl || '',
      ...(stepError ? { error: stepError } : {}),
    };

    if (stepOk) {
      if (onProgress) onProgress('chapters', 'success', steps.chapters.durationMs);
      if (isFallbackListing && !steps.listing.ok) {
        steps.listing.ok = true;
        delete steps.listing.error;
        if (onProgress) onProgress('listing', 'success', steps.listing.durationMs);
        logger.info(`[TestConnector:${siteId}] ① (Fallback) Bỏ qua lỗi timeout/kết nối trang chủ vì phân tích truyện thành công`);
      }
      logger.info(`[TestConnector:${siteId}] ② Phân tích truyện "${mangaTitle}" thành công (${chapterCount} chương) — ${mangaUrl || candidateUrl}`);
    } else {
      if (onProgress) onProgress('chapters', 'failed', steps.chapters.durationMs);
      logger.error(`[TestConnector:${siteId}] Bước [② Chương/Chapters] thất bại: ${stepError}`, {
        siteId,
        mangaUrl: candidateUrl,
        error: stepError,
      });
    }
  }

  // If chapters failed, still report overall as partially ok (listing worked)
  if (!steps.chapters.ok) {
    const durationMs = Date.now() - totalStart;
    return {
      ok: false,
      error: enhanceError(steps.chapters.error),
      durationMs,
      steps,
      testDetails: {
        mangaTitle: mangaTitle || '',
        mangaUrl: mangaUrl || candidateUrl || '',
        coverUrl: coverUrl || '',
        chapterTitle: '',
        chapterUrl: '',
        chapterCount: chapters.length || 0,
      },
    };
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP ③ — Image download (downloadChapter to temp dir, abort after 1 image)
  // ════════════════════════════════════════════════════════════════════
  let testChapter = null;
  {
    const stepStart = Date.now();
    let stepOk = false;
    let stepError = '';
    let fileSize = 0;

    // For sites where latest chapters are locked/VIP (comicdays, manhwatv), pick Chapter 1 (chapters[0])
    // For other sites, pick the last chapter (typically smallest / most recent) that isn't locked/paid
    if (siteId === 'comicdays' || siteId === 'manhwatv') {
      testChapter = chapters[0];
    } else {
      const freeChapters = chapters.filter(c => !/\[(有料|VIP|Paid|Lock)\]/i.test(c.title || ''));
      const pool = freeChapters.length > 0 ? freeChapters : chapters;
      testChapter = pool[pool.length - 1];
    }
    const tmpDir = path.join(os.tmpdir(), `manga-test-${siteId}-${Date.now()}`);

    try {
      if (siteId === 'dtvebook') {
        stepOk = true;
        fileSize = 0;
      } else {
        let downloadedOneImage = false;

      const payload = {
        mangaTitle: mangaTitle || 'Test',
        mangaUrl: mangaUrl || '',
        chapterUrl: testChapter.url,
        chapterTitle: testChapter.title || 'Test Chapter',
        baseSaveDir: tmpDir,
        numberOfThreads: 1,
        coverUrl: '',  // Skip cover download for test
        onProgress: (p) => {
          // Abort after first successful image
          if (p && p.current >= 1) {
            downloadedOneImage = true;
          }
        },
        shouldAbort: () => downloadedOneImage,
      };

      const dlRes = await withTimeout(
        c.downloadChapter(payload),
        20000,
        'download',
      );

      // Success if at least 1 image downloaded (aborted is expected after 1 image)
      if (dlRes && (dlRes.ok === true || dlRes.aborted === true)) {
        // Verify a file was actually written
        const mangaDirPath = path.join(tmpDir, mangaTitle || 'Test');
        if (fs.existsSync(mangaDirPath)) {
          const findFirstFile = (dir) => {
            try {
              const entries = fs.readdirSync(dir, { withFileTypes: true });
              for (const e of entries) {
                const full = path.join(dir, e.name);
                if (e.isFile() && !e.name.endsWith('.json')) {
                  try { fileSize = fs.statSync(full).size; } catch { /* */ }
                  return fileSize > 0;
                }
                if (e.isDirectory()) {
                  const found = findFirstFile(full);
                  if (found) return true;
                }
              }
            } catch { /* */ }
            return false;
          };
          stepOk = findFirstFile(mangaDirPath);
          if (!stepOk) {
            stepError = 'Download chạy nhưng không có file ảnh nào được ghi.';
          }
        } else {
          // downloadChapter may have created dirs differently
          stepOk = downloadedOneImage;
          if (!stepOk) {
            stepError = 'Download chạy nhưng không tải được ảnh nào.';
          }
        }
      } else {
        stepError = dlRes?.error || 'Download thất bại.';
      }
      } // end else for siteId !== 'dtvebook'
    } catch (err) {
      stepError = err.message || String(err);
      if (err.stack) {
        logger.error(`[TestConnector:${siteId}] Lỗi ngoại lệ khi tải ảnh chương "${testChapter?.title}": ${err.message}`, {
          siteId,
          chapterUrl: testChapter?.url,
          error: err.message,
          stack: err.stack,
        });
      }
    } finally {
      // Cleanup temp directory
      try {
        fs.rmSync(tmpDir, { recursive: true, force: true });
      } catch { /* ignore cleanup errors */ }
    }

    steps.download = {
      ok: stepOk,
      durationMs: Date.now() - stepStart,
      mangaTitle: mangaTitle || '',
      mangaUrl: mangaUrl || candidateUrl || '',
      chapterTitle: testChapter?.title || '',
      chapterUrl: testChapter?.url || '',
      ...(fileSize > 0 ? { fileSize } : {}),
      ...(stepError ? { error: stepError } : {}),
    };

    if (stepOk) {
      if (onProgress) onProgress('download', 'success', steps.download.durationMs);
      if (siteId === 'dtvebook') {
        logger.info(`[TestConnector:${siteId}] ③ Bỏ qua bước tải ảnh chương "${testChapter?.title}" (DTV Ebook tải nguyên bộ qua Drive/Mediafire) — ${testChapter?.url}`);
      } else {
        logger.info(`[TestConnector:${siteId}] ③ Tải thử ảnh chương "${testChapter?.title}" thành công (${fileSize} bytes) — ${testChapter?.url}`);
      }
    } else {
      if (onProgress) onProgress('download', 'failed', steps.download.durationMs);
      logger.error(`[TestConnector:${siteId}] Bước [③ Tải ảnh/Download] thất bại: ${stepError}`, {
        siteId,
        mangaTitle,
        mangaUrl,
        chapterTitle: testChapter?.title,
        chapterUrl: testChapter?.url,
        error: stepError,
      });
    }
  }

  const durationMs = Date.now() - totalStart;
  const allOk = steps.listing.ok && steps.chapters.ok && steps.download.ok;

  const testDetails = {
    mangaTitle: mangaTitle || '',
    mangaUrl: mangaUrl || candidateUrl || '',
    coverUrl: coverUrl || '',
    chapterTitle: testChapter?.title || '',
    chapterUrl: testChapter?.url || '',
    chapterCount: chapters.length || 0,
  };

  if (allOk) {
    return { ok: true, durationMs, steps, testDetails };
  }

  // Find the first failing step's error
  const firstError = steps.download.error || steps.chapters.error || steps.listing.error || 'Kiểm tra thất bại.';
  return { ok: false, error: enhanceError(firstError), durationMs, steps, testDetails };
}

module.exports = {
  get,
  listConnectors,
  detectSiteIdFromUrl,
  resolveSiteForLoad,
  load,
  downloadChapter,
  fetchLatestUpdates,
  fetchBulkScan,
  connectorSupportsLatestUpdatesSearch,
  LATEST_UPDATES_SEARCH_SITE_IDS,
  LATEST_UPDATES_MAX_LISTING_PAGES,
  clampLatestUpdatesListingPage,
  clampLatestUpdatesListingTotalPages,
  getImageRefererForUrl,
  registerJsPlugin,
  unregisterJsPlugin,
  testConnector,
};
