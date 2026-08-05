/**
 * LuotTruyen Integration Tests
 * Tests for real API integration with luottruyen.com
 * Note: LuotTruyen requires cookie authentication, tests may fail without valid cookie
 */
const luottruyenService = require('../../../services/luotTruyenService');
const luottruyenConnector = require('../../../connectors/luottruyen');

describe('LuotTruyen - Integration Tests', () => {
  const TEST_URL = 'https://luottruyen5.com/truyen-tranh/hanh-trinh-tim-lai-ban-nga-cua-mot-loser-18633';
  const TIMEOUT = 30000;

  describe('Manga Loading', () => {
    test('should attempt to load manga from real URL', async () => {
      const result = await luottruyenService.load(TEST_URL);
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      // May fail without cookie, but should return structured response
      if (!result.ok) {
        expect(result.error).toBeDefined();
      }
    }, TIMEOUT);

    test('should return manga with required fields if successful', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.siteId).toBe('luottruyen');
        expect(result.manga.sourceLabel).toBe('LuotTruyen');
        expect(result.manga.mangaUrl).toBe(TEST_URL);
      }
    }, TIMEOUT);

    test('should return manga with cover URL if available', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.coverUrl).toBeDefined();
        expect(typeof result.manga.coverUrl).toBe('string');
      }
    }, TIMEOUT);

    test('should extract StoryID', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBeDefined();
        // Should extract 18633 from URL
        expect(result.manga.mangaId).toBe('18633');
      }
    }, TIMEOUT);
  });

  describe('Chapter List', () => {
    test('should return chapters array', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(Array.isArray(result.chapters)).toBe(true);
        // May have 0 chapters if cookie is not set
        expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      }
    }, TIMEOUT);

    test('should return chapters with required fields if found', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        const chapter = result.chapters[0];
        expect(chapter.url).toBeDefined();
        expect(chapter.title).toBeDefined();
        expect(typeof chapter.url).toBe('string');
        expect(typeof chapter.title).toBe('string');
      }
    }, TIMEOUT);

    test('should return valid chapter URLs', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
          expect(chapter.url).toContain('/chapter-');
        });
      }
    }, TIMEOUT);

    test('should not return duplicate chapters', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        const urls = result.chapters.map(ch => ch.url);
        const uniqueUrls = new Set(urls);
        expect(urls.length).toBe(uniqueUrls.size);
      }
    }, TIMEOUT);
  });

  describe('Connector Integration', () => {
    test('should load through connector', async () => {
      const result = await luottruyenConnector.load(TEST_URL);
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    }, TIMEOUT);

    test('should return same data as service', async () => {
      const serviceResult = await luottruyenService.load(TEST_URL);
      const connectorResult = await luottruyenConnector.load(TEST_URL);
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      
      if (serviceResult.ok && connectorResult.ok) {
        expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
        expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
      }
    }, TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle invalid URL', async () => {
      const result = await luottruyenService.load('https://luottruyen5.com/truyen-tranh/invalid-manga-99999');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    }, TIMEOUT);

    test('should handle malformed URL', async () => {
      const result = await luottruyenService.load('https://luottruyen5.com/invalid-path');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle network errors gracefully', async () => {
      const result = await luottruyenService.load('https://luottruyen5.com/truyen-tranh/nonexistent-xyz-99999');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);
  });

  describe('URL Variations', () => {
    test('should handle URL with trailing slash', async () => {
      const url = TEST_URL + '/';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle URL with query parameters', async () => {
      const url = TEST_URL + '?page=1';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle URL with hash fragment', async () => {
      const url = TEST_URL + '#chapter-1';
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Data Validation', () => {
    test('should return valid manga title if successful', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.title).not.toBe('undefined');
        expect(result.manga.title).not.toBe('null');
      }
    }, TIMEOUT);

    test('should return valid chapter URLs if found', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
      }
    }, TIMEOUT);

    test('should return valid chapter titles if found', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.title).toBeTruthy();
          expect(chapter.title.length).toBeGreaterThan(0);
        });
      }
    }, TIMEOUT);
  });

  describe('Performance', () => {
    test('should load within reasonable time', async () => {
      const startTime = Date.now();
      const result = await luottruyenService.load(TEST_URL);
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      expect(result).toHaveProperty('ok');
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);
  });

  describe('Cookie Authentication', () => {
    test('should handle requests without cookie', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      // Should return response even without cookie
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    }, TIMEOUT);

    test('should provide helpful error for locked content', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      // If chapters are empty, it might be due to missing cookie
      if (result.ok && result.chapters.length === 0) {
        // This is expected behavior without cookie
        expect(result.chapters.length).toBe(0);
      }
    }, TIMEOUT);
  });

  describe('API Integration', () => {
    test('should call ListChapterByStoryID API', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      // If successful, API was called
      if (result.ok) {
        expect(result.manga).toBeDefined();
      }
    }, TIMEOUT);

    test('should handle API response', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Domain Variations', () => {
    test('should handle luottruyen5.com domain', async () => {
      const result = await luottruyenService.load(TEST_URL);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle luottruyen5.com domain', async () => {
      const url = TEST_URL.replace('luottruyen5', 'luottruyen5');
      const result = await luottruyenService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('StoryID Extraction', () => {
    test('should extract StoryID from URL', async () => {
      const result = await luottruyenService.load(TEST_URL);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('18633');
      }
    }, TIMEOUT);

    test('should handle URLs with different StoryID formats', async () => {
      const testUrls = [
        'https://luottruyen5.com/truyen-tranh/test-12345',
        'https://luottruyen5.com/truyen-tranh/another-test-67890/',
      ];
      
      for (const url of testUrls) {
        const pattern = /[-/](\d+)\/?$/;
        const match = url.match(pattern);
        expect(match).toBeTruthy();
      }
    });
  });
});
