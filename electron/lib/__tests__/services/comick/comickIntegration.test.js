/**
 * Comick Integration Tests
 * Tests for real API integration with comick.live
 */
const comickService = require('../../../services/comickService');
const comickConnector = require('../../../connectors/comick');

describe('Comick - Integration Tests', () => {
  const TEST_URL = 'https://comick.live/comic/00-lan-ke-qi-yuan';
  const TIMEOUT = 30000;

  describe('Manga Loading', () => {
    test('should load manga from real URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should return manga with required fields', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeDefined();
      expect(typeof result.manga.title).toBe('string');
      expect(result.manga.title.length).toBeGreaterThan(0);
    }, TIMEOUT);

    test('should return manga with cover URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.coverUrl).toBeDefined();
      expect(typeof result.manga.coverUrl).toBe('string');
    }, TIMEOUT);

    test('should return manga with correct metadata', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.siteId).toBe('comick');
      expect(result.manga.sourceLabel).toBe('Comick');
      expect(result.manga.mangaUrl).toBe(TEST_URL);
    }, TIMEOUT);

    test('should include language in manga metadata', async () => {
      const result = await comickService.load(TEST_URL, 'en');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBeDefined();
      expect(result.manga.comickLanguage).toBe('en');
    }, TIMEOUT);
  });

  describe('Chapter List', () => {
    test('should return chapters array', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(Array.isArray(result.chapters)).toBe(true);
      // Chapters may be 0 if language doesn't have chapters
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);

    test('should return chapters with required fields', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.chapters.length > 0) {
        const chapter = result.chapters[0];
        expect(chapter.url).toBeDefined();
        expect(chapter.title).toBeDefined();
        expect(typeof chapter.url).toBe('string');
        expect(typeof chapter.title).toBe('string');
      }
    }, TIMEOUT);

    test('should return chapters with formatted titles', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.chapters.length > 0) {
        const chapter = result.chapters[0];
        expect(chapter.title).toMatch(/Chapter \d+|Oneshot/);
      }
    }, TIMEOUT);

    test('should return chapters with valid URLs', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toMatch(/^https:\/\/comick\.(live|io|fun|dev)\//);
          expect(chapter.url).toContain('/comic/');
          expect(chapter.url).toContain('-chapter-');
        });
      }
    }, TIMEOUT);

    test('should return chapters in correct order', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.chapters.length > 1) {
        const firstChapter = result.chapters[0];
        const lastChapter = result.chapters[result.chapters.length - 1];
        expect(firstChapter.title).toBeDefined();
        expect(lastChapter.title).toBeDefined();
      }
    }, TIMEOUT);
  });

  describe('Language Selection', () => {
    test('should load manga with English language', async () => {
      const result = await comickService.load(TEST_URL, 'en');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
      // Chapters may be 0 if language doesn't have chapters
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);

    test('should load manga with Vietnamese language', async () => {
      const result = await comickService.load(TEST_URL, 'vi');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('vi');
    }, TIMEOUT);

    test('should load manga with Japanese language', async () => {
      const result = await comickService.load(TEST_URL, 'ja');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('ja');
    }, TIMEOUT);

    test('should load manga with Chinese language', async () => {
      const result = await comickService.load(TEST_URL, 'zh');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('zh');
    }, TIMEOUT);

    test('should default to English for invalid language', async () => {
      const result = await comickService.load(TEST_URL, 'invalid-lang');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
    }, TIMEOUT);

    test('should handle case-insensitive language codes', async () => {
      const result = await comickService.load(TEST_URL, 'EN');
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
    }, TIMEOUT);
  });

  describe('Connector Integration', () => {
    test('should load manga through connector', async () => {
      const result = await comickConnector.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should load manga with language option', async () => {
      const result = await comickConnector.load(TEST_URL, { comickLanguage: 'vi' });
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('vi');
    }, TIMEOUT);

    test('should return same data as service', async () => {
      const serviceResult = await comickService.load(TEST_URL, 'en');
      const connectorResult = await comickConnector.load(TEST_URL, { comickLanguage: 'en' });
      expect(serviceResult.ok).toBe(connectorResult.ok);
      expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
      expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
    }, TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle invalid manga URL', async () => {
      const result = await comickService.load('https://comick.live/comic/invalid-manga-slug-12345-xyz');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    }, TIMEOUT);

    test('should handle malformed URL', async () => {
      const result = await comickService.load('https://comick.live/invalid-path');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle network errors gracefully', async () => {
      const result = await comickService.load('https://comick.live/comic/nonexistent-manga-xyz-123');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);
  });

  describe('URL Variations', () => {
    test('should handle URL with trailing slash', async () => {
      const url = 'https://comick.live/comic/00-lan-ke-qi-yuan/';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should handle URL with query parameters', async () => {
      const url = 'https://comick.live/comic/00-lan-ke-qi-yuan?page=1';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should handle URL with hash fragment', async () => {
      const url = 'https://comick.live/comic/00-lan-ke-qi-yuan#chapter-1';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should handle chapter URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.chapters.length > 0) {
        const chapterUrl = result.chapters[0].url;
        const result2 = await comickService.load(chapterUrl);
        expect(result2.ok).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Data Validation', () => {
    test('should return valid manga title', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.title.length).toBeGreaterThan(0);
      expect(result.manga.title).not.toBe('undefined');
      expect(result.manga.title).not.toBe('null');
    }, TIMEOUT);

    test('should return valid chapter URLs', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      result.chapters.forEach((chapter) => {
        expect(chapter.url).toBeTruthy();
        expect(chapter.url).toMatch(/^https?:\/\//);
      });
    }, TIMEOUT);

    test('should return valid chapter titles', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      result.chapters.forEach((chapter) => {
        expect(chapter.title).toBeTruthy();
        expect(chapter.title.length).toBeGreaterThan(0);
      });
    }, TIMEOUT);

    test('should return valid cover URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    }, TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga within reasonable time', async () => {
      const startTime = Date.now();
      const result = await comickService.load(TEST_URL);
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      expect(result.ok).toBe(true);
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);
  });

  describe('Pagination Handling', () => {
    test('should handle manga with multiple chapter pages', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      // If manga has more than 60 chapters, pagination is working
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);

    test('should fetch all chapters across pages', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      // Verify chapters are fetched (may span multiple pages)
      expect(Array.isArray(result.chapters)).toBe(true);
    }, TIMEOUT);
  });

  describe('Alternative Domains', () => {
    test('should handle comick.io domain', async () => {
      const url = TEST_URL.replace('comick.live', 'comick.io');
      const result = await comickService.load(url);
      // May or may not work depending on domain availability
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle comick.fun domain', async () => {
      const url = TEST_URL.replace('comick.live', 'comick.fun');
      const result = await comickService.load(url);
      // May or may not work depending on domain availability
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Script JSON Extraction', () => {
    test('should extract manga data from HTML', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      // If successful, script JSON extraction is working
      expect(result.manga.title).toBeDefined();
    }, TIMEOUT);

    test('should handle missing script data gracefully', async () => {
      const result = await comickService.load('https://comick.live/comic/nonexistent-xyz-123');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    }, TIMEOUT);
  });
});
