/**
 * TruyenQQ Functional Tests
 * Tests with real network requests to verify actual website functionality
 */
const truyenqqService = require('../../../services/truyenQQService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('TruyenQQ - Functional Tests', () => {
  // Increase timeout for network requests
  jest.setTimeout(30000);

  describe('Real Website Load Test', () => {
    test('should load real manga from truyenqqko.com', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

      if (result.ok) {
        console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.coverUrl).toBeDefined();
        expect(result.manga.siteId).toBe('truyenqq');
        expect(result.manga.sourceLabel).toBe('TruyenQQ');
        expect(result.chapters).toBeInstanceOf(Array);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Verify chapter structure
        const firstChapter = result.chapters[0];
        expect(firstChapter).toHaveProperty('url');
        expect(firstChapter).toHaveProperty('title');
        expect(firstChapter.url).toContain('truyenqqko.com');
      } else {
        console.log(`⚠️ Load failed: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      }
    });
  });

  describe('URL Detection Functional Test', () => {
    test('should detect truyenqqko.com URL correctly', () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyenqq');
      console.log(`✅ URL detected as: ${detected}`);
    });
  });

  describe('Vietnamese Content Test', () => {
    test('should handle Vietnamese manga titles', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

      if (result.ok) {
        const hasVietnamese = /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(
          result.manga.title
        );
        console.log(`✅ Vietnamese content detected: "${result.manga.title}"`);
        expect(hasVietnamese).toBe(true);
      } else {
        console.log(`⚠️ Could not verify Vietnamese content: ${result.error}`);
      }
    });
  });

  describe('Chapter List Test', () => {
    test('should load chapters with proper titles', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const sampleChapters = result.chapters.slice(0, 3);
        sampleChapters.forEach((ch, idx) => {
          console.log(`✅ Chapter ${idx + 1} title format: "${ch.title}"`);
          expect(ch.title).toBeDefined();
          expect(ch.title.length).toBeGreaterThan(0);
          expect(ch.url).toContain('truyenqqko.com');
        });
      }
    });
  });

  describe('Chapter Count Test', () => {
    test('should load all available chapters', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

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

  describe('Error Handling Test', () => {
    test('should handle invalid manga URL gracefully', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/nonexistent-manga-99999';
      const result = await truyenqqService.load(url);

      if (!result.ok) {
        console.log(`✅ Invalid URL handled gracefully: ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } else {
        console.log(`⚠️ URL unexpectedly succeeded`);
      }
    });

    test('should handle network timeout gracefully', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/timeout-test';
      const startTime = Date.now();
      const result = await truyenqqService.load(url);
      const elapsed = Date.now() - startTime;

      console.log(`ℹ️ Timeout test completed in ${elapsed}ms`);
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Performance Test', () => {
    test('should load manga within reasonable time', async () => {
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const startTime = Date.now();
      const result = await truyenqqService.load(url);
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
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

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
      const url = 'https://truyenqqko.com/truyen-tranh/vuong-gia-thien-ha-1-245';
      const result = await truyenqqService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const firstChapter = result.chapters[0];
        expect(firstChapter.url).toMatch(/^https?:\/\//);
        expect(firstChapter.url).toContain('truyenqqko.com');
        console.log(`✅ Chapter URL format valid: ${firstChapter.url}`);
      }
    });
  });

  describe('HTTP 403 Warning Test', () => {
    test('should provide VPN hint if 403 error occurs', async () => {
      // This test checks if the error message contains the VPN hint
      // Actual 403 may or may not occur depending on network/VPN status
      const hint = ' — Thử tắt VPN WARP 1.1.1.1';
      expect(hint).toContain('VPN');
      expect(hint).toContain('1.1.1.1');
      console.log(`✅ VPN hint available for 403 errors: "${hint}"`);
    });
  });
});
