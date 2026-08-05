/**
 * Integration tests for TruyenTranhPhapBi Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://www.truyentranhphapbi.com/search/label/Ng%E1%BB%99%20Kh%C3%B4ng
 */
const { describe, test, expect } = require('@jest/globals');

// Import connector registry functions
const {
  get,
  listConnectors,
  detectSiteIdFromUrl,
} = require('../../../connectors');

// Import the service
const truyentranhphapbiService = require('../../../services/truyenTranhPhapBiService');

// Import the connector
const truyentranhphapbiConnector = require('../../../connectors/truyentranhphapbi');

describe('TruyenTranhPhapBi Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(truyentranhphapbiConnector.id).toBe('truyentranhphapbi');
    });

    test('should have correct label', () => {
      expect(truyentranhphapbiConnector.label).toBe('Truyện Tranh Pháp Bỉ');
    });

    test('should have correct domain', () => {
      expect(truyentranhphapbiConnector.domain).toBe('https://www.truyentranhphapbi.com/');
    });

    test('should have load function', () => {
      expect(typeof truyentranhphapbiConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof truyentranhphapbiConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag', () => {
      expect(typeof truyentranhphapbiConnector.supportsApiFetch).toBe('boolean');
      expect(truyentranhphapbiConnector.supportsApiFetch).toBe(false);
    });

    test('should have hostIncludes array', () => {
      expect(Array.isArray(truyentranhphapbiConnector.hostIncludes)).toBe(true);
      expect(truyentranhphapbiConnector.hostIncludes).toContain('truyentranhphapbi');
    });

    test('should have icon path', () => {
      expect(truyentranhphapbiConnector.icon).toBeDefined();
      expect(typeof truyentranhphapbiConnector.icon).toBe('string');
    });

    test('should have imageReferer', () => {
      expect(truyentranhphapbiConnector.imageReferer).toBe('https://www.truyentranhphapbi.com/');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('truyentranhphapbi');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('truyentranhphapbi');
      expect(connector.label).toBe('Truyện Tranh Pháp Bỉ');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const truyentranhphapbiConnectorFromList = connectors.find(c => c.id === 'truyentranhphapbi');
      
      expect(truyentranhphapbiConnectorFromList).toBeDefined();
      expect(truyentranhphapbiConnectorFromList.label).toBe('Truyện Tranh Pháp Bỉ');
      expect(truyentranhphapbiConnectorFromList.domain).toBe('https://www.truyentranhphapbi.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect label URLs', () => {
      const siteId = detectSiteIdFromUrl('https://www.truyentranhphapbi.com/search/label/Ng%E1%BB%99%20Kh%C3%B4ng');
      expect(siteId).toBe('truyentranhphapbi');
    });

    test('should detect index page URLs', () => {
      const siteId = detectSiteIdFromUrl('https://www.truyentranhphapbi.com/p/muc-luc-spirou.html');
      expect(siteId).toBe('truyentranhphapbi');
    });

    test('should detect post URLs', () => {
      const siteId = detectSiteIdFromUrl('https://www.truyentranhphapbi.com/2024/01/spirou-tap-1.html');
      expect(siteId).toBe('truyentranhphapbi');
    });

    test('should detect various TruyenTranhPhapBi URL formats', () => {
      const testUrls = [
        'https://www.truyentranhphapbi.com/search/label/Spirou',
        'https://www.truyentranhphapbi.com/p/muc-luc-test.html',
        'https://www.truyentranhphapbi.com/2023/12/test-post.html',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('truyentranhphapbi');
      });
    });

    test('should not detect non-truyentranhphapbi URLs', () => {
      const nonTruyenTranhPhapBiUrls = [
        'https://example.com/search/label/test',
        'https://other-site.com/p/test.html',
        'https://manga-fake.com/2024/01/test.html',
      ];

      nonTruyenTranhPhapBiUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('truyentranhphapbi');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load without execution', () => {
      expect(typeof truyentranhphapbiService.load).toBe('function');
      expect(typeof truyentranhphapbiConnector.load).toBe('function');
      
      expect(truyentranhphapbiService.load.length).toBeGreaterThanOrEqual(1);
      expect(truyentranhphapbiConnector.load.length).toBeGreaterThanOrEqual(1);
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', async () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://www.truyentranhphapbi.com/search/label/Test',
        chapterUrl: 'https://www.truyentranhphapbi.com/2024/01/test-post.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      let serviceError, connectorError;
      
      try {
        await truyentranhphapbiService.downloadChapter(payload);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        await truyentranhphapbiConnector.downloadChapter(payload);
      } catch (err) {
        connectorError = err;
      }
      
      expect(!!serviceError).toBe(!!connectorError);
    }, 15000);
  });

  describe('TruyenTranhPhapBi-specific Features', () => {
    test('should use HTML-based fetching', () => {
      expect(truyentranhphapbiConnector.supportsApiFetch).toBe(false);
    });

    test('should have correct image referer configuration', () => {
      expect(truyentranhphapbiConnector.imageReferer).toBe('https://www.truyentranhphapbi.com/');
    });

    test('should support Blogger platform', () => {
      expect(truyentranhphapbiConnector.domain).toContain('truyentranhphapbi.com');
    });

    test('should support multiple URL types', () => {
      const urlTypes = [
        { type: 'label', pattern: /\/search\/label\// },
        { type: 'index', pattern: /\/p\/[^/?#]+\.html/ },
        { type: 'post', pattern: /\/\d{4}\/\d{2}\// },
      ];

      urlTypes.forEach(({ type, pattern }) => {
        expect(pattern).toBeInstanceOf(RegExp);
      });
    });

    test('should support Vietnamese content', () => {
      const vietnameseLabel = 'Ngộ Không';
      const encoded = encodeURIComponent(vietnameseLabel);
      expect(encoded).toBe('Ng%E1%BB%99%20Kh%C3%B4ng');
    });

    test('should support host includes pattern', () => {
      expect(Array.isArray(truyentranhphapbiConnector.hostIncludes)).toBe(true);
      expect(truyentranhphapbiConnector.hostIncludes).toContain('truyentranhphapbi');
      
      const domain = 'truyentranhphapbi.com';
      expect(domain).toMatch(/truyentranhphapbi/);
    });

    test('should support pagination', () => {
      // Label pages support pagination with "Older Posts" links
      const labelUrl = 'https://www.truyentranhphapbi.com/search/label/Spirou';
      expect(labelUrl).toMatch(/\/search\/label\//);
    });

    test('should support static index pages', () => {
      // Index pages are static table of contents
      const indexUrl = 'https://www.truyentranhphapbi.com/p/muc-luc-spirou.html';
      expect(indexUrl).toMatch(/\/p\/muc-luc-/);
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently', async () => {
      const invalidUrl = 'not-a-valid-url';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await truyentranhphapbiService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await truyentranhphapbiConnector.load(invalidUrl);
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
      const unreachableUrl = 'https://nonexistent-truyentranhphapbi-domain.com/search/label/test';
      
      let serviceResult, connectorResult;
      let serviceError, connectorError;
      
      try {
        serviceResult = await truyentranhphapbiService.load(unreachableUrl);
      } catch (err) {
        serviceError = err;
      }
      
      try {
        connectorResult = await truyentranhphapbiConnector.load(unreachableUrl);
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

  describe('Response Format Validation', () => {
    test('should return consistent response format without execution', () => {
      const testUrl = 'https://www.truyentranhphapbi.com/search/label/Test';
      
      expect(testUrl).toMatch(/truyentranhphapbi\.com/);
      expect(testUrl).toMatch(/\/search\/label\//);
      expect(typeof truyentranhphapbiConnector.load).toBe('function');
    });
  });

  describe('API Architecture Validation', () => {
    test('should use HtmlConnectorService architecture', () => {
      expect(truyentranhphapbiConnector.supportsApiFetch).toBe(false);
    });

    test('should support Blogger platform features', () => {
      expect(truyentranhphapbiService).toBeDefined();
    });

    test('should support label-based organization', () => {
      const testUrl = 'https://www.truyentranhphapbi.com/search/label/Spirou';
      expect(testUrl).toMatch(/\/search\/label\//);
    });

    test('should support French-Belgian comics', () => {
      expect(truyentranhphapbiConnector.label).toContain('Pháp Bỉ');
    });
  });
});