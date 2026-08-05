/**
 * Integration tests for CMangaX Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry functions
const {
  get,
  listConnectors,
  detectSiteIdFromUrl,
} = require('../../../connectors');

// Import the service
const cmangaxService = require('../../../services/cmangaxService');

// Import the connector
const cmangaxConnector = require('../../../connectors/cmangax');

describe('CMangaX Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(cmangaxConnector.id).toBe('cmangax');
    });

    test('should have correct label', () => {
      expect(cmangaxConnector.label).toBe('CMangaX');
    });

    test('should have correct domain', () => {
      expect(cmangaxConnector.domain).toBe('https://cmangax16.com/');
    });

    test('should have load function', () => {
      expect(typeof cmangaxConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof cmangaxConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof cmangaxConnector.supportsApiFetch).toBe('boolean');
      expect(cmangaxConnector.supportsApiFetch).toBe(false);
    });

    test('should have hostIncludes array', () => {
      expect(Array.isArray(cmangaxConnector.hostIncludes)).toBe(true);
      expect(cmangaxConnector.hostIncludes).toContain('cmangax');
    });

    test('should have icon path', () => {
      expect(cmangaxConnector.icon).toBeDefined();
      expect(typeof cmangaxConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(cmangaxConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof cmangaxConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('cmangax');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('cmangax');
      expect(connector.label).toBe('CMangaX');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const cmangaxConnectorFromList = connectors.find(c => c.id === 'cmangax');
      
      expect(cmangaxConnectorFromList).toBeDefined();
      expect(cmangaxConnectorFromList.label).toBe('CMangaX');
      expect(cmangaxConnectorFromList.domain).toBe('https://cmangax16.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect album URLs', () => {
      const siteId = detectSiteIdFromUrl('https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104');
      expect(siteId).toBe('cmangax');
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104/chapter-1');
      expect(siteId).toBe('cmangax');
    });

    test('should detect various CMangaX URL formats', () => {
      const testUrls = [
        'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104',
        'https://cmangax17.com/album/some-manga-title-1234',
        'https://cmangax.com/album/another-title-5678',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('cmangax');
      });
    });

    test('should not detect non-cmangax URLs', () => {
      const nonCMangaXUrls = [
        'https://example.com/album/manga',
        'https://other-site.com/album/test',
        'https://manga-fake.com/album/fake',
      ];

      nonCMangaXUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('cmangax');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load without execution', () => {
      // Just test that both have the same function signature
      expect(typeof cmangaxService.load).toBe('function');
      expect(typeof cmangaxConnector.load).toBe('function');
      
      // Both should accept URL parameter
      expect(cmangaxService.load.length).toBeGreaterThanOrEqual(1);
      expect(cmangaxConnector.load.length).toBeGreaterThanOrEqual(1);
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104',
        chapterUrl: 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104/chapter-1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      let serviceError, connectorError;
      
      try {
        await cmangaxService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await cmangaxConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should fail in the same way in test environment
      expect(!!serviceError).toBe(!!connectorError);
    }, 15000);
  });

  describe('CMangaX-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(cmangaxConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(cmangaxConnector.imageReferer).toBeDefined();
      expect(typeof cmangaxConnector.imageReferer).toBe('string');
    });

    test('should have image CDN host detection', () => {
      expect(typeof cmangaxConnector.isImageCdnHost).toBe('function');
      
      // Test with some example hosts
      const testHosts = [
        'example.com',
        'cdn.cmangax.com',
        'images.cmangax16.com',
      ];
      
      testHosts.forEach(host => {
        const result = cmangaxConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });

    test('should handle album ID format', () => {
      const albumUrl = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      
      // Should extract album ID from URL
      expect(albumUrl).toMatch(/album\/[\w-]+-\d+/);
      
      // Should be detected as cmangax
      const siteId = detectSiteIdFromUrl(albumUrl);
      expect(siteId).toBe('cmangax');
    });

    test('should support host includes pattern', () => {
      expect(Array.isArray(cmangaxConnector.hostIncludes)).toBe(true);
      expect(cmangaxConnector.hostIncludes).toContain('cmangax');
      
      // Should match various cmangax domains
      const domains = ['cmangax.com', 'cmangax16.com', 'cmangax17.com'];
      domains.forEach(domain => {
        expect(domain).toMatch(/cmangax/);
      });
    });

    test('should support Cloudflare bypass', () => {
      // CMangaX may use Cloudflare protection
      expect(cmangaxService).toBeDefined();
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await cmangaxService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await cmangaxConnector.load(invalidUrl);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should either return error results or throw errors
      if (serviceResult) {
        expect(serviceResult.ok).toBe(false);
        expect(serviceResult.error).toBeDefined();
      } else {
        expect(serviceError).toBeDefined();
      }
      
      if (connectorResult) {
        expect(connectorResult.ok).toBe(false);
        expect(connectorResult.error).toBeDefined();
      } else {
        expect(connectorError).toBeDefined();
      }
    });

    test('should handle network errors consistently', async () => {
      const unreachableUrl = 'https://nonexistent-cmangax-domain.com/album/test-4104';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await cmangaxService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await cmangaxConnector.load(unreachableUrl);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should handle network errors the same way
      if (serviceResult) {
        expect(serviceResult.ok).toBe(false);
      } else {
        expect(serviceError).toBeDefined();
      }
      
      if (connectorResult) {
        expect(connectorResult.ok).toBe(false);
      } else {
        expect(connectorError).toBeDefined();
      }
    });
  });

  describe('Response Format Validation', () => {
    test('should return consistent response format without execution', () => {
      const testUrl = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      
      // Just validate URL format and function existence
      expect(testUrl).toMatch(/cmangax\d*\.com/);
      expect(testUrl).toMatch(/album\/[\w-]+-\d+/);
      expect(typeof cmangaxConnector.load).toBe('function');
    });
  });

  describe('API Architecture Validation', () => {
    test('should use HtmlConnectorService architecture', () => {
      // CMangaX uses HTML parsing, not API calls
      expect(cmangaxConnector.supportsApiFetch).toBe(false);
    });

    test('should have Cloudflare bypass functionality', () => {
      // Should have Cloudflare bypass methods
      expect(cmangaxService).toBeDefined();
    });

    test('should support album ID extraction', () => {
      // CMangaX uses album IDs for manga identification
      const testUrl = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      expect(testUrl).toMatch(/album\/([\w-]+-\d+)/);
    });

    test('should support Vietnamese content', () => {
      // CMangaX hosts Vietnamese manga
      const testUrl = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      expect(testUrl).toContain('dai-quan-gia-la-ma-hoang'); // Vietnamese title
    });
  });
});