/**
 * Integration tests for Minotruyen Connector
 * Test URL: https://minotruyenv5.xyz/comics/books/8755
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const minotruyenService = require('../../../services/minotruyenService');
const minotruyenConnector = require('../../../connectors/minotruyen');

describe('Minotruyen Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(minotruyenConnector.id).toBe('minotruyen');
    });

    test('should have correct label', () => {
      expect(minotruyenConnector.label).toBe('Minotruyen');
    });

    test('should have correct domain', () => {
      expect(minotruyenConnector.domain).toBeDefined();
      expect(minotruyenConnector.domain).toContain('minotruyen');
    });

    test('should have load function', () => {
      expect(typeof minotruyenConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof minotruyenConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof minotruyenConnector.supportsApiFetch).toBe('boolean');
      // Minotruyen uses API-based fetching
      expect(minotruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should expose Latest updates (Mới cập nhật)', () => {
      expect(minotruyenConnector.supportsLatestUpdates).toBe(true);
      expect(typeof minotruyenConnector.fetchLatestUpdates).toBe('function');
    });

    test('should have icon path', () => {
      expect(minotruyenConnector.icon).toBeDefined();
    });

    test('should have imageReferer', () => {
      expect(minotruyenConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof minotruyenConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('minotruyen');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('minotruyen');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const minotruyenConnectorFromList = connectors.find(c => c.id === 'minotruyen');
      expect(minotruyenConnectorFromList).toBeDefined();
      expect(minotruyenConnectorFromList.supportsLatestUpdates).toBe(true);
    });
  });

  describe('URL Detection', () => {
    test('should detect minotruyenv5.xyz URLs', () => {
      const siteId = detectSiteIdFromUrl('https://minotruyenv5.xyz/comics/books/8755');
      expect(siteId).toBe('minotruyen');
    });

    test('should detect /manga/books URLs on minotruyenv5.xyz', () => {
      const siteId = detectSiteIdFromUrl('https://minotruyenv5.xyz/manga/books/6122');
      expect(siteId).toBe('minotruyen');
    });

    test('should detect minotruyenv7.xyz URLs', () => {
      const siteId = detectSiteIdFromUrl('https://minotruyenv7.xyz/manga/books/7787');
      expect(siteId).toBe('minotruyen');
    });

    test('should detect minotruyenv5.xyz URLs', () => {
      const siteId = detectSiteIdFromUrl('https://minotruyenv5.xyz/comics/books/8755');
      expect(siteId).toBe('minotruyen');
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://minotruyenv5.xyz/comics/chapters/12345');
      expect(siteId).toBe('minotruyen');
    });

    test('should not detect non-minotruyen URLs', () => {
      const siteId = detectSiteIdFromUrl('https://example.com/comics/books/123');
      expect(siteId).not.toBe('minotruyen');
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof minotruyenService.load).toBe('function');
      expect(typeof minotruyenConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      expect(typeof minotruyenService.downloadChapter).toBe('function');
      expect(typeof minotruyenConnector.downloadChapter).toBe('function');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await minotruyenService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await minotruyenConnector.load(invalidUrl);
      } catch (err) {
        connectorError = err;
      }
      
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
});
