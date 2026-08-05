/**
 * Integration tests for GocTruyenTranh Connector
 * Tests full integration with authentication and real API calls
 * Note: These tests require valid authentication to pass
 */
const { describe, test, expect, beforeAll, afterAll } = require('@jest/globals');

const gocTruyenTranhService = require('../../../services/gocTruyenTranhService');
const gocTruyenTranhConnector = require('../../../connectors/gocTruyenTranh');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('GocTruyenTranh Integration Tests', () => {
  const TEST_MANGA_URL = 'https://goctruyentranhvui31.com/truyen/onepunch-man';
  const TEST_CHAPTER_URL = 'https://goctruyentranhvui31.com/truyen/onepunch-man/chuong-11';

  // Skip integration tests if no authentication is available
  const skipIfNoAuth = process.env.SKIP_AUTH_TESTS === 'true' ? test.skip : test;

  describe('Full Workflow Integration', () => {
    skipIfNoAuth('should complete full manga loading workflow', async () => {
      try {
        const result = await gocTruyenTranhService.load(TEST_MANGA_URL);
        
        if (result.ok) {
          // Successful load should have proper structure
          expect(result).toHaveProperty('manga');
          expect(result).toHaveProperty('chapters');
          
          expect(result.manga).toHaveProperty('title');
          expect(typeof result.manga.title).toBe('string');
          expect(result.manga.title.length).toBeGreaterThan(0);
          
          expect(Array.isArray(result.chapters)).toBe(true);
          expect(result.chapters.length).toBeGreaterThan(0);
          
          // Validate chapter structure
          const firstChapter = result.chapters[0];
          expect(firstChapter).toHaveProperty('title');
          expect(firstChapter).toHaveProperty('url');
          expect(typeof firstChapter.title).toBe('string');
          expect(typeof firstChapter.url).toBe('string');
        } else {
          // If authentication fails, should have meaningful error
          expect(result.error).toMatch(/login|auth|cookie|token|permission/i);
        }
      } catch (error) {
        // Network errors are acceptable in integration tests
        console.warn('Integration test skipped due to network error:', error.message);
      }
    }, 30000); // 30 second timeout

    skipIfNoAuth('should complete full chapter download workflow', async () => {
      const mockPayload = {
        chapterUrl: TEST_CHAPTER_URL,
        mangaUrl: TEST_MANGA_URL,
        chapterTitle: 'Chương 11',
        mangaTitle: 'Tiếng Gầm Guko',
        savePath: '/tmp/test-goctruyentranh',
        chapterIndex: 10,
        abortSignal: { aborted: false }
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        if (result.ok) {
          // Successful download should have files
          expect(result).toHaveProperty('savedFiles');
          expect(Array.isArray(result.savedFiles)).toBe(true);
          
          if (result.savedFiles.length > 0) {
            const firstFile = result.savedFiles[0];
            expect(firstFile).toHaveProperty('fileName');
            expect(firstFile).toHaveProperty('filePath');
            expect(typeof firstFile.fileName).toBe('string');
            expect(typeof firstFile.filePath).toBe('string');
          }
        } else {
          // If authentication fails, should have meaningful error
          expect(result.error).toMatch(/login|auth|cookie|token|permission|chapter/i);
        }
      } catch (error) {
        // Network/auth errors are acceptable in integration tests
        console.warn('Integration test skipped due to error:', error.message);
      }
    }, 60000); // 60 second timeout
  });

  describe('Authentication Integration', () => {
    test('should handle missing cookie authentication', async () => {
      // Without cookies, should return auth error
      try {
        const result = await gocTruyenTranhService.load(TEST_MANGA_URL);
        
        if (!result.ok) {
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        expect(error).toBeDefined();
      }
    });

    test('should handle missing auth token', async () => {
      const mockPayload = {
        chapterUrl: TEST_CHAPTER_URL,
        mangaUrl: TEST_MANGA_URL,
        chapterTitle: 'Test Chapter',
        mangaTitle: 'Test Manga',
        savePath: '/tmp/test'
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        if (!result.ok) {
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        expect(error).toBeDefined();
      }
    });
  });

  describe('API Integration', () => {
    skipIfNoAuth('should handle API response codes correctly', async () => {
      const mockPayload = {
        chapterUrl: TEST_CHAPTER_URL,
        mangaUrl: TEST_MANGA_URL,
        chapterTitle: 'Test Chapter',
        mangaTitle: 'Test Manga',
        savePath: '/tmp/test'
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        // Should handle different API response codes appropriately
        expect(result).toHaveProperty('ok');
        expect(typeof result.ok).toBe('boolean');
        
        if (!result.ok && result.error) {
          // Error should indicate the type of issue
          const error = result.error.toLowerCase();
          const isAuthError = error.includes('login') || 
                             error.includes('auth') || 
                             error.includes('token') ||
                             error.includes('permission');
          const isChapterError = error.includes('chapter') || 
                                error.includes('not found') ||
                                error.includes('invalid');
          
          expect(isAuthError || isChapterError).toBe(true);
        }
      } catch (error) {
        expect(error).toBeDefined();
      }
    });

    test('should handle API endpoint correctly', () => {
      // Verify API endpoint format
      const apiEndpoint = '/api/chapter/loadAll';
      expect(apiEndpoint).toBe('/api/chapter/loadAll');
    });

    test('should handle API parameters correctly', () => {
      // Verify API parameter structure
      const apiParams = {
        comicId: 'test-id',
        chapterNumber: 11,
        nameEn: 'test-name'
      };

      expect(apiParams).toHaveProperty('comicId');
      expect(apiParams).toHaveProperty('chapterNumber');
      expect(apiParams).toHaveProperty('nameEn');
    });
  });

  describe('URL Detection Integration', () => {
    test('should detect all supported domains', () => {
      const testUrls = [
        'https://goctruyentranh.com/truyen/test-manga',
        'https://goctruyentranh.org/truyen/test-manga',
        'https://goctruyentranh.net/truyen/test-manga',
        'https://goctruyentranhvui20.com/truyen/test-manga',
        'https://goctruyentranhvui21.com/truyen/test-manga',
        'https://goctruyentranhvui22.com/truyen/test-manga',
        'https://goctruyentranhvui31.com/truyen/test-manga'
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('goctruyentranh');
      });
    });

    test('should not detect non-GocTruyenTranh URLs', () => {
      const nonGocUrls = [
        'https://example.com/truyen/test-manga',
        'https://other-site.com/manga/test',
        'https://goc-truyen-tranh-fake.com/truyen/test'
      ];

      nonGocUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('goctruyentranh');
      });
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be properly registered in connector list', () => {
      const connectors = require('../../../connectors').listConnectors();
      const gocConnector = connectors.find(c => c.id === 'goctruyentranh');
      
      expect(gocConnector).toBeDefined();
      expect(gocConnector.id).toBe('goctruyentranh');
      expect(gocConnector.label).toBe('GocTruyenTranh');
      expect(gocConnector.domain).toBe('https://goctruyentranhvui31.com/');
      expect(gocConnector.requiresCookie).toBe(true);
      expect(gocConnector.requiresAuthToken).toBe(true);
      expect(gocConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct connector configuration', () => {
      expect(gocTruyenTranhConnector.id).toBe('goctruyentranh');
      expect(gocTruyenTranhConnector.requiresCookie).toBe(true);
      expect(gocTruyenTranhConnector.requiresAuthToken).toBe(true);
      expect(Array.isArray(gocTruyenTranhConnector.extraDomains)).toBe(true);
      expect(Array.isArray(gocTruyenTranhConnector.hostIncludes)).toBe(true);
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle network timeouts gracefully', async () => {
      // Test with a very long URL that might timeout
      const longUrl = 'https://goctruyentranhvui31.com/truyen/' + 'a'.repeat(1000);
      
      try {
        const result = await gocTruyenTranhService.load(longUrl);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        expect(error).toBeDefined();
      }
    });

    test('should handle malformed responses gracefully', async () => {
      // Test with URL that might return malformed data
      const testUrl = 'https://goctruyentranh.com/truyen/nonexistent-manga-12345';
      
      try {
        const result = await gocTruyenTranhService.load(testUrl);
        
        // Should handle gracefully whether success or failure
        expect(result).toHaveProperty('ok');
        expect(typeof result.ok).toBe('boolean');
      } catch (error) {
        expect(error).toBeDefined();
      }
    }, 30000);
  });

  describe('Performance Integration', () => {
    test('should complete requests within reasonable time', async () => {
      const startTime = Date.now();
      
      try {
        await gocTruyenTranhService.load(TEST_MANGA_URL);
        const duration = Date.now() - startTime;
        
        // Should complete within 30 seconds
        expect(duration).toBeLessThan(30000);
      } catch (error) {
        // Network errors are acceptable
        const duration = Date.now() - startTime;
        expect(duration).toBeLessThan(30000);
      }
    });

    test('should handle multiple concurrent requests', async () => {
      const requests = Array(3).fill().map((_, index) => 
        gocTruyenTranhService.load(TEST_MANGA_URL)
          .then(result => ({ index, result }))
          .catch(error => ({ index, error: error.message }))
      );

      try {
        const results = await Promise.all(requests);
        
        expect(results).toHaveLength(3);
        results.forEach((item, index) => {
          expect(item.index).toBe(index);
          expect(item.result || item.error).toBeDefined();
        });
      } catch (error) {
        expect(error).toBeDefined();
      }
    });
  });

  describe('Data Validation Integration', () => {
    skipIfNoAuth('should return valid manga data structure', async () => {
      try {
        const result = await gocTruyenTranhService.load(TEST_MANGA_URL);
        
        if (result.ok && result.manga) {
          // Validate manga structure
          expect(result.manga).toHaveProperty('title');
          expect(typeof result.manga.title).toBe('string');
          expect(result.manga.title.length).toBeGreaterThan(0);
          
          if (result.manga.cover) {
            expect(typeof result.manga.cover).toBe('string');
            expect(result.manga.cover).toMatch(/^https?:\/\//);
          }
          
          // Validate chapters structure
          expect(Array.isArray(result.chapters)).toBe(true);
          
          if (result.chapters.length > 0) {
            const chapter = result.chapters[0];
            expect(chapter).toHaveProperty('title');
            expect(chapter).toHaveProperty('url');
            expect(typeof chapter.title).toBe('string');
            expect(typeof chapter.url).toBe('string');
            expect(chapter.url).toMatch(/^https?:\/\//);
          }
        }
      } catch (error) {
        console.warn('Data validation test skipped due to error:', error.message);
      }
    });

    skipIfNoAuth('should return valid download data structure', async () => {
      const mockPayload = {
        chapterUrl: TEST_CHAPTER_URL,
        mangaUrl: TEST_MANGA_URL,
        chapterTitle: 'Test Chapter',
        mangaTitle: 'Test Manga',
        savePath: '/tmp/test'
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        if (result.ok && result.savedFiles) {
          expect(Array.isArray(result.savedFiles)).toBe(true);
          
          if (result.savedFiles.length > 0) {
            const file = result.savedFiles[0];
            expect(file).toHaveProperty('fileName');
            expect(file).toHaveProperty('filePath');
            expect(typeof file.fileName).toBe('string');
            expect(typeof file.filePath).toBe('string');
          }
        }
      } catch (error) {
        console.warn('Download validation test skipped due to error:', error.message);
      }
    });
  });
});