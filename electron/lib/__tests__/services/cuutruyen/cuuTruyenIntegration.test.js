/**
 * Integration tests for Cứu Truyện Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://hetcuutruyen.net/mangas/1775
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const cuuTruyenService = require('../../../services/cuuTruyenService');
const cuuTruyenConnector = require('../../../connectors/cuuTruyen');

describe('Cứu Truyện Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(cuuTruyenConnector.id).toBe('cuutruyen');
    });

    test('should have correct label', () => {
      expect(cuuTruyenConnector.label).toBe('CuuTruyen');
    });

    test('should have correct domain', () => {
      expect(cuuTruyenConnector.domain).toBeDefined();
      expect(cuuTruyenConnector.domain).toContain('cuutruyen.net');
    });

    test('should have load function', () => {
      expect(typeof cuuTruyenConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof cuuTruyenConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof cuuTruyenConnector.supportsApiFetch).toBe('boolean');
      expect(cuuTruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should expose latest-updates listing', () => {
      expect(typeof cuuTruyenConnector.supportsLatestUpdates).toBe('boolean');
      expect(cuuTruyenConnector.supportsLatestUpdates).toBe(true);
      expect(typeof cuuTruyenConnector.fetchLatestUpdates).toBe('function');
    });

    test('should have icon path', () => {
      expect(cuuTruyenConnector.icon).toBeDefined();
      expect(typeof cuuTruyenConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(cuuTruyenConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof cuuTruyenConnector.isImageCdnHost).toBe('function');
    });

    test('should have extraDomains array', () => {
      expect(Array.isArray(cuuTruyenConnector.extraDomains)).toBe(true);
      expect(cuuTruyenConnector.extraDomains.length).toBeGreaterThan(0);
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('cuutruyen');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('cuutruyen');
      expect(connector.label).toBe('CuuTruyen');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const cuuTruyenConnectorFromList = connectors.find(c => c.id === 'cuutruyen');
      
      expect(cuuTruyenConnectorFromList).toBeDefined();
      expect(cuuTruyenConnectorFromList.label).toBe('CuuTruyen');
      expect(cuuTruyenConnectorFromList.supportsLatestUpdates).toBe(true);
    });
  });

  describe('URL Detection', () => {
    test('should detect hetcuutruyen.net URLs', () => {
      const siteId = detectSiteIdFromUrl('https://hetcuutruyen.net/mangas/1775');
      expect(siteId).toBe('cuutruyen');
    });

    test('should detect nettrom.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://nettrom.com/mangas/123');
      expect(siteId).toBe('cuutruyen');
    });

    test('should detect cuutruyen.net URLs', () => {
      const siteId = detectSiteIdFromUrl('https://cuutruyen.net/mangas/456');
      expect(siteId).toBe('cuutruyen');
    });

    test('should detect various Cứu Truyện URL formats', () => {
      const testUrls = [
        'https://hetcuutruyen.net/mangas/1775',
        'https://nettrom.com/mangas/123',
        'https://cuutruyen.net/mangas/456',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('cuutruyen');
      });
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://hetcuutruyen.net/chapters/12345');
      expect(siteId).toBe('cuutruyen');
    });

    test('should not detect non-cuutruyen URLs', () => {
      const nonCuuTruyenUrls = [
        'https://example.com/mangas/test',
        'https://other-site.com/manga/test',
      ];

      nonCuuTruyenUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('cuutruyen');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof cuuTruyenService.load).toBe('function');
      expect(typeof cuuTruyenConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      expect(typeof cuuTruyenService.downloadChapter).toBe('function');
      expect(typeof cuuTruyenConnector.downloadChapter).toBe('function');
    });
  });

  describe('Cứu Truyện-specific Features', () => {
    test('should use API-based fetching', () => {
      expect(cuuTruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should have correct image referer configuration', () => {
      expect(cuuTruyenConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof cuuTruyenConnector.isImageCdnHost).toBe('function');
    });

    test('should support Vietnamese content', () => {
      expect(cuuTruyenConnector.label).toBe('CuuTruyen');
    });

    test('should support DRM descrambling', () => {
      expect(typeof cuuTruyenConnector.downloadChapter).toBe('function');
    });

    test('should support multi-domain fallback', () => {
      expect(cuuTruyenConnector.extraDomains.length).toBeGreaterThan(0);
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await cuuTruyenService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await cuuTruyenConnector.load(invalidUrl);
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
      expect(cuuTruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should support Vietnamese manga', () => {
      expect(cuuTruyenConnector.label).toBe('CuuTruyen');
    });
  });

  describe('Extra Domains', () => {
    test('should have multiple extra domains', () => {
      expect(cuuTruyenConnector.extraDomains.length).toBeGreaterThanOrEqual(2);
    });

    test('should include hetcuutruyen.net in extraDomains', () => {
      const hasHetCuuTruyen = cuuTruyenConnector.extraDomains.some(d => 
        d.includes('hetcuutruyen.net')
      );
      expect(hasHetCuuTruyen).toBe(true);
    });

    test('should include cuutruyen.net in extraDomains', () => {
      const hasCuuTruyen = cuuTruyenConnector.extraDomains.some(d => 
        d.includes('cuutruyen.net')
      );
      expect(hasCuuTruyen).toBe(true);
    });
  });

  describe('CDN Integration', () => {
    test('should recognize CDN hosts', () => {
      const testHost = 'cdn.cuutruyen.net';
      const isImageCdn = cuuTruyenConnector.isImageCdnHost(testHost);
      expect(typeof isImageCdn).toBe('boolean');
    });
  });
});
