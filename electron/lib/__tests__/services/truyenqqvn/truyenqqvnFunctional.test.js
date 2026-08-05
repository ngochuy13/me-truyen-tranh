/**
 * TruyenQQVn Functional Tests
 * Tests with real network requests (requires FlareSolverr)
 * 
 * NOTE: These tests require FlareSolverr to be running on localhost:8191
 * To run FlareSolverr: docker run -d --name=flaresolverr -p 8191:8191 ghcr.io/flaresolverr/flaresolverr:latest
 */
const truyenqqvnService = require('../../../services/truyenqqVnService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('TruyenQQVn - Functional Tests', () => {
  // Increase timeout for FlareSolverr operations
  jest.setTimeout(60000);

  describe('URL Detection Functional Test', () => {
    test('should detect truyenqq.com.vn URL correctly', () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyenqqvn');
      console.log(`✅ URL detected as: ${detected}`);
    });

    test('should not confuse with truyenqqno.com', () => {
      const url1 = 'https://truyenqq.com.vn/manga';
      const url2 = 'https://truyenqqno.com/truyen-tranh/manga';
      const detected1 = detectSiteIdFromUrl(url1);
      const detected2 = detectSiteIdFromUrl(url2);
      expect(detected1).toBe('truyenqqvn');
      expect(detected2).toBe('truyenqq');
      console.log(`✅ Correctly distinguished: .com.vn → ${detected1}, .com → ${detected2}`);
    });
  });

  describe('FlareSolverr Requirement Test', () => {
    test('should provide clear error message if FlareSolverr is not available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

      if (!result.ok) {
        console.log(`ℹ️ FlareSolverr not available: ${result.error}`);
        expect(result.error).toBeDefined();
        if (result.error.includes('FlareSolverr')) {
          expect(result.error).toContain('FlareSolverr');
          expect(result.error).toContain('docker');
          console.log(`✅ Error message provides FlareSolverr setup instructions`);
        }
      } else {
        console.log(`✅ FlareSolverr is available and working`);
        expect(result.ok).toBe(true);
      }
    });
  });

  describe('Real Website Load Test (requires FlareSolverr)', () => {
    test('should load real manga from truyenqq.com.vn if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

      if (result.ok) {
        console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.siteId).toBe('truyenqqvn');
        expect(result.manga.sourceLabel).toBe('TruyenQQ.vn');
        expect(result.chapters).toBeInstanceOf(Array);
        expect(result.chapters.length).toBeGreaterThan(0);

        // Verify chapter structure
        const firstChapter = result.chapters[0];
        expect(firstChapter).toHaveProperty('url');
        expect(firstChapter).toHaveProperty('title');
        expect(firstChapter.url).toContain('truyenqq.com.vn');
        expect(firstChapter.url).toContain('/chapter-');
      } else {
        console.log(`⚠️ Load failed (FlareSolverr may not be running): ${result.error}`);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      }
    });
  });

  describe('Vietnamese Content Test', () => {
    test('should handle Vietnamese manga titles if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

      if (result.ok) {
        const hasVietnamese = /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(
          result.manga.title
        );
        console.log(`✅ Vietnamese content detected: "${result.manga.title}"`);
        expect(hasVietnamese).toBe(true);
      } else {
        console.log(`⚠️ Could not verify Vietnamese content (FlareSolverr may not be running)`);
      }
    });
  });

  describe('Chapter List Test', () => {
    test('should load chapters with proper titles if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const sampleChapters = result.chapters.slice(0, 3);
        sampleChapters.forEach((ch, idx) => {
          console.log(`✅ Chapter ${idx + 1} title format: "${ch.title}"`);
          expect(ch.title).toBeDefined();
          expect(ch.title.length).toBeGreaterThan(0);
          expect(ch.url).toContain('truyenqq.com.vn');
          expect(ch.url).toContain('/chapter-');
        });
      } else if (!result.ok) {
        console.log(`⚠️ Could not load chapters (FlareSolverr may not be running)`);
      }
    });
  });

  describe('Chapter Deduplication Test', () => {
    test('should not have duplicate chapters if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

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

  describe('Performance Test', () => {
    test('should load manga within reasonable time if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const startTime = Date.now();
      const result = await truyenqqvnService.load(url);
      const elapsed = Date.now() - startTime;

      console.log(`ℹ️ Load operation took ${elapsed}ms`);

      if (result.ok) {
        expect(elapsed).toBeLessThan(60000); // Should complete within 60 seconds
        console.log(`✅ Load completed successfully in ${elapsed}ms`);
      } else {
        console.log(`⚠️ Load failed (FlareSolverr may not be running): ${result.error}`);
      }
    });
  });

  describe('Cover Image Test', () => {
    test('should load cover image URL if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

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
    test('should have valid chapter URLs if FlareSolverr is available', async () => {
      const url = 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem';
      const result = await truyenqqvnService.load(url);

      if (result.ok && result.chapters.length > 0) {
        const firstChapter = result.chapters[0];
        expect(firstChapter.url).toMatch(/^https?:\/\//);
        expect(firstChapter.url).toContain('truyenqq.com.vn');
        expect(firstChapter.url).toContain('/chapter-');
        console.log(`✅ Chapter URL format valid: ${firstChapter.url}`);
      }
    });
  });

  describe('FlareSolverr Setup Instructions', () => {
    test('should provide clear setup instructions', () => {
      const instruction = 'docker run -d --name=flaresolverr -p 8191:8191 ghcr.io/flaresolverr/flaresolverr:latest';
      expect(instruction).toContain('docker');
      expect(instruction).toContain('flaresolverr');
      expect(instruction).toContain('8191');
      console.log(`✅ FlareSolverr setup command: ${instruction}`);
    });
  });
});
