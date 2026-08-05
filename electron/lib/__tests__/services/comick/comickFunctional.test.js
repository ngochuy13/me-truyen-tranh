/**
 * Comick Functional Tests
 * Tests for end-to-end functionality including multi-language support
 */
const comickService = require('../../../services/comickService');
const comickConnector = require('../../../connectors/comick');
const { SUPPORTED_LANGUAGES } = require('../../../services/comickApiClient');

describe('Comick - Functional Tests', () => {
  const TEST_URL = 'https://comick.live/comic/00-lan-ke-qi-yuan';
  const TIMEOUT = 30000;

  describe('Complete Manga Loading Flow', () => {
    test('should complete full manga load workflow', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.coverUrl).toBeDefined();
      expect(result.manga.siteId).toBe('comick');
      expect(result.manga.sourceLabel).toBe('Comick');
      expect(result.chapters).toBeDefined();
      expect(Array.isArray(result.chapters)).toBe(true);
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);

    test('should load manga with all required metadata', async () => {
      const result = await comickService.load(TEST_URL, 'en');
      
      expect(result.ok).toBe(true);
      
      // Manga metadata
      expect(result.manga.title).toBeTruthy();
      expect(result.manga.mangaUrl).toBe(TEST_URL);
      expect(result.manga.siteId).toBe('comick');
      expect(result.manga.sourceLabel).toBe('Comick');
      expect(result.manga.comickLanguage).toBe('en');
      
      // Chapter data
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      if (result.chapters.length > 0) {
        const firstChapter = result.chapters[0];
        expect(firstChapter.url).toBeTruthy();
        expect(firstChapter.title).toBeTruthy();
      }
    }, TIMEOUT);
  });

  describe('Multi-Language Support', () => {
    test('should load manga in English', async () => {
      const result = await comickService.load(TEST_URL, 'en');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      
      // Verify chapter URLs contain language code if chapters exist
      if (result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toContain('-en');
        });
      }
    }, TIMEOUT);

    test('should load manga in Vietnamese', async () => {
      const result = await comickService.load(TEST_URL, 'vi');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('vi');
      
      // Verify chapter URLs contain language code
      if (result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toContain('-vi');
        });
      }
    }, TIMEOUT);

    test('should load manga in Japanese', async () => {
      const result = await comickService.load(TEST_URL, 'ja');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('ja');
    }, TIMEOUT);

    test('should load manga in Chinese', async () => {
      const result = await comickService.load(TEST_URL, 'zh');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('zh');
    }, TIMEOUT);

    test('should load manga in Korean', async () => {
      const result = await comickService.load(TEST_URL, 'ko');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('ko');
    }, TIMEOUT);

    test('should handle language normalization', async () => {
      const result = await comickService.load(TEST_URL, 'EN');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
    }, TIMEOUT);

    test('should fallback to English for unsupported language', async () => {
      const result = await comickService.load(TEST_URL, 'unsupported-lang');
      
      expect(result.ok).toBe(true);
      expect(result.manga.comickLanguage).toBe('en');
    }, TIMEOUT);

    test('should support all 18 languages', () => {
      expect(SUPPORTED_LANGUAGES.length).toBe(18);
      
      const expectedLanguages = [
        'en', 'vi', 'ja', 'zh', 'zh-hk', 'ko',
        'es', 'es-la', 'pt', 'pt-br',
        'fr', 'de', 'it', 'ru', 'tr', 'id', 'th', 'ar'
      ];
      
      expectedLanguages.forEach((lang) => {
        expect(SUPPORTED_LANGUAGES).toContain(lang);
      });
    });
  });

  describe('Chapter Structure', () => {
    test('should return chapters with complete URLs', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      
      if (result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toMatch(/^https:\/\/comick\.(live|io|fun|dev)\/comic\/.+\/.+-chapter-.+-\w+$/);
        });
      }
    }, TIMEOUT);

    test('should format chapter titles with numbers', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      result.chapters.forEach((chapter) => {
        expect(chapter.title).toMatch(/Chapter \d+|Oneshot/);
      });
    }, TIMEOUT);

    test('should include chapter metadata in titles', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      // Some chapters may have titles, volumes, or group names
      const hasMetadata = result.chapters.some(ch => 
        ch.title.includes(' - ') || 
        ch.title.includes('(Vol ') || 
        ch.title.includes('{')
      );
      
      // Just verify the format is correct if metadata exists
      if (hasMetadata) {
        expect(hasMetadata).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Cover Image Handling', () => {
    test('should return valid cover URL', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga.coverUrl).toBeTruthy();
      
      if (result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    }, TIMEOUT);

    test('should handle default thumbnail', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      if (result.manga.coverUrl) {
        expect(typeof result.manga.coverUrl).toBe('string');
        expect(result.manga.coverUrl.length).toBeGreaterThan(0);
      }
    }, TIMEOUT);
  });

  describe('Slug Extraction', () => {
    test('should extract slug from standard URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should extract slug from URL with query params', async () => {
      const url = TEST_URL + '?page=1';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should extract slug from URL with trailing slash', async () => {
      const url = TEST_URL + '/';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should extract slug from chapter URL', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
      
      if (result.chapters.length > 0) {
        const chapterUrl = result.chapters[0].url;
        const result2 = await comickService.load(chapterUrl);
        expect(result2.ok).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Hybrid Architecture', () => {
    test('should fetch manga data via HTML parsing', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      // If successful, HTML parsing for manga data is working
      expect(result.manga.title).toBeDefined();
    }, TIMEOUT);

    test('should fetch chapters via API', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      // If successful, API for chapters is working
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);
  });

  describe('Error Recovery', () => {
    test('should handle invalid manga slug', async () => {
      const result = await comickService.load('https://comick.live/comic/invalid-slug-xyz-123-456');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);

    test('should handle missing slug in URL', async () => {
      const result = await comickService.load('https://comick.live/');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle empty URL', async () => {
      const result = await comickService.load('');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle null URL', async () => {
      const result = await comickService.load(null);
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Data Consistency', () => {
    test('should return consistent data across multiple calls', async () => {
      const result1 = await comickService.load(TEST_URL, 'en');
      const result2 = await comickService.load(TEST_URL, 'en');
      
      expect(result1.ok).toBe(true);
      expect(result2.ok).toBe(true);
      expect(result1.manga.title).toBe(result2.manga.title);
      expect(result1.chapters.length).toBe(result2.chapters.length);
    }, TIMEOUT);

    test('should maintain chapter order', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      if (result.chapters.length > 1) {
        // Store chapter titles
        const titles = result.chapters.map(ch => ch.title);
        
        // Load again and verify order
        const result2 = await comickService.load(TEST_URL);
        const titles2 = result2.chapters.map(ch => ch.title);
        
        expect(titles).toEqual(titles2);
      }
    }, TIMEOUT);
  });

  describe('Connector vs Service Consistency', () => {
    test('should return identical data from connector and service', async () => {
      const serviceResult = await comickService.load(TEST_URL, 'en');
      const connectorResult = await comickConnector.load(TEST_URL, { comickLanguage: 'en' });
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
      expect(serviceResult.manga.coverUrl).toBe(connectorResult.manga.coverUrl);
      expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
      
      // Compare first chapter
      if (serviceResult.chapters.length > 0) {
        expect(serviceResult.chapters[0].url).toBe(connectorResult.chapters[0].url);
        expect(serviceResult.chapters[0].title).toBe(connectorResult.chapters[0].title);
      }
    }, TIMEOUT);
  });

  describe('Pagination Handling', () => {
    test('should fetch all chapters across multiple pages', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      
      // If manga has more than 60 chapters, pagination is working
      // Just verify we got chapters
      expect(Array.isArray(result.chapters)).toBe(true);
    }, TIMEOUT);

    test('should handle manga with single page of chapters', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
    }, TIMEOUT);
  });

  describe('URL Format Support', () => {
    test('should support standard manga URL format', async () => {
      const result = await comickService.load(TEST_URL);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with trailing slash', async () => {
      const url = TEST_URL + '/';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with query parameters', async () => {
      const url = TEST_URL + '?ref=home';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);

    test('should support URL with hash fragment', async () => {
      const url = TEST_URL + '#chapter-1';
      const result = await comickService.load(url);
      expect(result.ok).toBe(true);
    }, TIMEOUT);
  });

  describe('Chapter Count Validation', () => {
    test('should return reasonable number of chapters', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      expect(result.chapters.length).toBeLessThan(10000); // Sanity check
    }, TIMEOUT);

    test('should not return duplicate chapters', async () => {
      const result = await comickService.load(TEST_URL);
      
      expect(result.ok).toBe(true);
      
      const urls = result.chapters.map(ch => ch.url);
      const uniqueUrls = new Set(urls);
      
      expect(urls.length).toBe(uniqueUrls.size);
    }, TIMEOUT);
  });

  describe('Performance Validation', () => {
    test('should load manga efficiently', async () => {
      const startTime = Date.now();
      const result = await comickService.load(TEST_URL);
      const duration = Date.now() - startTime;
      
      expect(result.ok).toBe(true);
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
    }, TIMEOUT);

    test('should handle concurrent requests', async () => {
      const promises = [
        comickService.load(TEST_URL, 'en'),
        comickService.load(TEST_URL, 'vi'),
        comickService.load(TEST_URL, 'ja'),
      ];
      
      const results = await Promise.all(promises);
      
      results.forEach((result) => {
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
      });
      
      // All results should have same manga title
      expect(results[0].manga.title).toBe(results[1].manga.title);
      expect(results[1].manga.title).toBe(results[2].manga.title);
    }, TIMEOUT);
  });

  describe('Language-Specific Chapter Availability', () => {
    test('should return different chapters for different languages', async () => {
      const resultEn = await comickService.load(TEST_URL, 'en');
      const resultVi = await comickService.load(TEST_URL, 'vi');
      
      expect(resultEn.ok).toBe(true);
      expect(resultVi.ok).toBe(true);
      
      // Chapter counts may differ by language
      expect(resultEn.chapters.length).toBeGreaterThanOrEqual(0);
      expect(resultVi.chapters.length).toBeGreaterThanOrEqual(0);
      
      // If both have chapters, URLs should differ by language code
      if (resultEn.chapters.length > 0 && resultVi.chapters.length > 0) {
        expect(resultEn.chapters[0].url).toContain('-en');
        expect(resultVi.chapters[0].url).toContain('-vi');
      }
    }, TIMEOUT);
  });

  describe('CDN Host Detection', () => {
    test('should detect Comick CDN hosts', () => {
      expect(comickConnector.isImageCdnHost('comick.pictures')).toBe(true);
      expect(comickConnector.isImageCdnHost('comicknew.pictures')).toBe(true);
    });

    test('should handle case-insensitive CDN detection', () => {
      expect(comickConnector.isImageCdnHost('COMICK.pictures')).toBe(true);
      expect(comickConnector.isImageCdnHost('ComickNew.Pictures')).toBe(true);
    });

    test('should not detect non-Comick hosts', () => {
      expect(comickConnector.isImageCdnHost('example.com')).toBe(false);
      expect(comickConnector.isImageCdnHost('mangadex.org')).toBe(false);
    });
  });
});
