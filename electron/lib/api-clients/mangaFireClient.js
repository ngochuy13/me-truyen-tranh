/**
 * MangaFire API Client — Browser-based DOM Scraping
 *
 * MangaFire requires VRF tokens for all API requests.
 * Rather than reverse-engineering the obfuscated token generation,
 * we load pages in a hidden Electron BrowserWindow and scrape the DOM directly.
 */

const SITE_BASE = 'https://mangafire.to';
const IMG_REFERER = 'https://mangafire.to/';
const PARTITION = 'persist:mangafire';

// ─── URL helpers ──────────────────────────────────────────────────────────────

function extractMangaHid(url) {
  if (!url) return null;
  const s = String(url).trim();
  const newMatch = s.match(/\/title\/([a-z0-9]+)-/i);
  if (newMatch) return newMatch[1];
  const oldMatch = s.match(/\/(?:manga|read)\/[^/]+\.([a-z0-9]+)/i);
  if (oldMatch) return oldMatch[1];
  return null;
}

function extractNumericChapterId(url) {
  if (!url) return null;
  const m = String(url).trim().match(/\/chapter\/(\d+)/);
  return m ? m[1] : null;
}

function inferImageExt(imageUrl) {
  const m = String(imageUrl || '').match(/\.(jpe?g|png|webp|avif|gif)(?:\?|$)/i);
  return m ? m[1].toLowerCase().replace('jpeg', 'jpg') : 'jpg';
}

// ─── Browser helpers ──────────────────────────────────────────────────────────

const wait = (ms) => new Promise((r) => setTimeout(r, ms));

function createWindow() {
  const { BrowserWindow } = require('electron');
  return new BrowserWindow({
    show: false,
    width: 1280,
    height: 800,
    webPreferences: {
      nodeIntegration: false,
      contextIsolation: true,
      partition: PARTITION,
    },
  });
}

// ─── High-level functions (browser-based) ─────────────────────────────────────

async function fetchMangaPage(url, language = 'en') {
  try {
    const hid = extractMangaHid(url);
    if (!hid) {
      return { ok: false, error: `Cannot extract manga ID from URL: ${url}` };
    }

    console.log('[MangaFire] Loading manga via browser, hid:', hid);

    // Normalize URL to new format
    const pageUrl = url.includes('/title/')
      ? url
      : `${SITE_BASE}/manga/${url.split('/manga/').pop() || url.split('/read/').pop() || ''}`;

    const win = createWindow();

    try {
      await win.loadURL(pageUrl);
      await wait(6000);

      const allChapters = [];

      const extractCurrentPageChapters = async () => {
        return win.webContents
          .executeJavaScript(
            `(function() {
              var chs = [];
              document.querySelectorAll('.title-detail__list a[href*="/chapter/"]').forEach(function(a) {
                if (a.href.includes('/title/') && (a.offsetWidth > 0 || a.offsetHeight > 0)) {
                  chs.push({ url: a.href, text: a.textContent.trim() });
                }
              });
              return chs;
            })()`
          )
          .catch(() => []);
      };

      let chaps = await extractCurrentPageChapters();
      allChapters.push(...chaps);
      
      let lastFirstUrl = chaps.length > 0 ? chaps[0].url : null;
      let currentPage = 1;

      // Robust pagination
      while (currentPage < 50) { // Safety limit
        const clickRes = await win.webContents.executeJavaScript(`
          (function() {
            var btns = Array.from(document.querySelectorAll('.npager__num')).filter(b => b.offsetWidth > 0 || b.offsetHeight > 0);
            var nextBtn = btns.find(b => parseInt(b.textContent.trim()) === ${currentPage + 1});
            if (nextBtn) { nextBtn.click(); return { clicked: true, next: ${currentPage + 1} }; }
            
            var anyNext = btns.find(b => parseInt(b.textContent.trim()) > ${currentPage});
            if (anyNext) { anyNext.click(); return { clicked: true, next: parseInt(anyNext.textContent.trim()) }; }
            
            return { clicked: false };
          })()
        `).catch(() => ({ clicked: false }));

        if (!clickRes || !clickRes.clicked) break;
        currentPage = clickRes.next;

        // Wait for chapters list to change in DOM
        let domUpdated = false;
        for (let w = 0; w < 10; w++) {
          await wait(1000);
          const newChaps = await extractCurrentPageChapters();
          if (newChaps.length > 0 && newChaps[0].url !== lastFirstUrl) {
            domUpdated = true;
            allChapters.push(...newChaps);
            lastFirstUrl = newChaps[0].url;
            break;
          }
        }
        
        if (!domUpdated) {
          console.log('[MangaFire] Pagination timeout on page', currentPage);
          break;
        }
      }

      // Extract Title and Cover robustly
      const domData = await win.webContents
        .executeJavaScript(
          `(function() {
            var titleEl = document.querySelector('h1, .title');
            var title = titleEl ? titleEl.textContent.trim().split('\\n')[0] : '';
            
            var cover = '';
            var imgs = Array.from(document.querySelectorAll('img'));
            // Try to find the banner or an image containing mfcdn/static that is NOT a logo
            var coverEl = imgs.find(i => (i.src || '').includes('mfcdn') && !i.className.includes('banner') && !(i.src || '').includes('logo'));
            if (coverEl) cover = coverEl.src;
            if (!cover) {
              var fallback = imgs.find(i => i.alt && i.alt.includes(title));
              if (fallback) cover = fallback.src;
            }
            
            return { title: title, cover: cover };
          })()`
        )
        .catch(() => null);

      if (domData && domData.title) {
        // Deduplicate chapters
        const uniqueChapters = [];
        const seen = new Set();
        for (const ch of allChapters) {
          if (!seen.has(ch.url)) {
            seen.add(ch.url);
            uniqueChapters.push(ch);
          }
        }

        const chapters = uniqueChapters.map((ch) => {
          const numMatch = ch.text.match(/Ch\.\s*([\d.]+)/);
          const chNumber = numMatch ? numMatch[1] : '';
          const chId = ch.url.match(/\/chapter\/(\d+)/)?.[1] || '';
          return {
            url: ch.url,
            title: ch.text.replace(/\n/g, ' ').trim(),
            chapterNumber: chNumber,
            numericChapterId: chId,
          };
        });

        console.log('[MangaFire] Title:', domData.title);
        console.log('[MangaFire] Cover:', domData.cover);
        console.log('[MangaFire] Total chapters:', chapters.length);

        return {
          ok: true,
          manga: {
            title: domData.title,
            coverUrl: domData.cover,
            mangaUrl: url,
            mangaId: hid,
            siteId: 'mangafire',
            sourceLabel: 'MangaFire',
          },
          chapters,
        };
      }

      return { ok: false, error: 'Không thể tải thông tin manga từ MangaFire.' };
    } finally {
      try {
        win.close();
      } catch {}
    }
  } catch (err) {
    console.error('[MangaFire] Error loading manga:', err);
    return { ok: false, error: String(err.message || err) };
  }
}

async function fetchChapterPage(chapterUrl) {
  const numericId = extractNumericChapterId(chapterUrl);
  if (!numericId) {
    throw new Error(`Cannot extract chapter ID from URL: ${chapterUrl}`);
  }

  console.log('[MangaFire] Fetching chapter images via browser, id:', numericId);
  const win = createWindow();

  try {
    const loadPromise = win.loadURL(chapterUrl).catch(() => {});
    await wait(8000);

    const allImages = new Set();
    let stableCount = 0;
    
    // Simulate clicking and scrolling to collect lazy-loaded images.
    for (let i = 0; i < 150; i++) {
      const domImages = await win.webContents
        .executeJavaScript(
          `(function() {
            var imgs = [];
            document.querySelectorAll('img').forEach(function(img) {
              var src = img.src || img.dataset.src || '';
              if (src && !src.includes('logo') && !src.includes('favicon') &&
                  !src.startsWith('data:') && !src.includes('/assets/') &&
                  (src.includes('mfcdn') || src.includes('static') || img.naturalWidth > 200)) {
                imgs.push(src);
              }
            });
            return imgs;
          })()`
        )
        .catch(() => []);
        
      const prevSize = allImages.size;
      domImages.forEach(img => allImages.add(img));
      
      // If we found images and the count hasn't changed for ~6 seconds, we reached the end
      if (allImages.size === prevSize && allImages.size > 0) {
        stableCount++;
        if (stableCount >= 6) break;
      } else {
        stableCount = 0;
      }

      // Click the right side of the screen to go to next page (for "Paged" mode)
      win.webContents.sendInputEvent({ type: 'mouseDown', x: 1000, y: 400, button: 'left', clickCount: 1 });
      win.webContents.sendInputEvent({ type: 'mouseUp', x: 1000, y: 400, button: 'left', clickCount: 1 });
      
      // Scroll down (for "Long Strip" mode)
      win.webContents.executeJavaScript('window.scrollBy(0, window.innerHeight)').catch(()=>{});
      
      await wait(1000);
    }

    if (allImages.size > 0) {
      const images = Array.from(allImages).map((imgUrl) => ({
        imageUrl: imgUrl,
        ext: inferImageExt(imgUrl),
      }));
      console.log('[MangaFire] Got', images.length, 'images from DOM');
      return images;
    }

    throw new Error('No images found in chapter');
  } finally {
    try {
      win.close();
    } catch {}
  }
}

// ─── API Client class ─────────────────────────────────────────────────────────

class MangaFireApiClient {
  async load(url, options = {}) {
    const language = options.mangaFireLanguage || 'en';
    return fetchMangaPage(url, language);
  }

  async fetchChapterImages(chapterUrl) {
    return fetchChapterPage(chapterUrl);
  }
}

// ─── Exports ──────────────────────────────────────────────────────────────────

module.exports = {
  MangaFireApiClient,
  SITE_BASE,
  IMG_REFERER,
  extractMangaHid,
  extractNumericChapterId,
  inferImageExt,
  extractMangaId: extractMangaHid,
  fetchMangaPage,
  fetchChapterPage,
};
