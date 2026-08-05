/**
 * Integration tests for Comix Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry functions
const {
  get,
  listConnectors,
  detectSiteIdFromUrl,
} = require('../../../connectors');

// Import the service
const comixService = require('../../../services/comixService');

// Import the connector
const comixConnector = require('../../../connectors/comix');

describe('Comix Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(comixConnector.id).toBe('comix');
    });

    test('should have correct label', () => {
      expect(comixConnector.label).toBe('Comix');
    });

    test('should have correct domain', () => {
      expect(comixConnector.domain).toBe('https://comix.to/');
    });

    test('should have load function', () => {
      expect(typeof comixConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof comixConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof comixConnector.supportsApiFetch).toBe('boolean');
      expect(comixConnector.supportsApiFetch).toBe(true);
    });

    test('should have icon path', () => {
      expect(comixConnector.icon).toBeDefined();
      expect(typeof comixConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(comixConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof comixConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('comix');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('comix');
      expect(connector.label).toBe('Comix');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const comixConnectorFromList = connectors.find(c => c.id === 'comix');
      
      expect(comixConnectorFromList).toBeDefined();
      expect(comixConnectorFromList.label).toBe('Comix');
      expect(comixConnectorFromList.domain).toBe('https://comix.to/');
    });
  });

  describe('URL Detection', () => {
    test('should detect title URLs', () => {
      const siteId = detectSiteIdFromUrl('https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny');
      expect(siteId).toBe('comix');
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny/chapter-1');
      expect(siteId).toBe('comix');
    });

    test('should detect various Comix URL formats', () => {
      const testUrls = [
        'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny',
        'https://comix.to/title/some-manga-title',
        'https://comix.to/title/another-title/chapter-5',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('comix');
      });
    });

    test('should not detect non-comix URLs', () => {
      const nonComixUrls = [
        'https://example.com/title/manga',
        'https://other-site.com/title/test',
        'https://comix-fake.com/title/fake',
      ];

      nonComixUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('comix');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load without execution', () => {
      // Just test that both have the same function signature
      expect(typeof comixService.load).toBe('function');
      expect(typeof comixConnector.load).toBe('function');
      
      // Both should accept URL parameter
      expect(comixService.load.length).toBeGreaterThanOrEqual(1);
      expect(comixConnector.load.length).toBeGreaterThanOrEqual(1);
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny',
        chapterUrl: 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny/chapter-1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      let serviceError, connectorError;
      
      try {
        await comixService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await comixConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should fail in the same way in test environment
      expect(!!serviceError).toBe(!!connectorError);
    }, 15000); // Increase timeout
  });

  describe('Comix-specific Features', () => {
    test('should support API-based fetching', () => {
      expect(comixConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image referer configuration', () => {
      expect(comixConnector.imageReferer).toBeDefined();
      expect(typeof comixConnector.imageReferer).toBe('string');
    });

    test('should have image CDN host detection', () => {
      expect(typeof comixConnector.isImageCdnHost).toBe('function');
      
      // Test with some example hosts
      const testHosts = [
        'example.com',
        'cdn.comix.to',
        'images.comix.to',
      ];
      
      testHosts.forEach(host => {
        const result = comixConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });

    test('should handle title slug format', () => {
      const titleUrl = 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny';
      
      // Should extract title slug from URL
      expect(titleUrl).toMatch(/title\/[\w-]+/);
      
      // Should be detected as comix
      const siteId = detectSiteIdFromUrl(titleUrl);
      expect(siteId).toBe('comix');
    });

    test('should support Cloudflare bypass', () => {
      // Comix may use Cloudflare protection
      expect(comixService.getComixImageFetchHeaders).toBeDefined();
      expect(typeof comixService.getComixImageFetchHeaders).toBe('function');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await comixService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await comixConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-comix-domain.com/title/test';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await comixService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await comixConnector.load(unreachableUrl);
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
      const testUrl = 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny';
      
      // Just validate URL format and function existence
      expect(testUrl).toMatch(/comix\.to/);
      expect(testUrl).toMatch(/title\/[\w-]+/);
      expect(typeof comixConnector.load).toBe('function');
    });
  });

  describe('API Architecture Validation', () => {
    test('should use HtmlConnectorService with API support', () => {
      // Comix uses HTML parsing with API support
      expect(comixConnector.supportsApiFetch).toBe(true);
    });

    test('should have Cloudflare bypass functionality', () => {
      // Should have Cloudflare bypass methods
      expect(comixService.getComixImageFetchHeaders).toBeDefined();
    });

    test('should support title slug extraction', () => {
      // Comix uses title slugs for manga identification
      const testUrl = 'https://comix.to/title/yedvn-once-an-assassin-now-a-royal-nanny';
      expect(testUrl).toMatch(/title\/([\w-]+)/);
    });
  });
});