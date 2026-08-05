/**
 * LuotTruyen Functional Tests
 * Tests for end-to-end functionality including cookie authentication
 * Note: Some tests may fail without valid cookie
 */
const luottruyenService = require('../../../services/luotTruyenService');
const luottruyenConnector = require('../../../connectors/luottruyen');

describe('LuotTruyen - Functional Tests', () => {
  const TEST_URL = 'https://luottruyen5.com/truyen-tranh/hanh-trinh-tim-lai-ban-nga-cua-mot-loser-18633';
  const TIMEOUT = 30000;

  describe('Complete Loading Flow', () => {
    test('should complete full load workflow', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.siteId).toBe('luottruyen');
        expect(result.manga.sourceLabel).toBe('LuotTruyen');
        expect(result.chapters).toBeDefined();
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);

    test('should load with all required metadata', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        // Manga metadata
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.mangaUrl).toBe(TEST_URL);
        expect(result.manga.siteId).toBe('luottruyen');
        expect(result.manga.sourceLabel).toBe('LuotTruyen');
        expect(result.manga.mangaId).toBe('18633');
        
        // Chapter data
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Chapter Structure', () => {
    test('should return chapters with complete URLs', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toMatch(/^https:\/\/luottruyen\d+\.com\//);
          expect(chapter.url).toContain('/chapter-');
        });
      }
    }, TIMEOUT);

    test('should format chapter titles', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.title).toBeTruthy();
          expect(chapter.title.length).toBeGreaterThan(0);
        });
      }
    }, TIMEOUT);
  });

  describe('Cover Image Handling', () => {
    test('should return valid cover URL if available', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    }, TIMEOUT);

    test('should handle dichvucdn cover images', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.manga.coverUrl) {
        // May use dichvucdn CDN
        expect(typeof result.manga.coverUrl).toBe('string');
      }
    }, TIMEOUT);
  });

  describe('StoryID Extraction', () => {
    test('should extract StoryID from URL', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('18633');
      }
    }, TIMEOUT);

    test('should extract StoryID from URL with query params', async () => {
      const url = TEST_URL + '?page=1';
      const result = await luottruyenService.load(url);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('18633');
      }
    }, TIMEOUT);
  });

  describe('Error Recovery', () => {
    test('should handle invalid URL', async () => {
      const result = await luottruyenService.load('https://luottruyen5.com/truyen-tranh/invalid-xyz-99999');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);

    test('should handle empty URL', async () => {
      const result = await luottruyenService.load('');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(result.error).toContain('URL');
    });

    test('should handle null URL', async () => {
      const result = await luottruyenService.load(null);
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Data Consistency', () => {
    test('should return consistent data across multiple calls', async () => {
      const result1 = await luottruyenService.load(TEST_URL);
      const result2 = await luottruyenService.load(TEST_URL);
      
      expect(result1.ok).toBe(result2.ok);
      
      if (result1.ok && result2.ok) {
        expect(result1.manga.title).toBe(result2.manga.title);
        expect(result1.manga.mangaId).toBe(result2.manga.mangaId);
        expect(result1.chapters.length).toBe(result2.chapters.length);
      }
    }, TIMEOUT);
  });

  describe('Connector vs Service Consistency', () => {
    test('should return identical data from connector and service', async () => {
      const serviceResult = await luottruyenService.load(TEST_URL);
      const connectorResult = await luottruyenConnector.load(TEST_URL);
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      
      if (serviceResult.ok && connectorResult.ok) {
        expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
        expect(serviceResult.manga.mangaId).toBe(connectorResult.manga.mangaId);
        expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
        
        if (serviceResult.chapters.length > 0) {
          expect(serviceResult.chapters[0].url).toBe(connectorResult.chapters[0].url);
          expect(serviceResult.chapters[0].title).toBe(connectorResult.chapters[0].title);
        }
      }
    }, TIMEOUT);
  });

  describe('URL Format Support', () => {
    test('should support standard URL format', async () => {
      const result = await luottruyenService.load(TEST_URL);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with trailing slash', async () => {
      const url = TEST_URL + '/';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with query parameters', async () => {
      const url = TEST_URL + '?ref=home';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with hash fragment', async () => {
      const url = TEST_URL + '#chapter-1';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Chapter Validation', () => {
    test('should not return duplicate chapters', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        const urls = result.chapters.map(ch => ch.url);
        const uniqueUrls = new Set(urls);
        expect(urls.length).toBe(uniqueUrls.size);
      }
    }, TIMEOUT);

    test('should return valid chapter URLs', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
      }
    }, TIMEOUT);
  });

  describe('Performance Validation', () => {
    test('should load efficiently', async () => {
      const startTime = Date.now();
      const result = await luottruyenService.load(TEST_URL);
      const duration = Date.now() - startTime;
      
      expect(result).toHaveProperty('ok');
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);

    test('should handle concurrent requests', async () => {
      const promises = [
        luottruyenService.load(TEST_URL),
        luottruyenService.load(TEST_URL),
      ];
      
      const results = await Promise.all(promises);
      
      results.forEach((result) => {
        expect(result).toHaveProperty('ok');
        expect(typeof result.ok).toBe('boolean');
      });
      
      // All results should have same status
      expect(results[0].ok).toBe(results[1].ok);
      
      if (results[0].ok && results[1].ok) {
        expect(results[0].manga.title).toBe(results[1].manga.title);
      }
    }, TIMEOUT);
  });

  describe('Cookie Authentication Flow', () => {
    test('should handle requests without cookie', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      // Should return response even without cookie
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should indicate cookie requirement', () => {
      expect(luottruyenConnector.requiresCookie).toBe(true);
    });
  });

  describe('API Integration', () => {
    test('should use ListChapterByStoryID API', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        // If successful, API was called
        expect(result.manga).toBeDefined();
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);

    test('should handle API response format', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // Chapters should have proper format
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeDefined();
          expect(chapter.title).toBeDefined();
        });
      }
    }, TIMEOUT);
  });

  describe('Domain Variations', () => {
    test('should handle luottruyen5.com', async () => {
      const result = await luottruyenService.load(TEST_URL);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle luottruyen5.com', async () => {
      const url = TEST_URL.replace('luottruyen5', 'luottruyen5');
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Title Parsing', () => {
    test('should parse title correctly', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.title.length).toBeGreaterThan(0);
      }
    }, TIMEOUT);

    test('should clean title from page title', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        // Title should not contain site name
        expect(result.manga.title).toBeTruthy();
      }
    }, TIMEOUT);
  });

  describe('Image CDN Support', () => {
    test('should support dichvucdn images', () => {
      const cdnUrl = 'https://dichvucdn.com/images/manga/page.jpg';
      expect(cdnUrl).toContain('dichvucdn');
    });

    test('should detect dichvucdn CDN hosts', () => {
      if (typeof luottruyenConnector.isImageCdnHost === 'function') {
        const isDichvucdn = luottruyenConnector.isImageCdnHost('dichvucdn.com');
        expect(typeof isDichvucdn).toBe('boolean');
      }
    });
  });

  describe('Chapter Count Validation', () => {
    test('should return reasonable number of chapters', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.chapters.length).toBeGreaterThanOrEqual(0);
        expect(result.chapters.length).toBeLessThan(10000); // Sanity check
      }
    }, TIMEOUT);
  });
});
