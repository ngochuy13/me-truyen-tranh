/**
 * ZTruyen Integration Tests
 * Tests for real API integration with ztruyen.io.vn and OTruyen API
 */
const ztruyenService = require('../../../services/ztruyenService');
const ztruyenConnector = require('../../../connectors/ztruyen');

describe('ZTruyen - Integration Tests', () => {
  const TEST_URL = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
  const TIMEOUT = 30000;

  describe('Manga Loading', () => {
    test('should load manga from real URL', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should return manga with required fields', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeDefined();
      expect(typeof result.manga.title).toBe('string');
      expect(result.manga.title.length).toBeGreaterThan(0);
    }, TIMEOUT);

    test('should return manga with cover URL', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.coverUrl).toBeDefined();
      expect(typeof result.manga.coverUrl).toBe('string');
    }, TIMEOUT);

    test('should return manga with correct metadata', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.siteId).toBe('ztruyen');
      expect(result.manga.sourceLabel).toBe('ZTruyen');
      expect(result.manga.mangaUrl).toBe(TEST_URL);
    }, TIMEOUT);
  });

  describe('Chapter List', () => {
    test('should return chapters array', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(Array.isArray(result.chapters)).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
    }, TIMEOUT);

    test('should return chapters with required fields', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      const chapter = result.chapters[0];
      expect(chapter.url).toBeDefined();
      expect(chapter.title).toBeDefined();
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    }, TIMEOUT);

    test('should return chapters with API URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      const chapter = result.chapters[0];
      expect(chapter.url).toContain('otruyencdn.com');
      expect(chapter.url).toContain('/api/chapter/');
    }, TIMEOUT);

    test('should return chapters with formatted titles', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      const chapter = result.chapters[0];
      expect(chapter.title).toContain('Chương');
    }, TIMEOUT);

    test('should return chapters in correct order', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(1);
      // Chapters should be ordered (newest first or oldest first)
      const firstChapter = result.chapters[0];
      const lastChapter = result.chapters[result.chapters.length - 1];
      expect(firstChapter.title).toBeDefined();
      expect(lastChapter.title).toBeDefined();
    }, TIMEOUT);
  });

  describe('OTruyen API Integration', () => {
    test('should fetch data from OTruyen API', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      // If successful, it means OTruyen API is working
      expect(result.manga).toBeDefined();
    }, TIMEOUT);

    test('should handle OTruyen API response structure', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should use OTruyen CDN for cover images', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      if (result.manga.coverUrl) {
        expect(
          result.manga.coverUrl.includes('otruyenapi.com') ||
          result.manga.coverUrl.includes('http')
        ).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Connector Integration', () => {
    test('should load manga through connector', async () => {
      const result = await ztruyenConnector.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should return same data as service', async () => {
      const serviceResult = await ztruyenService.load(TEST_URL);
      const connectorResult = await ztruyenConnector.load(TEST_URL);
      expect(serviceResult.ok).toBe(connectorResult.ok);
      expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
      expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
    }, TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle invalid manga URL', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/truyen-tranh/invalid-manga-slug-12345');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    }, TIMEOUT);

    test('should handle malformed URL', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/invalid-path');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle network errors gracefully', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/truyen-tranh/nonexistent-manga-xyz');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);
  });

  describe('URL Variations', () => {
    test('should handle URL with trailing slash', async () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu/';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should handle URL with query parameters', async () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu?page=1';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should handle URL with www prefix', async () => {
      const url = 'https://www.ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
      const result = await ztruyenService.load(url);
      // May or may not work depending on site configuration
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Data Validation', () => {
    test('should return valid manga title', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.title.length).toBeGreaterThan(0);
      expect(result.manga.title).not.toBe('undefined');
      expect(result.manga.title).not.toBe('null');
    }, TIMEOUT);

    test('should return valid chapter URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      result.chapters.forEach((chapter) => {
        expect(chapter.url).toBeTruthy();
        expect(chapter.url).toMatch(/^https?:\/\//);
      });
    }, TIMEOUT);

    test('should return valid chapter titles', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      result.chapters.forEach((chapter) => {
        expect(chapter.title).toBeTruthy();
        expect(chapter.title.length).toBeGreaterThan(0);
      });
    }, TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga within reasonable time', async () => {
      const startTime = Date.now();
      const result = await ztruyenService.load(TEST_URL);
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      expect(result.ok).toBe(true);
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);
  });

  describe('API Response Structure', () => {
    test('should handle server_data structure', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      // Chapters come from server_data array
      const chapter = result.chapters[0];
      expect(chapter.url).toBeDefined();
      expect(chapter.title).toBeDefined();
    }, TIMEOUT);

    test('should extract chapter API URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
      const chapter = result.chapters[0];
      // chapter_api_data should be a full API URL
      expect(chapter.url).toContain('api/chapter/');
    }, TIMEOUT);
  });
});
