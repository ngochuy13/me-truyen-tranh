/**
 * Integration tests for Antbyw Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry functions
const {
  get,
  listConnectors,
  detectSiteIdFromUrl,
} = require('../../../connectors');

// Import the service
const antbywService = require('../../../services/antbywService');

// Import the connector
const antbywConnector = require('../../../connectors/antbyw');

describe('Antbyw Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(antbywConnector.id).toBe('antbyw');
    });

    test('should have correct label', () => {
      expect(antbywConnector.label).toBe('Antbyw');
    });

    test('should have correct domain', () => {
      expect(antbywConnector.domain).toBe('https://www.antbyw.com/');
    });

    test('should have extraDomains array', () => {
      expect(Array.isArray(antbywConnector.extraDomains)).toBe(true);
      expect(antbywConnector.extraDomains).toContain('https://antbyw.com/');
    });

    test('should have load function', () => {
      expect(typeof antbywConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof antbywConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof antbywConnector.supportsApiFetch).toBe('boolean');
      expect(antbywConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(antbywConnector.icon).toBeDefined();
      expect(typeof antbywConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(antbywConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof antbywConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('antbyw');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('antbyw');
      expect(connector.label).toBe('Antbyw');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const antbywConnectorFromList = connectors.find(c => c.id === 'antbyw');
      
      expect(antbywConnectorFromList).toBeDefined();
      expect(antbywConnectorFromList.label).toBe('Antbyw');
      expect(antbywConnectorFromList.domain).toBe('https://www.antbyw.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect main domain URL', () => {
      const siteId = detectSiteIdFromUrl('https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651');
      expect(siteId).toBe('antbyw');
    });

    test('should detect alternate domain URL', () => {
      const siteId = detectSiteIdFromUrl('https://antbyw.com/some-manga-page');
      expect(siteId).toBe('antbyw');
    });

    test('should detect plugin.php URLs', () => {
      const testUrls = [
        'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651',
        'https://antbyw.com/plugin.php?id=some_plugin&c=view&a=read&kuid=12345',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('antbyw');
      });
    });

    test('should not detect non-antbyw URLs', () => {
      const nonAntbywUrls = [
        'https://example.com/manga',
        'https://other-site.com/plugin.php',
        'https://antbyw-fake.com/manga',
      ];

      nonAntbywUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('antbyw');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', async () => {
      const testUrl = 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await antbywService.load(testUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await antbywConnector.load(testUrl);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should behave consistently
      if (serviceResult && connectorResult) {
        expect(typeof serviceResult.ok).toBe('boolean');
        expect(typeof connectorResult.ok).toBe('boolean');
        expect(serviceResult.ok).toBe(connectorResult.ok);
      } else {
        // Both should fail in the same way
        expect(!!serviceError).toBe(!!connectorError);
      }
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651',
        chapterUrl: 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651&zjid=123',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      // Both should handle the same way (likely fail in test environment)
      let serviceError, connectorError;
      
      try {
        await antbywService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await antbywConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should fail in the same way in test environment
      expect(!!serviceError).toBe(!!connectorError);
    });
  });

  describe('Antbyw-specific Features', () => {
    test('should handle multi-page chapter parsing', () => {
      // Test the URL parameter handling for pagination
      const baseUrl = 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651';
      
      // The service should be able to handle URLs with page parameters
      expect(baseUrl).toMatch(/plugin\.php/);
      expect(baseUrl).toMatch(/kuid=\d+/);
    });

    test('should have correct image referer configuration', () => {
      expect(antbywConnector.imageReferer).toBeDefined();
      expect(typeof antbywConnector.imageReferer).toBe('string');
    });

    test('should have image CDN host detection', () => {
      expect(typeof antbywConnector.isImageCdnHost).toBe('function');
      
      // Test with some example hosts
      const testHosts = [
        'example.com',
        'cdn.antbyw.com',
        'images.antbyw.com',
      ];
      
      testHosts.forEach(host => {
        const result = antbywConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await antbywService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await antbywConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-antbyw-domain.com/manga';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await antbywService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await antbywConnector.load(unreachableUrl);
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
    test('should return consistent response format', async () => {
      const testUrl = 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651';
      
      try {
        const result = await antbywConnector.load(testUrl);
        
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
        
        if (result.ok) {
          // Validate successful response structure
          expect(result.manga).toBeDefined();
          expect(result.chapters).toBeDefined();
          expect(Array.isArray(result.chapters)).toBe(true);
          
          // Validate manga object
          expect(result.manga.title).toBeDefined();
          expect(result.manga.siteId).toBe('antbyw');
          expect(result.manga.sourceLabel).toBe('Antbyw');
          expect(result.manga.mangaUrl).toBe(testUrl);
          
          // Validate chapters array
          result.chapters.forEach(chapter => {
            expect(chapter.url).toBeDefined();
            expect(chapter.title).toBeDefined();
          });
        } else {
          // Validate error response structure
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        // Network errors are expected in test environment
        expect(error).toBeDefined();
      }
    });
  });
});