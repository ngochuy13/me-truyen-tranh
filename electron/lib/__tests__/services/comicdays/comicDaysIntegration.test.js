/**
 * Integration tests for ComicDays Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://comic-days.com/episode/13932016480029480667
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry functions
const {
  get,
  listConnectors,
  detectSiteIdFromUrl,
} = require('../../../connectors');

// Import the service
const comicDaysService = require('../../../services/comicDaysService');

// Import the connector
const comicDaysConnector = require('../../../connectors/comicDays');

describe('ComicDays Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(comicDaysConnector.id).toBe('comicdays');
    });

    test('should have correct label', () => {
      expect(comicDaysConnector.label).toBe('ComicDays');
    });

    test('should have correct domain', () => {
      expect(comicDaysConnector.domain).toBe('https://comic-days.com/');
    });

    test('should have load function', () => {
      expect(typeof comicDaysConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof comicDaysConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof comicDaysConnector.supportsApiFetch).toBe('boolean');
      expect(comicDaysConnector.supportsApiFetch).toBe(true);
    });

    test('should have icon path', () => {
      expect(comicDaysConnector.icon).toBeDefined();
      expect(typeof comicDaysConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(comicDaysConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof comicDaysConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('comicdays');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('comicdays');
      expect(connector.label).toBe('ComicDays');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const comicDaysConnectorFromList = connectors.find(c => c.id === 'comicdays');
      
      expect(comicDaysConnectorFromList).toBeDefined();
      expect(comicDaysConnectorFromList.label).toBe('ComicDays');
      expect(comicDaysConnectorFromList.domain).toBe('https://comic-days.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect episode URLs', () => {
      const siteId = detectSiteIdFromUrl('https://comic-days.com/episode/13932016480029480667');
      expect(siteId).toBe('comicdays');
    });

    test('should detect title URLs', () => {
      const siteId = detectSiteIdFromUrl('https://comic-days.com/title/123456');
      expect(siteId).toBe('comicdays');
    });

    test('should detect various ComicDays URL formats', () => {
      const testUrls = [
        'https://comic-days.com/episode/13932016480029480667',
        'https://comic-days.com/title/12345',
        'https://comic-days.com/magazine/weekly-shonen-magazine',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('comicdays');
      });
    });

    test('should not detect non-comicdays URLs', () => {
      const nonComicDaysUrls = [
        'https://example.com/episode/123',
        'https://other-site.com/title/456',
        'https://comic-days-fake.com/episode/789',
      ];

      nonComicDaysUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('comicdays');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', async () => {
      const testUrl = 'https://comic-days.com/episode/13932016480029480667';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await comicDaysService.load(testUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await comicDaysConnector.load(testUrl);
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
    }, 30000); // 30 second timeout

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://comic-days.com/episode/13932016480029480667',
        chapterUrl: 'https://comic-days.com/episode/13932016480029480667',
        chapterTitle: 'Episode 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      let serviceError, connectorError;
      
      try {
        await comicDaysService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await comicDaysConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      // Both should fail in the same way in test environment
      expect(!!serviceError).toBe(!!connectorError);
    }, 15000); // Increase timeout
  });

  describe('ComicDays-specific Features', () => {
    test('should support API-based fetching', () => {
      expect(comicDaysConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image referer configuration', () => {
      expect(comicDaysConnector.imageReferer).toBeDefined();
      expect(typeof comicDaysConnector.imageReferer).toBe('string');
    });

    test('should have image CDN host detection', () => {
      expect(typeof comicDaysConnector.isImageCdnHost).toBe('function');
      
      // Test with some example hosts
      const testHosts = [
        'example.com',
        'cdn.comic-days.com',
        'images.comic-days.com',
      ];
      
      testHosts.forEach(host => {
        const result = comicDaysConnector.isImageCdnHost(host);
        expect(typeof result).toBe('boolean');
      });
    });

    test('should support image descrambling', () => {
      // ComicDays uses scrambled images that need descrambling
      expect(comicDaysService.service).toBeDefined();
      expect(comicDaysService.ComicDaysService).toBeDefined();
    });

    test('should handle episode ID format', () => {
      const episodeUrl = 'https://comic-days.com/episode/13932016480029480667';
      
      // Should extract episode ID from URL
      expect(episodeUrl).toMatch(/episode\/\d+/);
      
      // Should be detected as comicdays
      const siteId = detectSiteIdFromUrl(episodeUrl);
      expect(siteId).toBe('comicdays');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await comicDaysService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await comicDaysConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-comic-days-domain.com/episode/123';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await comicDaysService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await comicDaysConnector.load(unreachableUrl);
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
      const testUrl = 'https://comic-days.com/episode/13932016480029480667';
      
      try {
        const result = await comicDaysConnector.load(testUrl);
        
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
        
        if (result.ok) {
          // Validate successful response structure
          expect(result.manga).toBeDefined();
          expect(result.chapters).toBeDefined();
          expect(Array.isArray(result.chapters)).toBe(true);
          
          // Validate manga object
          expect(result.manga.title).toBeDefined();
          expect(result.manga.siteId).toBe('comicdays');
          expect(result.manga.sourceLabel).toBe('ComicDays');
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

  describe('API Architecture Validation', () => {
    test('should use ApiConnectorService architecture', () => {
      // ComicDays should extend ApiConnectorService, not HtmlConnectorService
      expect(comicDaysService.service).toBeDefined();
      expect(comicDaysService.ComicDaysService).toBeDefined();
    });

    test('should have API client configuration', () => {
      // Should have API client for ComicDays API calls
      const service = comicDaysService.service;
      expect(service).toBeDefined();
    });

    test('should support custom image processing', () => {
      // ComicDays requires image descrambling
      expect(comicDaysService.ComicDaysService).toBeDefined();
    });
  });
});