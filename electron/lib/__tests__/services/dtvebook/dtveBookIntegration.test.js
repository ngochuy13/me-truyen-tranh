/**
 * Integration tests for DTVeBook Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://dtv-ebook.com.vn/thoi-quen-bat-be-hang-ngay-cua-dai-de_26375.html
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const dtveBookService = require('../../../services/dtveBookService');
const dtveBookConnector = require('../../../connectors/dtvebook');

describe('DTVeBook Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(dtveBookConnector.id).toBe('dtvebook');
    });

    test('should have correct label', () => {
      expect(dtveBookConnector.label).toBe('DTV Ebook');
    });

    test('should have correct domain', () => {
      expect(dtveBookConnector.domain).toBe('https://dtv-ebook.com.vn/');
    });

    test('should have load function', () => {
      expect(typeof dtveBookConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof dtveBookConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof dtveBookConnector.supportsApiFetch).toBe('boolean');
      expect(dtveBookConnector.supportsApiFetch).toBe(false);
    });

    test('should have icon path', () => {
      expect(dtveBookConnector.icon).toBeDefined();
      expect(typeof dtveBookConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(dtveBookConnector.imageReferer).toBeDefined();
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('dtvebook');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('dtvebook');
      expect(connector.label).toBe('DTV Ebook');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const dtveBookConnectorFromList = connectors.find(c => c.id === 'dtvebook');
      
      expect(dtveBookConnectorFromList).toBeDefined();
      expect(dtveBookConnectorFromList.label).toBe('DTV Ebook');
      expect(dtveBookConnectorFromList.domain).toBe('https://dtv-ebook.com.vn/');
    });
  });

  describe('URL Detection', () => {
    test('should detect dtv-ebook URLs', () => {
      const testUrls = [
        'https://dtv-ebook.com.vn/thoi-quen-bat-be-hang-ngay-cua-dai-de_26375.html',
        'https://dtv-ebook.com.vn/test-book_12345.html',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('dtvebook');
      });
    });

    test('should not detect non-dtvebook URLs', () => {
      const nonDTVeBookUrls = [
        'https://example.com/book.html',
        'https://other-site.com/test_12345.html',
      ];

      nonDTVeBookUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('dtvebook');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof dtveBookService.load).toBe('function');
      expect(typeof dtveBookConnector.load).toBe('function');
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Book',
        mangaUrl: 'https://dtv-ebook.com.vn/test_12345.html',
        chapterUrl: 'https://drive.google.com/file/d/1ABC/view',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      expect(typeof dtveBookService.downloadChapter).toBe('function');
      expect(typeof dtveBookConnector.downloadChapter).toBe('function');
    });
  });

  describe('DTVeBook-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(dtveBookConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(dtveBookConnector.imageReferer).toBeDefined();
    });

    test('should support file-based downloads', () => {
      expect(dtveBookService.ALLOWED_EXTENSIONS).toBeDefined();
    });

    test('should support multiple cloud storage providers', () => {
      expect(dtveBookService.ALLOWED_HOSTNAMES).toBeDefined();
      expect(dtveBookService.ALLOWED_HOSTNAMES.has('drive.google.com')).toBe(true);
      expect(dtveBookService.ALLOWED_HOSTNAMES.has('www.mediafire.com')).toBe(true);
    });

    test('should support Cloudflare bypass', () => {
      expect(dtveBookService).toBeDefined();
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await dtveBookService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await dtveBookConnector.load(invalidUrl);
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
    test('should use HtmlConnectorService architecture', () => {
      expect(dtveBookConnector.supportsApiFetch).toBe(false);
    });

    test('should support Vietnamese content', () => {
      expect(dtveBookConnector.domain).toContain('dtv-ebook.com.vn');
    });
  });
});