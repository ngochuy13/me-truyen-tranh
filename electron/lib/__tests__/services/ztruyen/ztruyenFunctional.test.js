/**
 * ZTruyen Functional Tests
 * Tests for end-to-end functionality including chapter image fetching
 */
const ztruyenService = require('../../../services/ztruyenService');
const ztruyenConnector = require('../../../connectors/ztruyen');

describe('ZTruyen - Functional Tests', () => {
  const TEST_URL = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
  const TIMEOUT = 30000;

  describe('Complete Manga Loading Flow', () => {
    test('should complete full manga load workflow', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.coverUrl).toBeDefined();
      expect(result.manga.siteId).toBe('ztruyen');
      expect(result.manga.sourceLabel).toBe('ZTruyen');
      expect(result.chapters).toBeDefined();
      expect(Array.isArray(result.chapters)).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
    }, TIMEOUT);

    test('should load manga with all required metadata', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      // Manga metadata
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.mangaUrl).toBe(TEST_URL);
      expect(result.manga.siteId).toBe('ztruyen');
      expect(result.manga.sourceLabel).toBe('ZTruyen');
      
      // Chapter data
      expect(result.chapters.length).toBeGreaterThan(0);
      const firstChapter = result.chapters[0];
      expect(firstChapter.url).toBeTruthy();
      expect(firstChapter.title).toBeTruthy();
    }, TIMEOUT);
  });

  describe('Chapter Structure', () => {
    test('should return chapters with API URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      result.chapters.forEach((chapter) => {
        expect(chapter.url).toMatch(/otruyencdn\.com.*\/api\/chapter\//);
        expect(chapter.title).toContain('Chương');
      });
    }, TIMEOUT);

    test('should format chapter titles correctly', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      result.chapters.forEach((chapter) => {
        expect(chapter.title).toMatch(/Chương \d+/);
      });
    }, TIMEOUT);

    test('should handle chapters with titles', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      // Some chapters may have titles like "Chương 1 - Title"
      const chaptersWithTitles = result.chapters.filter(ch => ch.title.includes(' - '));
      // Just verify the format is correct if any exist
      chaptersWithTitles.forEach((chapter) => {
        expect(chapter.title).toMatch(/Chương \d+ - .+/);
      });
    }, TIMEOUT);
  });

  describe('Cover Image Handling', () => {
    test('should return valid cover URL', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga.coverUrl).toBeTruthy();
      
      if (result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    }, TIMEOUT);

    test('should handle OTruyen CDN cover URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      if (result.manga.coverUrl) {
        // Cover should be from OTruyen CDN or absolute URL
        const isValidCover = 
          result.manga.coverUrl.includes('otruyenapi.com') ||
          result.manga.coverUrl.startsWith('http');
        expect(isValidCover).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Slug Extraction', () => {
    test('should extract slug from standard URL', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should extract slug from URL with query params', async () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu?page=1';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should extract slug from URL with trailing slash', async () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu/';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);
  });

  describe('OTruyen API Integration', () => {
    test('should fetch manga data from OTruyen API', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
    }, TIMEOUT);

    test('should handle OTruyen API response format', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      // OTruyen API returns data in specific format
      expect(result.manga.title).toBeTruthy();
      expect(result.chapters.length).toBeGreaterThan(0);
      
      // Chapters should have API URLs
      const chapter = result.chapters[0];
      expect(chapter.url).toContain('api/chapter/');
    }, TIMEOUT);

    test('should use first server data for chapters', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      // All chapters should have valid API URLs from server_data
      result.chapters.forEach((chapter) => {
        expect(chapter.url).toBeTruthy();
        expect(chapter.url).toContain('otruyencdn.com');
      });
    }, TIMEOUT);
  });

  describe('Error Recovery', () => {
    test('should handle invalid manga slug', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/truyen-tranh/invalid-slug-xyz-123');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);

    test('should handle missing slug in URL', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(result.error).toContain('slug');
    });

    test('should handle empty URL', async () => {
      const result = await ztruyenService.load('');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle null URL', async () => {
      const result = await ztruyenService.load(null);
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Data Consistency', () => {
    test('should return consistent data across multiple calls', async () => {
      const result1 = await ztruyenService.load(TEST_URL);
      const result2 = await ztruyenService.load(TEST_URL);
      
      expect(result1.ok).toBe(true);
      expect(result2.ok).toBe(true);
      expect(result1.manga.title).toBe(result2.manga.title);
      expect(result1.chapters.length).toBe(result2.chapters.length);
    }, TIMEOUT);

    test('should maintain chapter order', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(1);
      
      // Store chapter titles
      const titles = result.chapters.map(ch => ch.title);
      
      // Load again and verify order
      const result2 = await ztruyenService.load(TEST_URL);
      const titles2 = result2.chapters.map(ch => ch.title);
      
      expect(titles).toEqual(titles2);
    }, TIMEOUT);
  });

  describe('Connector vs Service Consistency', () => {
    test('should return identical data from connector and service', async () => {
      const serviceResult = await ztruyenService.load(TEST_URL);
      const connectorResult = await ztruyenConnector.load(TEST_URL);
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
      expect(serviceResult.manga.coverUrl).toBe(connectorResult.manga.coverUrl);
      expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
      
      // Compare first chapter
      expect(serviceResult.chapters[0].url).toBe(connectorResult.chapters[0].url);
      expect(serviceResult.chapters[0].title).toBe(connectorResult.chapters[0].title);
    }, TIMEOUT);
  });

  describe('Vietnamese Language Support', () => {
    test('should return Vietnamese chapter titles', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      result.chapters.forEach((chapter) => {
        expect(chapter.title).toContain('Chương');
      });
    }, TIMEOUT);

    test('should return Vietnamese error messages', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      // Error should be in Vietnamese
      expect(
        result.error.includes('slug') ||
        result.error.includes('Không') ||
        result.error.includes('không')
      ).toBe(true);
    });
  });

  describe('URL Format Support', () => {
    test('should support standard manga URL format', async () => {
      const result = await ztruyenService.load(TEST_URL);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with trailing slash', async () => {
      const url = TEST_URL + '/';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with query parameters', async () => {
      const url = TEST_URL + '?ref=home';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with hash fragment', async () => {
      const url = TEST_URL + '#chapter-1';
      const result = await ztruyenService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);
  });

  describe('Chapter Count Validation', () => {
    test('should return reasonable number of chapters', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      expect(result.chapters.length).toBeLessThan(10000); // Sanity check
    }, TIMEOUT);

    test('should not return duplicate chapters', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      const urls = result.chapters.map(ch => ch.url);
      const uniqueUrls = new Set(urls);
      
      expect(urls.length).toBe(uniqueUrls.size);
    }, TIMEOUT);
  });

  describe('API URL Validation', () => {
    test('should return valid chapter API URLs', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      result.chapters.forEach((chapter) => {
        expect(chapter.url).toMatch(/^https?:\/\//);
        expect(chapter.url).toContain('otruyencdn.com');
        expect(chapter.url).toContain('/api/chapter/');
      });
    }, TIMEOUT);

    test('should return chapter URLs that can be used for image fetching', async () => {
      const result = await ztruyenService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      const chapter = result.chapters[0];
      // URL should be a complete API endpoint
      expect(chapter.url).toMatch(/^https:\/\/sv\d+\.otruyencdn\.com\/v1\/api\/chapter\/.+/);
    }, TIMEOUT);
  });

  describe('Performance Validation', () => {
    test('should load manga efficiently', async () => {
      const startTime = Date.now();
      const result = await ztruyenService.load(TEST_URL);
      const duration = Date.now() - startTime;
      
      expect(result.ok).toBe(true);
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);

    test('should handle concurrent requests', async () => {
      const promises = [
        ztruyenService.load(TEST_URL),
        ztruyenService.load(TEST_URL),
        ztruyenService.load(TEST_URL),
      ];
      
      const results = await Promise.all(promises);
      
      results.forEach((result) => {
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
      });
      
      // All results should be identical
      expect(results[0].manga.title).toBe(results[1].manga.title);
      expect(results[1].manga.title).toBe(results[2].manga.title);
    }, TIMEOUT);
  });
});
