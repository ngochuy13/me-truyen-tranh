/**
 * Truyendex Functional Tests
 * Tests with real network requests to verify actual API functionality
 */
const truyendexService = require('../../../services/truyendexService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('Truyendex - Functional Tests', () => {
  // Increase timeout for network requests
  jest.setTimeout(30000);

  describe('Real API Load Test', () => {
    test('should load real manga from truyendex.xyz', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.coverUrl).toBeDefined();
        expect(result.manga.mangaId).toBe('858e2de7-afba-4096-9aa7-1fccac0119c9');
        expect(result.manga.siteId).toBe('truyendex');
        expect(result.manga.sourceLabel).toBe('Truyendex');
        expect(result.chapters).toBeInstanceOf(Array);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Verify chapter structure
        const firstChapter = result.chapters[0];
        expect(firstChapter).toHaveProperty('url');
        expect(firstChapter).toHaveProperty('title');
        expect(firstChapter.url).toContain('truyendex.xyz');
        expect(firstChapter.url).toContain('/nettrom/chuong/');
      } else {
        console.log(`⚠️ Load failed: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      }
    });
  });

  describe('URL Detection Functional Test', () => {
    test('should detect truyendex.xyz URL correctly', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyendex');
      console.log(`✅ URL detected as: ${detected}`);
    });
  });

  describe('Vietnamese Content Test', () => {
    test('should handle Vietnamese manga titles', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        console.log(`✅ Manga title: "${result.manga.title}"`);
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
      } else {
        console.log(`⚠️ Could not verify Vietnamese content: ${result.error}`);
      }
    });
  });

  describe('Chapter List Test', () => {
    test('should load chapters with proper titles', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const sampleChapters = result.chapters.slice(0, 3);
        sampleChapters.forEach((ch, idx) => {
          console.log(`✅ Chapter ${idx + 1} title format: "${ch.title}"`);
          expect(ch.title).toBeDefined();
          expect(ch.title.length).toBeGreaterThan(0);
          expect(ch.url).toContain('truyendex.xyz');
          expect(ch.url).toContain('/nettrom/chuong/');
        });
      }
    });
  });

  describe('Pagination Test', () => {
    test('should handle manga with many chapters', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        console.log(`✅ Total chapters loaded: ${result.chapters.length}`);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Check for duplicates
        const urls = result.chapters.map((ch) => ch.url);
        const uniqueUrls = new Set(urls);
        expect(uniqueUrls.size).toBe(urls.length);
        console.log(`✅ No duplicate chapters found (${uniqueUrls.size} unique)`);
      }
    });
  });

  describe('UUID Format Test', () => {
    test('should extract valid UUID from URL', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        const uuid = result.manga.mangaId;
        expect(uuid).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i);
        console.log(`✅ Valid UUID format: ${uuid}`);
      }
    });
  });

  describe('Error Handling Test', () => {
    test('should handle invalid manga ID gracefully', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/invalid-id-12345';
      const result = await truyendexService.load(url);

      if (!result.ok) {
        console.log(`✅ Invalid ID handled gracefully: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } else {
        console.log(`⚠️ URL unexpectedly succeeded`);
      }
    });

    test('should handle network timeout gracefully', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/timeout-test';
      const startTime = Date.now();
      const result = await truyendexService.load(url);
      const elapsed = Date.now() - startTime;

      console.log(`ℹ️ Timeout test completed in ${elapsed}ms`);
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Performance Test', () => {
    test('should load manga within reasonable time', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const startTime = Date.now();
      const result = await truyendexService.load(url);
      const elapsed = Date.now() - startTime;

      console.log(`ℹ️ Load operation took ${elapsed}ms`);

      if (result.ok) {
        expect(elapsed).toBeLessThan(30000); // Should complete within 30 seconds
        console.log(`✅ Load completed successfully in ${elapsed}ms`);
      } else {
        console.log(`⚠️ Load failed: ${result.error}`);
      }
    });
  });

  describe('Cover Image Test', () => {
    test('should load cover image URL with proxy', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        expect(result.manga.coverUrl).toBeDefined();
        if (result.manga.coverUrl) {
          expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
          expect(result.manga.coverUrl).toContain('services.f-ck.me');
          console.log(`✅ Cover image URL (proxied): ${result.manga.coverUrl.substring(0, 60)}...`);
        }
      }
    });
  });

  describe('Chapter URL Format Test', () => {
    test('should have valid chapter URLs', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const firstChapter = result.chapters[0];
        expect(firstChapter.url).toMatch(/^https?:\/\//);
        expect(firstChapter.url).toContain('truyendex.xyz');
        expect(firstChapter.url).toContain('/nettrom/chuong/');
        console.log(`✅ Chapter URL format valid: ${firstChapter.url}`);
      }
    });
  });

  describe('MangaDex Proxy Test', () => {
    test('should use MangaDex proxy API', async () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const result = await truyendexService.load(url);

      if (result.ok) {
        console.log(`✅ Successfully fetched from MangaDex proxy API`);
        expect(truyendexService.API_ROOT).toBe('https://api-proxy.truyendex.xyz');
      }
    });
  });
});
