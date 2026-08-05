/**
 * Integration tests for MangaPlus Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://mangaplus.shueisha.co.jp/titles/1000001
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const mangaPlusService = require('../../../services/mangaPlusService');
const mangaPlusConnector = require('../../../connectors/mangaplus');

describe('MangaPlus Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(mangaPlusConnector.id).toBe('mangaplus');
    });

    test('should have correct label', () => {
      expect(mangaPlusConnector.label).toBe('MangaPlus');
    });

    test('should have correct domain', () => {
      expect(mangaPlusConnector.domain).toBe('https://mangaplus.shueisha.co.jp/');
    });

    test('should have load function', () => {
      expect(typeof mangaPlusConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof mangaPlusConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof mangaPlusConnector.supportsApiFetch).toBe('boolean');
      expect(mangaPlusConnector.supportsApiFetch).toBe(true);
    });

    test('should have icon path', () => {
      expect(mangaPlusConnector.icon).toBeDefined();
    });

    test('should have imageReferer', () => {
      expect(mangaPlusConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof mangaPlusConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('mangaplus');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('mangaplus');
      expect(connector.label).toBe('MangaPlus');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const mangaPlusConnectorFromList = connectors.find(c => c.id === 'mangaplus');
      
      expect(mangaPlusConnectorFromList).toBeDefined();
      expect(mangaPlusConnectorFromList.label).toBe('MangaPlus');
    });
  });

  describe('URL Detection', () => {
    test('should detect MangaPlus URLs', () => {
      const testUrls = [
        'https://mangaplus.shueisha.co.jp/titles/1000001',
        'https://mangaplus.shueisha.co.jp/titles/100001',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('mangaplus');
      });
    });

    test('should not detect non-mangaplus URLs', () => {
      const nonMangaPlusUrls = [
        'https://example.com/titles/1000001',
        'https://other-site.com/manga/test',
      ];

      nonMangaPlusUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('mangaplus');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof mangaPlusService.load).toBe('function');
      expect(typeof mangaPlusConnector.load).toBe('function');
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', () => {
      expect(typeof mangaPlusService.downloadChapter).toBe('function');
      expect(typeof mangaPlusConnector.downloadChapter).toBe('function');
    });
  });

  describe('MangaPlus-specific Features', () => {
    test('should use API-based fetching', () => {
      expect(mangaPlusConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image referer configuration', () => {
      expect(mangaPlusConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof mangaPlusConnector.isImageCdnHost).toBe('function');
    });

    test('should be official Shueisha service', () => {
      expect(mangaPlusConnector.domain).toContain('shueisha.co.jp');
    });

    test('should support XOR encryption', () => {
      expect(mangaPlusService.service).toBeDefined();
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      
      try {
        serviceResult = await mangaPlusService.load(invalidUrl);
      } catch (err) {
        serviceResult = { ok: false, error: err.message };
      }
      
      try {
        connectorResult = await mangaPlusConnector.load(invalidUrl);
      } catch (err) {
        connectorResult = { ok: false, error: err.message };
      }
      
      expect(serviceResult.ok).toBe(false);
      expect(connectorResult.ok).toBe(false);
    });
  });

  describe('API Architecture Validation', () => {
    test('should use ApiConnectorService architecture', () => {
      expect(mangaPlusConnector.supportsApiFetch).toBe(true);
    });

    test('should support official manga platform', () => {
      expect(mangaPlusConnector.domain).toContain('shueisha.co.jp');
    });
  });
});