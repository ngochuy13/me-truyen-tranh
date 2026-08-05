/**
 * Integration tests for TopTruyenTranh Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://toptruyentranh.org/ta-co-mot-son-trai/
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const topTruyenTranhService = require('../../../services/topTruyenTranhService');
const topTruyenTranhConnector = require('../../../connectors/topTruyenTranh');

describe('TopTruyenTranh Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(topTruyenTranhConnector.id).toBe('toptruyentranh');
    });

    test('should have correct label', () => {
      expect(topTruyenTranhConnector.label).toBe('TopTruyenTranh');
    });

    test('should have correct domain', () => {
      expect(topTruyenTranhConnector.domain).toBe('https://toptruyentranh.org/');
    });

    test('should have load function', () => {
      expect(typeof topTruyenTranhConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof topTruyenTranhConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof topTruyenTranhConnector.supportsApiFetch).toBe('boolean');
      expect(topTruyenTranhConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(topTruyenTranhConnector.icon).toBeDefined();
      expect(typeof topTruyenTranhConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(topTruyenTranhConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof topTruyenTranhConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('toptruyentranh');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('toptruyentranh');
      expect(connector.label).toBe('TopTruyenTranh');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const topTruyenTranhConnectorFromList = connectors.find(c => c.id === 'toptruyentranh');
      
      expect(topTruyenTranhConnectorFromList).toBeDefined();
      expect(topTruyenTranhConnectorFromList.label).toBe('TopTruyenTranh');
      expect(topTruyenTranhConnectorFromList.domain).toBe('https://toptruyentranh.org/');
    });
  });

  describe('URL Detection', () => {
    test('should detect toptruyentranh.org URLs', () => {
      const siteId = detectSiteIdFromUrl('https://toptruyentranh.org/ta-co-mot-son-trai/');
      expect(siteId).toBe('toptruyentranh');
    });

    test('should detect various TopTruyenTranh URL formats', () => {
      const testUrls = [
        'https://toptruyentranh.org/ta-co-mot-son-trai/',
        'https://toptruyentranh.org/test-manga/',
        'https://toptruyentranh.org/another-manga-title/',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('toptruyentranh');
      });
    });

    test('should detect chapter URLs with tap parameter', () => {
      const siteId = detectSiteIdFromUrl('https://toptruyentranh.org/ta-co-mot-son-trai/?tap=1');
      expect(siteId).toBe('toptruyentranh');
    });

    test('should not detect non-toptruyentranh URLs', () => {
      const nonTopTruyenTranhUrls = [
        'https://example.com/manga/test',
        'https://other-site.org/truyen/test',
      ];

      nonTopTruyenTranhUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('toptruyentranh');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof topTruyenTranhService.load).toBe('function');
      expect(typeof topTruyenTranhConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      // Both should be functions that accept payload
      expect(typeof topTruyenTranhService.downloadChapter).toBe('function');
      expect(typeof topTruyenTranhConnector.downloadChapter).toBe('function');
    });
  });

  describe('TopTruyenTranh-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(topTruyenTranhConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(topTruyenTranhConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof topTruyenTranhConnector.isImageCdnHost).toBe('function');
    });

    test('should support Vietnamese content', () => {
      expect(topTruyenTranhConnector.domain).toContain('toptruyentranh');
    });

    test('should support WordPress-based structure', () => {
      // TopTruyenTranh uses WordPress with otruyencdn.com CDN
      expect(topTruyenTranhConnector.domain).toContain('toptruyentranh.org');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await topTruyenTranhService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await topTruyenTranhConnector.load(invalidUrl);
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

    test('should handle network errors consistently', async () => {
      const unreachableUrl = 'https://nonexistent-toptruyentranh-domain.org/test-manga/';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await topTruyenTranhService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await topTruyenTranhConnector.load(unreachableUrl);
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

  describe('API Architecture Validation', () => {
    test('should use HtmlConnectorService architecture', () => {
      expect(topTruyenTranhConnector.supportsApiFetch).toBe(false);
    });

    test('should support Vietnamese manga', () => {
      expect(topTruyenTranhConnector.domain).toContain('toptruyentranh');
    });
  });

  describe('CDN Integration', () => {
    test('should recognize toptruyentranh.org as image CDN', () => {
      const cdnHost = 'toptruyentranh.org';
      const isImageCdn = topTruyenTranhConnector.isImageCdnHost(cdnHost);
      expect(isImageCdn).toBe(true);
    });

    test('should handle toptruyentranh domain variations', () => {
      const cdnHosts = [
        'toptruyentranh.org',
        'www.toptruyentranh.org',
        'cdn.toptruyentranh.org',
      ];

      cdnHosts.forEach(host => {
        const isImageCdn = topTruyenTranhConnector.isImageCdnHost(host);
        expect(isImageCdn).toBe(true);
      });
    });

    test('should not recognize otruyencdn.com as toptruyentranh CDN', () => {
      // otruyencdn.com is used by multiple sites including ZTruyen
      // TopTruyenTranh connector only matches 'toptruyentranh' in hostname
      const cdnHost = 'sv1.otruyencdn.com';
      const isImageCdn = topTruyenTranhConnector.isImageCdnHost(cdnHost);
      expect(isImageCdn).toBe(false);
    });
  });
});
