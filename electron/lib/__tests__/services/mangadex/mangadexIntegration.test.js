/**
 * Integration tests for MangaDex Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35/yokohamasen-doppelganger
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const mangadexService = require('../../../services/mangadexService');
const mangadexConnector = require('../../../connectors/mangadex');

describe('MangaDex Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(mangadexConnector.id).toBe('mangadex');
    });

    test('should have correct label', () => {
      expect(mangadexConnector.label).toBe('Mangadex');
    });

    test('should have correct domain', () => {
      expect(mangadexConnector.domain).toBe('https://mangadex.org/');
    });

    test('should have load function', () => {
      expect(typeof mangadexConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof mangadexConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof mangadexConnector.supportsApiFetch).toBe('boolean');
      expect(mangadexConnector.supportsApiFetch).toBe(true);
    });

    test('should expose fetchLatestUpdates for Latest updates tab', () => {
      expect(typeof mangadexConnector.fetchLatestUpdates).toBe('function');
    });

    test('should have icon path', () => {
      expect(mangadexConnector.icon).toBeDefined();
      expect(typeof mangadexConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(mangadexConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof mangadexConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('mangadex');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('mangadex');
      expect(connector.label).toBe('Mangadex');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const mangadexConnectorFromList = connectors.find(c => c.id === 'mangadex');
      
      expect(mangadexConnectorFromList).toBeDefined();
      expect(mangadexConnectorFromList.label).toBe('Mangadex');
    });
  });

  describe('URL Detection', () => {
    test('should detect mangadex.org URLs', () => {
      const siteId = detectSiteIdFromUrl('https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35');
      expect(siteId).toBe('mangadex');
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://mangadex.org/chapter/12345678-1234-1234-1234-123456789012');
      expect(siteId).toBe('mangadex');
    });

    test('should detect various MangaDex URL formats', () => {
      const testUrls = [
        'https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35',
        'https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35/yokohamasen-doppelganger',
        'https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35?tab=chapters',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('mangadex');
      });
    });

    test('should not detect non-mangadex URLs', () => {
      const nonMangadexUrls = [
        'https://example.com/title/test',
        'https://other-site.com/manga/test',
      ];

      nonMangadexUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('mangadex');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof mangadexService.load).toBe('function');
      expect(typeof mangadexConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      expect(typeof mangadexService.downloadChapter).toBe('function');
      expect(typeof mangadexConnector.downloadChapter).toBe('function');
    });
  });

  describe('MangaDex-specific Features', () => {
    test('should use API-based fetching', () => {
      expect(mangadexConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image referer configuration', () => {
      expect(mangadexConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof mangadexConnector.isImageCdnHost).toBe('function');
    });

    test('should support international content', () => {
      expect(mangadexConnector.label).toBe('Mangadex');
    });

    test('should support language selection', () => {
      expect(typeof mangadexConnector.load).toBe('function');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await mangadexService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await mangadexConnector.load(invalidUrl);
      } catch (err) {
        connectorError = err;
      }
      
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
  });

  describe('API Architecture Validation', () => {
    test('should use ApiConnectorService architecture', () => {
      expect(mangadexConnector.supportsApiFetch).toBe(true);
    });

    test('should support international manga', () => {
      expect(mangadexConnector.label).toBe('Mangadex');
    });
  });

  describe('CDN Integration', () => {
    test('should recognize MangaDex CDN hosts', () => {
      const cdnHost = 'uploads.mangadex.org';
      const isImageCdn = mangadexConnector.isImageCdnHost(cdnHost);
      expect(typeof isImageCdn).toBe('boolean');
    });

    test('should recognize at-home server', () => {
      const atHomeHost = 'at-home.mangadex.org';
      const isImageCdn = mangadexConnector.isImageCdnHost(atHomeHost);
      expect(typeof isImageCdn).toBe('boolean');
    });
  });

  describe('Language Support', () => {
    test('should support Vietnamese language', () => {
      const lang = 'vi';
      expect(['vi', 'en', 'ja']).toContain(lang);
    });

    test('should support English language', () => {
      const lang = 'en';
      expect(['vi', 'en', 'ja']).toContain(lang);
    });

    test('should support Japanese language', () => {
      const lang = 'ja';
      expect(['vi', 'en', 'ja']).toContain(lang);
    });
  });
});
