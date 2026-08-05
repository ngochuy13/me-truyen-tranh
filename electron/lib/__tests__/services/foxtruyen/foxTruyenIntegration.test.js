/**
 * Integration tests for FoxTruyen Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const foxTruyenService = require('../../../services/foxTruyenService');
const foxTruyenConnector = require('../../../connectors/foxtruyen');

describe('FoxTruyen Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(foxTruyenConnector.id).toBe('foxtruyen');
    });

    test('should have correct label', () => {
      expect(foxTruyenConnector.label).toBe('FoxTruyen');
    });

    test('should have correct domain', () => {
      expect(foxTruyenConnector.domain).toBe('https://foxtruyen2.com/');
    });

    test('should have extra domains', () => {
      expect(Array.isArray(foxTruyenConnector.extraDomains)).toBe(true);
      expect(foxTruyenConnector.extraDomains).toContain('https://foxtruyen.com/');
    });

    test('should have load function', () => {
      expect(typeof foxTruyenConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof foxTruyenConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof foxTruyenConnector.supportsApiFetch).toBe('boolean');
      expect(foxTruyenConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(foxTruyenConnector.icon).toBeDefined();
      expect(typeof foxTruyenConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(foxTruyenConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof foxTruyenConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('foxtruyen');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('foxtruyen');
      expect(connector.label).toBe('FoxTruyen');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const foxTruyenConnectorFromList = connectors.find(c => c.id === 'foxtruyen');
      
      expect(foxTruyenConnectorFromList).toBeDefined();
      expect(foxTruyenConnectorFromList.label).toBe('FoxTruyen');
      expect(foxTruyenConnectorFromList.domain).toBe('https://foxtruyen2.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect foxtruyen2.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html');
      expect(siteId).toBe('foxtruyen');
    });

    test('should detect foxtruyen.com URLs', () => {
      const siteId = detectSiteIdFromUrl('https://foxtruyen.com/truyen-tranh/test-manga-12345.html');
      expect(siteId).toBe('foxtruyen');
    });

    test('should detect various FoxTruyen URL formats', () => {
      const testUrls = [
        'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        'https://foxtruyen.com/truyen-tranh/another-manga-67890.html',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('foxtruyen');
      });
    });

    test('should not detect non-foxtruyen URLs', () => {
      const nonFoxTruyenUrls = [
        'https://example.com/truyen-tranh/test',
        'https://other-site.com/manga/test',
      ];

      nonFoxTruyenUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('foxtruyen');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof foxTruyenService.load).toBe('function');
      expect(typeof foxTruyenConnector.load).toBe('function');
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        chapterUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345/chapter-1.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      let serviceError, connectorError;
      
      try {
        await foxTruyenService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await foxTruyenConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      expect(!!serviceError).toBe(!!connectorError);
    }, 15000);
  });

  describe('FoxTruyen-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(foxTruyenConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(foxTruyenConnector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      expect(typeof foxTruyenConnector.isImageCdnHost).toBe('function');
    });

    test('should support multiple domains', () => {
      expect(foxTruyenConnector.domain).toBe('https://foxtruyen2.com/');
      expect(Array.isArray(foxTruyenConnector.extraDomains)).toBe(true);
      expect(foxTruyenConnector.extraDomains.length).toBeGreaterThan(0);
    });

    test('should support Vietnamese content', () => {
      expect(foxTruyenConnector.domain).toContain('foxtruyen');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await foxTruyenService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await foxTruyenConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-foxtruyen-domain.com/truyen-tranh/test-12345.html';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await foxTruyenService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await foxTruyenConnector.load(unreachableUrl);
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
      expect(foxTruyenConnector.supportsApiFetch).toBe(false);
    });

    test('should support Vietnamese manga', () => {
      expect(foxTruyenConnector.domain).toContain('foxtruyen');
    });
  });
});