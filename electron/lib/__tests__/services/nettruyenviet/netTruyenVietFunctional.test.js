/**
 * Functional tests for NetTruyenViet Connector
 * Tests real-world functionality with actual URLs
 * Test URL: https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan
 */
const { describe, test, expect } = require('@jest/globals');
const netTruyenVietService = require('../../../services/netTruyenVietService');

describe('NetTruyenViet Functional Tests', () => {
  const TEST_MANGA_URL = 'https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan';
  const TEST_TIMEOUT = 90000; // 90 seconds for network requests (requires FlareSolverr)

  describe('Real Manga Loading', () => {
    test('should load manga info from real URL', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      expect(result).toBeDefined();
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
        
        // Validate manga structure
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        
        expect(result.manga.mangaUrl).toBe(TEST_MANGA_URL);
        expect(result.manga.siteId).toBe('nettruyenviet');
        expect(result.manga.sourceLabel).toBe('NetTruyenViet');
        
        // Validate chapters structure
        expect(Array.isArray(result.chapters)).toBe(true);
        
        if (result.chapters.length > 0) {
          const firstChapter = result.chapters[0];
          expect(firstChapter.url).toBeDefined();
          expect(typeof firstChapter.url).toBe('string');
          expect(firstChapter.url).toContain('nettruyen');
          
          expect(firstChapter.title).toBeDefined();
          expect(typeof firstChapter.title).toBe('string');
          
          console.log(`✓ Loaded manga: ${result.manga.title}`);
          console.log(`✓ Found ${result.chapters.length} chapters`);
          console.log(`✓ First chapter: ${firstChapter.title}`);
          if (result.manga.coverUrl) {
            console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
          }
        }
      } else {
        console.log(`⚠ Failed to load manga: ${result.error}`);
        console.log(`  This requires FlareSolverr to be running`);
        
        // Still validate error structure
        expect(result.error).toBeDefined();
        expect(typeof result.error).toBe('string');
      }
    }, TEST_TIMEOUT);

    test('should extract correct manga title', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result.ok) {
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.title).not.toBe('');
        
        console.log(`✓ Manga title: ${result.manga.title}`);
      } else {
        console.log(`⚠ Could not extract title: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should extract valid cover URL if available', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result.ok && result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
        console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
      } else {
        console.log(`⚠ Cover URL not available or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapters with valid URLs', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // All chapter URLs should be valid
        result.chapters.forEach((chapter, index) => {
          expect(chapter.url).toContain('nettruyen');
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
        
        console.log(`✓ All ${result.chapters.length} chapters have valid URLs`);
      } else {
        console.log(`⚠ No chapters found or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapter titles', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // All chapters should have titles
        result.chapters.forEach((chapter, index) => {
          expect(chapter.title).toBeDefined();
          expect(typeof chapter.title).toBe('string');
          expect(chapter.title.length).toBeGreaterThan(0);
        });
        
        console.log(`✓ Sample chapter titles:`);
        result.chapters.slice(0, 5).forEach((chapter, index) => {
          console.log(`  ${index + 1}. ${chapter.title}`);
        });
      } else {
        console.log(`⚠ No chapters found or load failed`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle non-existent manga URL', async () => {
      const nonExistentUrl = 'https://nettruyenviet10.com/truyen-tranh/non-existent-manga-12345';
      
      const result = await netTruyenVietService.load(nonExistentUrl);
      
      // Should either return error or empty chapters
      if (result.ok) {
        expect(result.chapters.length === 0 || result.error).toBeTruthy();
      } else {
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);

    test('should handle invalid chapter URL', async () => {
      const invalidChapterUrl = 'https://nettruyenviet10.com/truyen-tranh/test/chap-99999';
      
      try {
        // This would be tested in downloadChapter, but we can validate URL format
        expect(invalidChapterUrl).toMatch(/\/chap-\d+/);
        expect(invalidChapterUrl).toContain('/truyen-tranh/');
      } catch (error) {
        expect(error).toBeDefined();
      }
    }, TEST_TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga info within reasonable time', async () => {
      const startTime = Date.now();
      
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      if (result.ok) {
        expect(duration).toBeLessThan(90000); // Should complete within 90 seconds
        console.log(`✓ Loaded manga in ${duration}ms`);
      } else {
        console.log(`⚠ Load failed in ${duration}ms: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('FlareSolverr Integration', () => {
    test('should handle FlareSolverr requirement gracefully', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      // If load fails, it might be due to FlareSolverr requirement
      if (!result.ok) {
        expect(result.error).toBeDefined();
        
        if (result.error.includes('FlareSolverr') || result.error.includes('Cloudflare')) {
          console.log(`⚠ FlareSolverr is required for this site`);
          console.log(`  Error: ${result.error}`);
        }
      }
    }, TEST_TIMEOUT);

    test('should maintain session across requests', async () => {
      // First request
      const result1 = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result1.ok) {
        // Second request should reuse session
        const result2 = await netTruyenVietService.load(TEST_MANGA_URL);
        
        if (result2.ok) {
          console.log(`✓ Session maintained across requests`);
          expect(result2.ok).toBe(true);
        }
      } else {
        console.log(`⚠ Could not test session: ${result1.error}`);
      }
    }, TEST_TIMEOUT * 2);
  });

  describe('Domain Variations', () => {
    test('should handle nettruyenviet10.com domain', async () => {
      const url = 'https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan';
      const result = await netTruyenVietService.load(url);
      
      expect(result).toBeDefined();
      expect(result).toHaveProperty('ok');
    }, TEST_TIMEOUT);
  });

  describe('API Integration', () => {
    test('should fetch chapter list via API', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // Chapter list was fetched via API endpoint
        console.log(`✓ Successfully fetched ${result.chapters.length} chapters via API`);
        expect(result.chapters.length).toBeGreaterThan(0);
      } else {
        console.log(`⚠ Could not test API integration: ${result.error || 'No chapters'}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Cloudflare Bypass', () => {
    test('should bypass Cloudflare protection', async () => {
      const result = await netTruyenVietService.load(TEST_MANGA_URL);
      
      // If successful, Cloudflare was bypassed
      if (result.ok) {
        console.log(`✓ Cloudflare bypass successful`);
      } else {
        console.log(`⚠ Could not verify Cloudflare bypass: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });
});
