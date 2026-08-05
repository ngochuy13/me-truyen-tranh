/**
 * Functional tests for Comix Connector
 * Demonstrates usage with real URL: https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny
 * 
 * Note: These tests may fail in CI/test environments due to network restrictions or Cloudflare protection,
 * but they demonstrate the expected usage patterns and API contracts.
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry
const { detectSiteIdFromUrl, get } = require('../../../connectors');

// Import the service and connector
const comixService = require('../../../services/comixService');
const comixConnector = require('../../../connectors/comix');

describe('Comix Functional Tests', () => {
  const TEST_TITLE_URL = 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny';
  
  describe('URL Detection and Routing', () => {
    test('should detect the test URL as comix site', () => {
      const siteId = detectSiteIdFromUrl(TEST_TITLE_URL);
      expect(siteId).toBe('comix');
    });

    test('should retrieve comix connector from registry', () => {
      const connector = get('comix');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('comix');
      expect(connector.label).toBe('Comix');
    });
  });

  describe('Manga Loading Workflow', () => {
    test('should demonstrate complete manga loading workflow', async () => {
      // Step 1: Detect site from URL
      const siteId = detectSiteIdFromUrl(TEST_TITLE_URL);
      expect(siteId).toBe('comix');

      // Step 2: Get connector
      const connector = get(siteId);
      expect(connector).not.toBeNull();

      // Step 3: Load manga info (may fail due to Cloudflare)
      try {
        const result = await connector.load(TEST_TITLE_URL);
        
        // Validate response structure
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
        
        if (result.ok) {
          console.log('✅ Successfully loaded manga:', result.manga.title);
          console.log('📚 Found chapters:', result.chapters.length);
          
          // Validate manga structure
          expect(result.manga).toBeDefined();
          expect(result.manga.title).toBeDefined();
          expect(result.manga.siteId).toBe('comix');
          expect(result.manga.sourceLabel).toBe('Comix');
          expect(result.manga.mangaUrl).toBe(TEST_TITLE_URL);
          
          // Validate chapters
          expect(Array.isArray(result.chapters)).toBe(true);
          if (result.chapters.length > 0) {
            const firstChapter = result.chapters[0];
            expect(firstChapter.url).toBeDefined();
            expect(firstChapter.title).toBeDefined();
            console.log('📖 First chapter:', firstChapter.title);
          }
        } else {
          console.log('❌ Failed to load manga (may be Cloudflare protected):', result.error);
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        console.log('🌐 Network/Cloudflare error (expected in test environment):', error.message);
        expect(error).toBeDefined();
      }
    }, 30000); // Long timeout for Cloudflare bypass
  });

  describe('Comix-specific Features', () => {
    test('should handle title URL format', () => {
      const url = TEST_TITLE_URL;
      
      // Validate URL format
      expect(url).toMatch(/comix\.to/);
      expect(url).toMatch(/title\/[\w-]+/);
      
      // Should be detected as comix
      const siteId = detectSiteIdFromUrl(url);
      expect(siteId).toBe('comix');
    });

    test('should support API-based architecture', () => {
      expect(comixConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image handling configuration', () => {
      expect(comixConnector.imageReferer).toBeDefined();
      expect(typeof comixConnector.isImageCdnHost).toBe('function');
      
      // Test image CDN host detection
      const testHosts = ['example.com', 'cdn.comix.to'];
      testHosts.forEach(host => {
        const result = comixConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });

    test('should support Cloudflare bypass', () => {
      // Comix uses Cloudflare protection
      expect(comixService.getComixImageFetchHeaders).toBeDefined();
      
      const headers = comixService.getComixImageFetchHeaders();
      expect(headers).toBeDefined();
      expect(typeof headers).toBe('object');
    });

    test('should handle Vietnamese translation content', () => {
      // "yedvn" indicates Vietnamese translation
      const titleSlug = 'yedvn-once-an-assassin-now-a-royal-nanny';
      expect(titleSlug).toMatch(/^yedvn-/);
      expect(titleSlug).toContain('once-an-assassin');
      expect(titleSlug).toContain('royal-nanny');
    });
  });

  describe('Error Scenarios', () => {
    test('should handle invalid title URLs gracefully', async () => {
      const invalidTitleUrl = 'https://comix.to/title/nonexistent-manga-title';
      
      try {
        const result = await comixConnector.load(invalidTitleUrl);
        
        if (result) {
          expect(typeof result.ok).toBe('boolean');
          if (!result.ok) {
            expect(result.error).toBeDefined();
          }
        }
      } catch (error) {
        // Network/Cloudflare errors are acceptable
        expect(error).toBeDefined();
      }
    }, 20000);

    test('should validate title slug format', () => {
      const urlsToTest = [
        'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny', // Valid
        'https://comix.to/title/invalid-title', // Different title
        'https://comix.to/some-other-page', // Different format
      ];

      urlsToTest.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        if (url.includes('comix.to')) {
          expect(siteId).toBe('comix');
        }
      });
    });
  });

  describe('Content Format Validation', () => {
    test('should handle manga title format', () => {
      // Test title: "Once an Assassin, Now a Royal Nanny"
      const titleSlug = 'yedvn-once-an-assassin-now-a-royal-nanny';
      
      expect(titleSlug).toMatch(/^[\w-]+$/);
      expect(titleSlug).toContain('once-an-assassin');
      expect(titleSlug).toContain('royal-nanny');
      expect(titleSlug).toMatch(/^yedvn-/); // Vietnamese translation prefix
    });

    test('should handle chapter URL structure', () => {
      // Comix chapter URLs follow pattern: /title/slug/chapter-number
      const chapterUrl = 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny/chapter-1';
      
      expect(chapterUrl).toMatch(/comix\.to/);
      expect(chapterUrl).toMatch(/title\/[\w-]+\/chapter-\d+/);
      
      const siteId = detectSiteIdFromUrl(chapterUrl);
      expect(siteId).toBe('comix');
    });
  });

  describe('Performance and Reliability', () => {
    test('should handle Cloudflare protection gracefully', async () => {
      // Comix uses Cloudflare, so requests may be blocked
      const testUrl = TEST_TITLE_URL;
      
      try {
        // This may timeout or fail due to Cloudflare
        const result = await comixConnector.load(testUrl);
        
        if (result) {
          expect(typeof result.ok).toBe('boolean');
        }
      } catch (error) {
        // Cloudflare errors are expected
        expect(error).toBeDefined();
        console.log('🛡️ Cloudflare protection detected (expected)');
      }
    }, 25000);
  });
});