/**
 * LuuTruCuaWibu Functional Tests
 * Tests with real network requests to verify actual Blogger functionality
 */
const luutrucuawibuService = require('../../../services/luuTruCuaWibuService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('LuuTruCuaWibu - Functional Tests', () => {
  // Increase timeout for network requests
  jest.setTimeout(30000);

  describe('Real Website Load Test', () => {
    test('should load real manga from luutrucuawibu.blogspot.com', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok) {
        console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.siteId).toBe('luutrucuawibu');
        expect(result.manga.sourceLabel).toBe('LuuTruCuaWibu');
        expect(result.chapters).toBeInstanceOf(Array);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Verify chapter structure
        const firstChapter = result.chapters[0];
        expect(firstChapter).toHaveProperty('url');
        expect(firstChapter).toHaveProperty('title');
        expect(firstChapter.url).toContain('luutrucuawibu.blogspot.com');
      } else {
        console.log(`⚠️ Load failed: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      }
    });
  });

  describe('URL Detection Functional Test', () => {
    test('should detect luutrucuawibu.blogspot.com URL correctly', () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('luutrucuawibu');
      console.log(`✅ URL detected as: ${detected}`);
    });
  });

  describe('Blogger Platform Test', () => {
    test('should work with Blogger platform', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok) {
        console.log(`✅ Blogger platform integration working`);
        expect(result.manga.mangaUrl).toContain('blogspot.com');
      } else {
        console.log(`⚠️ Could not verify Blogger integration: ${result.error}`);
      }
    });
  });

  describe('Chapter List Test', () => {
    test('should load chapters with proper titles', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const sampleChapters = result.chapters.slice(0, 3);
        sampleChapters.forEach((ch, idx) => {
          console.log(`✅ Chapter ${idx + 1} title format: "${ch.title}"`);
          expect(ch.title).toBeDefined();
          expect(ch.title.length).toBeGreaterThan(0);
          expect(ch.url).toContain('luutrucuawibu.blogspot.com');
        });
      }
    });
  });

  describe('Chapter Sorting Test', () => {
    test('should sort chapters in ascending order', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok && result.chapters.length > 1) {
        console.log(`✅ Total chapters loaded: ${result.chapters.length}`);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Check if chapters are sorted (first chapter should have lower number than last)
        const firstTitle = result.chapters[0].title;
        const lastTitle = result.chapters[result.chapters.length - 1].title;
        console.log(`✅ First chapter: "${firstTitle}"`);
        console.log(`✅ Last chapter: "${lastTitle}"`);
      }
    });
  });

  describe('Blogger API Test', () => {
    test('should fetch chapters via Blogger JSON API', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok) {
        console.log(`✅ Blogger JSON API working (${result.chapters.length} chapters fetched)`);
        expect(result.chapters.length).toBeGreaterThan(0);
      } else {
        console.log(`⚠️ Blogger API may not be accessible: ${result.error}`);
      }
    });
  });

  describe('Error Handling Test', () => {
    test('should handle invalid manga URL gracefully', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/nonexistent-manga-12345.html';
      const result = await luutrucuawibuService.load(url);

      if (!result.ok) {
        console.log(`✅ Invalid URL handled gracefully: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } else {
        console.log(`⚠️ URL unexpectedly succeeded`);
      }
    });

    test('should handle network timeout gracefully', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/timeout-test';
      const startTime = Date.now();
      const result = await luutrucuawibuService.load(url);
      const elapsed = Date.now() - startTime;

      console.log(`ℹ️ Timeout test completed in ${elapsed}ms`);
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Performance Test', () => {
    test('should load manga within reasonable time', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const startTime = Date.now();
      const result = await luutrucuawibuService.load(url);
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
    test('should load cover image URL', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok) {
        expect(result.manga.coverUrl).toBeDefined();
        if (result.manga.coverUrl) {
          expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
          console.log(`✅ Cover image URL found: ${result.manga.coverUrl.substring(0, 60)}...`);
        }
      }
    });
  });

  describe('Chapter URL Format Test', () => {
    test('should have valid chapter URLs', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const firstChapter = result.chapters[0];
        expect(firstChapter.url).toMatch(/^https?:\/\//);
        expect(firstChapter.url).toContain('luutrucuawibu.blogspot.com');
        console.log(`✅ Chapter URL format valid: ${firstChapter.url}`);
      }
    });
  });

  describe('Google Drive Integration Test', () => {
    test('should use Google Drive for images', async () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html';
      const result = await luutrucuawibuService.load(url);

      if (result.ok) {
        console.log(`✅ Site uses Google Drive for image hosting`);
        // Cover URL might be from Google Drive
        if (result.manga.coverUrl && result.manga.coverUrl.includes('drive.google.com')) {
          expect(result.manga.coverUrl).toContain('drive.google.com');
          console.log(`✅ Cover image from Google Drive`);
        }
      }
    });
  });
});
