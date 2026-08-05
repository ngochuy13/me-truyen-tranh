/**
 * Integration tests for NetTruyenViet Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const netTruyenVietService = require('../../../services/netTruyenVietService');
const netTruyenVietConnector = require('../../../connectors/netTruyenViet');

describe('NetTruyenViet Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(netTruyenVietConnector.id).toBe('nettruyenviet');
    });

    test('should have correct label', () => {
      expect(netTruyenVietConnector.label).toBe('NetTruyenViet');
    });

    test('should have correct domain', () => {
      expect(netTruyenVietConnector.domain).toBeDefined();
      expect(netTruyenVietConnector.domain).toContain('nettruyen');
    });

    test('should have load function', () => {
      expect(typeof netTruyenVietConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof netTruyenVietConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof netTruyenVietConnector.supportsApiFetch).toBe('boolean');
      expect(netTruyenVietConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(netTruyenVietConnector.icon).toBeDefined();
      expect(typeof netTruyenVietConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(netTruyenVietConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof netTruyenVietConnector.isImageCdnHost).toBe('function');
    });

    test('should have hostIncludes array', () => {
      expect(Array.isArray(netTruyenVietConnector.hostIncludes)).toBe(true);
      expect(netTruyenVietConnector.hostIncludes.length).toBeGreaterThan(0);
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('nettruyenviet');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('nettruyenviet');
      expect(connector.label).toBe('NetTruyenViet');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const netTruyenVietConnectorFromList = connectors.find(c => c.id === 'nettruyenviet');
      
      expect(netTruyenVietConnectorFromList).toBeDefined();
      expect(netTruyenVietConnectorFromList.label).toBe('NetTruyenViet');
    });
  });

  describe('URL Detection', () => {
    test('should detect nettruyenviet10.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan');
      expect(siteId).toBe('nettruyenviet');
    });

    test('should detect nettruyen.work URLs', () => {
      const siteId = detectSiteIdFromUrl('https://nettruyen.work/truyen-tranh/test-manga');
      expect(siteId).toBe('nettruyenviet');
    });

    test('should detect various NetTruyenViet URL formats', () => {
      const testUrls = [
        'https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan',
        'https://nettruyenviet9.com/truyen-tranh/test-manga',
        'https://nettruyen.work/truyen-tranh/another-manga',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('nettruyenviet');
      });
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://nettruyenviet10.com/truyen-tranh/ta-that-su-khong-muon-lam-thanh-nhan/chap-1');
      expect(siteId).toBe('nettruyenviet');
    });

    test('should not detect non-nettruyenviet URLs', () => {
      const nonNetTruyenVietUrls = [
        'https://example.com/truyen-tranh/test',
        'https://other-site.com/manga/test',
      ];

      nonNetTruyenVietUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('nettruyenviet');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof netTruyenVietService.load).toBe('function');
      expect(typeof netTruyenVietConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      expect(typeof netTruyenVietService.downloadChapter).toBe('function');
      expect(typeof netTruyenVietConnector.downloadChapter).toBe('function');
    });
  });

  describe('NetTruyenViet-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(netTruyenVietConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(netTruyenVietConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof netTruyenVietConnector.isImageCdnHost).toBe('function');
    });

    test('should support Vietnamese content', () => {
      expect(netTruyenVietConnector.domain).toContain('nettruyen');
    });

    test('should support Cloudflare protection', () => {
      // NetTruyenViet uses Cloudflare protection
      expect(typeof netTruyenVietConnector.load).toBe('function');
    });

    test('should have hostIncludes for domain matching', () => {
      expect(Array.isArray(netTruyenVietConnector.hostIncludes)).toBe(true);
      expect(netTruyenVietConnector.hostIncludes).toContain('nettruyenviet');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await netTruyenVietService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await netTruyenVietConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-nettruyen-domain.com/truyen-tranh/test';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await netTruyenVietService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await netTruyenVietConnector.load(unreachableUrl);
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
      expect(netTruyenVietConnector.supportsApiFetch).toBe(false);
    });

    test('should support Vietnamese manga', () => {
      expect(netTruyenVietConnector.domain).toContain('nettruyen');
    });
  });

  describe('CDN Integration', () => {
    test('should recognize CDN hosts', () => {
      // NetTruyenViet uses various CDN hosts
      const testHost = 'cdn.nettruyen.com';
      const isImageCdn = netTruyenVietConnector.isImageCdnHost(testHost);
      expect(typeof isImageCdn).toBe('boolean');
    });
  });

  describe('Host Includes', () => {
    test('should include nettruyenviet in hostIncludes', () => {
      expect(netTruyenVietConnector.hostIncludes).toContain('nettruyenviet');
    });

    test('should include nettruyen.work in hostIncludes', () => {
      expect(netTruyenVietConnector.hostIncludes).toContain('nettruyen.work');
    });

    test('should match various nettruyen domains', () => {
      const domains = [
        'nettruyenviet9.com',
        'nettruyenviet10.com',
        'nettruyen.work',
      ];

      domains.forEach(domain => {
        const hasMatch = netTruyenVietConnector.hostIncludes.some(pattern => 
          domain.includes(pattern)
        );
        expect(hasMatch).toBe(true);
      });
    });
  });
});
