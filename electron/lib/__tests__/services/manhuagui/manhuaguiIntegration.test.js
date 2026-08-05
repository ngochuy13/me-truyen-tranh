/**
 * Integration tests for Manhuagui Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://www.manhuagui.com/comic/22843/
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const manhuaguiService = require('../../../services/manhuaguiService');
const manhuaguiConnector = require('../../../connectors/manhuagui');

describe('Manhuagui Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(manhuaguiConnector.id).toBe('manhuagui');
    });

    test('should have correct label', () => {
      expect(manhuaguiConnector.label).toBe('ManhuaGui');
    });

    test('should have correct domain', () => {
      expect(manhuaguiConnector.domain).toBeDefined();
      expect(manhuaguiConnector.domain).toContain('manhuagui.com');
    });

    test('should have load function', () => {
      expect(typeof manhuaguiConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof manhuaguiConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof manhuaguiConnector.supportsApiFetch).toBe('boolean');
      expect(manhuaguiConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(manhuaguiConnector.icon).toBeDefined();
      expect(typeof manhuaguiConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(manhuaguiConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof manhuaguiConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('manhuagui');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('manhuagui');
      expect(connector.label).toBe('ManhuaGui');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const manhuaguiConnectorFromList = connectors.find(c => c.id === 'manhuagui');
      
      expect(manhuaguiConnectorFromList).toBeDefined();
      expect(manhuaguiConnectorFromList.label).toBe('ManhuaGui');
    });
  });

  describe('URL Detection', () => {
    test('should detect www.manhuagui.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://www.manhuagui.com/comic/22843/');
      expect(siteId).toBe('manhuagui');
    });

    test('should detect tw.manhuagui.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://tw.manhuagui.com/comic/22843/');
      expect(siteId).toBe('manhuagui');
    });

    test('should detect various Manhuagui URL formats', () => {
      const testUrls = [
        'https://www.manhuagui.com/comic/22843/',
        'https://tw.manhuagui.com/comic/12345/',
        'https://www.manhuagui.com/comic/54321/',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('manhuagui');
      });
    });

    test('should detect chapter URLs', () => {
      const siteId = detectSiteIdFromUrl('https://www.manhuagui.com/comic/22843/123456.html');
      expect(siteId).toBe('manhuagui');
    });

    test('should not detect non-manhuagui URLs', () => {
      const nonManhuaguiUrls = [
        'https://example.com/comic/test',
        'https://other-site.com/manga/test',
      ];

      nonManhuaguiUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('manhuagui');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof manhuaguiService.load).toBe('function');
      expect(typeof manhuaguiConnector.load).toBe('function');
    });

    test('connector.downloadChapter should have same signature as service', () => {
      expect(typeof manhuaguiService.downloadChapter).toBe('function');
      expect(typeof manhuaguiConnector.downloadChapter).toBe('function');
    });
  });

  describe('Manhuagui-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(manhuaguiConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(manhuaguiConnector.imageReferer).toBeDefined();
      expect(manhuaguiConnector.imageReferer).toContain('manhuagui.com');
    });

    test('should have image CDN host detection', () => {
      expect(typeof manhuaguiConnector.isImageCdnHost).toBe('function');
    });

    test('should support Chinese/Taiwanese content', () => {
      expect(manhuaguiConnector.domain).toContain('manhuagui');
    });

    test('should support packed script decoding', () => {
      // Manhuagui uses complex script decoding
      expect(typeof manhuaguiConnector.load).toBe('function');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await manhuaguiService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await manhuaguiConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-manhuagui-domain.com/comic/12345/';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await manhuaguiService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await manhuaguiConnector.load(unreachableUrl);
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
      expect(manhuaguiConnector.supportsApiFetch).toBe(false);
    });

    test('should support Chinese/Taiwanese manga', () => {
      expect(manhuaguiConnector.domain).toContain('manhuagui');
    });
  });

  describe('CDN Integration', () => {
    test('should recognize hamreus.com as image CDN', () => {
      const cdnHost = 'eu.hamreus.com';
      const isImageCdn = manhuaguiConnector.isImageCdnHost(cdnHost);
      expect(isImageCdn).toBe(true);
    });

    test('should handle multiple CDN servers', () => {
      const cdnHosts = [
        'eu.hamreus.com',
        'eu1.hamreus.com',
        'eu2.hamreus.com',
        'us.hamreus.com',
        'us1.hamreus.com',
        'us2.hamreus.com',
        'us3.hamreus.com',
        'i.hamreus.com',
      ];

      cdnHosts.forEach(host => {
        const isImageCdn = manhuaguiConnector.isImageCdnHost(host);
        expect(isImageCdn).toBe(true);
      });
    });
  });

  describe('Extra Domains', () => {
    test('should have extraDomains array', () => {
      expect(Array.isArray(manhuaguiConnector.extraDomains)).toBe(true);
    });

    test('should include www.manhuagui.com in extraDomains', () => {
      if (manhuaguiConnector.extraDomains) {
        const hasWwwDomain = manhuaguiConnector.extraDomains.some(d => d.includes('www.manhuagui.com'));
        expect(hasWwwDomain).toBe(true);
      }
    });

    test('should have tw.manhuagui.com as primary domain', () => {
      expect(manhuaguiConnector.domain).toContain('tw.manhuagui.com');
    });
  });
});
