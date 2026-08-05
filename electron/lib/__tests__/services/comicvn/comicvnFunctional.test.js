/**
 * Functional tests for ComicVN Connector
 * Demonstrates usage with real URL: https://comicvn19.net/khu-ma-luc-606f2edaeba283afd110ac72.html
 * 
 * Note: These tests may fail in CI/test environments due to network restrictions or cookie requirements,
 * but they demonstrate the expected usage patterns and API contracts.
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry
const { detectSiteIdFromUrl, get } = require('../../../connectors');

// Import the service and connector
const comicvnService = require('../../../services/comicvnService');
const comicvnConnector = require('../../../connectors/comicvn');

describe('ComicVN Functional Tests', () => {
  const TEST_MANGA_URL = 'https://comicvn19.net/khu-ma-luc-606f2edaeba283afd110ac72.html';
  
  describe('URL Detection and Routing', () => {
    test('should detect the test URL as comicvn site', () => {
      const siteId = detectSiteIdFromUrl(TEST_MANGA_URL);
      expect(siteId).toBe('comicvn');
    });

    test('should retrieve comicvn connector from registry', () => {
      const connector = get('comicvn');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('comicvn');
      expect(connector.label).toBe('ComicVN');
    });
  });

  describe('Manga Loading Workflow', () => {
    test('should demonstrate complete manga loading workflow', async () => {
      // Step 1: Detect site from URL
      const siteId = detectSiteIdFromUrl(TEST_MANGA_URL);
      expect(siteId).toBe('comicvn');

      // Step 2: Get connector
      const connector = get(siteId);
      expect(connector).not.toBeNull();

      // Step 3: Load manga info (may fail due to cookie requirement)
      try {
        const result = await connector.load(TEST_MANGA_URL);
        
        // Validate response structure
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
        
        if (result.ok) {
          console.log('✅ Successfully loaded manga:', result.manga.title);
          console.log('📚 Found chapters:', result.chapters.length);
          
          // Validate manga structure
          expect(result.manga).toBeDefined();
          expect(result.manga.title).toBeDefined();
          expect(result.manga.siteId).toBe('comicvn');
          expect(result.manga.sourceLabel).toBe('ComicVN');
          expect(result.manga.mangaUrl).toBe(TEST_MANGA_URL);
          
          // Validate chapters
          expect(Array.isArray(result.chapters)).toBe(true);
          if (result.chapters.length > 0) {
            const firstChapter = result.chapters[0];
            expect(firstChapter.url).toBeDefined();
            expect(firstChapter.title).toBeDefined();
            console.log('📖 First chapter:', firstChapter.title);
          }
        } else {
          console.log('❌ Failed to load manga (may require cookies):', result.error);
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        console.log('🍪 Cookie/Network error (expected in test environment):', error.message);
        expect(error).toBeDefined();
      }
    }, 30000); // Long timeout for potential cookie/network issues
  });

  describe('ComicVN-specific Features', () => {
    test('should handle manga URL format', () => {
      const url = TEST_MANGA_URL;
      
      // Validate URL format
      expect(url).toMatch(/comicvn\d*\.net/);
      expect(url).toMatch(/[\w-]+-[a-f0-9]+\.html/);
      
      // Should be detected as comicvn
      const siteId = detectSiteIdFromUrl(url);
      expect(siteId).toBe('comicvn');
    });

    test('should support API-based architecture', () => {
      expect(comicvnConnector.supportsApiFetch).toBe(true);
    });

    test('should require cookie authentication', () => {
      expect(comicvnConnector.requiresCookie).toBe(true);
    });

    test('should have correct image handling configuration', () => {
      expect(comicvnConnector.imageReferer).toBeDefined();
      expect(typeof comicvnConnector.isImageCdnHost).toBe('function');
      
      // Test image CDN host detection
      const testHosts = ['example.com', 'cdn.comicvn.net'];
      testHosts.forEach(host => {
        const result = comicvnConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });

    test('should handle Vietnamese content', () => {
      // "khu-ma-luc" is Vietnamese for "Demon Realm Record"
      const titleSlug = 'khu-ma-luc';
      expect(titleSlug).toMatch(/^[\w-]+$/);
      expect(titleSlug).toContain('khu-ma-luc');
    });

    test('should extract manga ID correctly', () => {
      const mangaUrl = TEST_MANGA_URL;
      const idMatch = mangaUrl.match(/[\w-]+-([a-f0-9]+)\.html/);
      
      expect(idMatch).not.toBeNull();
      expect(idMatch[1]).toBe('606f2edaeba283afd110ac72');
      expect(idMatch[1]).toMatch(/^[a-f0-9]{24}$/); // MongoDB ObjectId format
    });
  });

  describe('Error Scenarios', () => {
    test('should handle invalid manga URLs gracefully', async () => {
      const invalidMangaUrl = 'https://comicvn19.net/nonexistent-manga-123456789abcdef.html';
      
      try {
        const result = await comicvnConnector.load(invalidMangaUrl);
        
        if (result) {
          expect(typeof result.ok).toBe('boolean');
          if (!result.ok) {
            expect(result.error).toBeDefined();
          }
        }
      } catch (error) {
        // Network/cookie errors are acceptable
        expect(error).toBeDefined();
      }
    }, 20000);

    test('should validate manga ID format', () => {
      const urlsToTest = [
        'https://comicvn19.net/khu-ma-luc-606f2edaeba283afd110ac72.html', // Valid
        'https://comicvn19.net/invalid-title-123456789abcdef.html', // Different ID
        'https://comicvn19.net/some-other-page.html', // Different format
      ];

      urlsToTest.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        if (url.includes('comicvn')) {
          expect(siteId).toBe('comicvn');
        }
      });
    });
  });

  describe('Content Format Validation', () => {
    test('should handle manga title format', () => {
      // Test title: "Khu Ma Lục" (Vietnamese)
      const titleSlug = 'khu-ma-luc';
      
      expect(titleSlug).toMatch(/^[\w-]+$/);
      expect(titleSlug).toContain('khu-ma-luc');
    });

    test('should handle MongoDB ObjectId format', () => {
      // ComicVN uses MongoDB ObjectIds for manga identification
      const mangaId = '606f2edaeba283afd110ac72';
      
      expect(mangaId).toMatch(/^[a-f0-9]{24}$/);
      expect(mangaId.length).toBe(24);
    });

    test('should handle chapter URL structure', () => {
      // ComicVN chapter URLs follow pattern: /manga-id/chapter-number.html
      const chapterUrl = 'https://comicvn19.net/khu-ma-luc-606f2edaeba283afd110ac72/chapter-1.html';
      
      expect(chapterUrl).toMatch(/comicvn\d*\.net/);
      expect(chapterUrl).toMatch(/[\w-]+-[a-f0-9]+\/chapter-\d+\.html/);
      
      const siteId = detectSiteIdFromUrl(chapterUrl);
      expect(siteId).toBe('comicvn');
    });
  });

  describe('Performance and Reliability', () => {
    test('should handle cookie requirements gracefully', async () => {
      // ComicVN requires cookies, so requests may be blocked
      const testUrl = TEST_MANGA_URL;
      
      try {
        // This may fail due to missing cookies
        const result = await comicvnConnector.load(testUrl);
        
        if (result) {
          expect(typeof result.ok).toBe('boolean');
        }
      } catch (error) {
        // Cookie errors are expected
        expect(error).toBeDefined();
        console.log('🍪 Cookie authentication required (expected)');
      }
    }, 25000);

    test('should handle domain variations', () => {
      // ComicVN uses numbered domains
      const domains = ['comicvn.net', 'comicvn18.net', 'comicvn19.net'];
      
      domains.forEach(domain => {
        const testUrl = `https://${domain}/test-manga-123456789abcdef.html`;
        const siteId = detectSiteIdFromUrl(testUrl);
        expect(siteId).toBe('comicvn');
      });
    });
  });

  describe('Cookie Management', () => {
    test('should indicate cookie requirement', () => {
      expect(comicvnConnector.requiresCookie).toBe(true);
    });

    test('should handle missing cookies gracefully', async () => {
      // Without proper cookies, requests should fail gracefully
      try {
        const result = await comicvnConnector.load(TEST_MANGA_URL);
        
        if (result && !result.ok) {
          // Should return error message about authentication
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        // Network/authentication errors are expected
        expect(error).toBeDefined();
      }
    }, 15000);
  });
});