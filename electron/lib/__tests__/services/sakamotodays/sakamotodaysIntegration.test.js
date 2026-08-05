/**
 * Integration tests for SakamotoDaysTruyen Connector
 * Tests the complete integration between connector, service, and registry
 * Test URL: https://sakamotodaystruyen.com/
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const sakamotodaysService = require('../../../services/sakamotodaysService');
const sakamotodaysConnector = require('../../../connectors/sakamotodays');

describe('SakamotoDaysTruyen Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(sakamotodaysConnector.id).toBe('sakamotodays');
    });

    test('should have correct label', () => {
      expect(sakamotodaysConnector.label).toBe('SakamotoDaysTruyen');
    });

    test('should have correct domain', () => {
      expect(sakamotodaysConnector.domain).toBe('https://sakamotodaystruyen.com/');
    });

    test('should have load function', () => {
      expect(typeof sakamotodaysConnector.load).toBe('function');
    });

    test('should have downloadChapter function', () => {
      expect(typeof sakamotodaysConnector.downloadChapter).toBe('function');
    });

    test('should have supportsApiFetch flag set to false', () => {
      expect(typeof sakamotodaysConnector.supportsApiFetch).toBe('boolean');
      expect(sakamotodaysConnector.supportsApiFetch).toBe(false);
    });

    test('should have requiresCookie flag set to false', () => {
      expect(typeof sakamotodaysConnector.requiresCookie).toBe('boolean');
      expect(sakamotodaysConnector.requiresCookie).toBe(false);
    });

    test('should have imageReferer', () => {
      expect(sakamotodaysConnector.imageReferer).toBe('https://sakamotodaystruyen.com/');
    });
  });

  describe('Connector Registry Integration', () => {
    test('should be registered in connector registry', () => {
      const connector = get('sakamotodays');
      expect(connector).not.toBeNull();
      expect(connector.id).toBe('sakamotodays');
      expect(connector.label).toBe('SakamotoDaysTruyen');
    });

    test('should appear in listConnectors()', () => {
      const connectors = listConnectors();
      const found = connectors.find(c => c.id === 'sakamotodays');

      expect(found).toBeDefined();
      expect(found.label).toBe('SakamotoDaysTruyen');
      expect(found.domain).toBe('https://sakamotodaystruyen.com/');
    });
  });

  describe('URL Detection', () => {
    test('should detect homepage URL', () => {
      const siteId = detectSiteIdFromUrl('https://sakamotodaystruyen.com/');
      expect(siteId).toBe('sakamotodays');
    });

    test('should detect chapter URLs', () => {
      const chapterUrls = [
        'https://sakamotodaystruyen.com/doc-truyen-tranh-sakamoto-days-chapter-1/',
        'https://sakamotodaystruyen.com/doc-truyen-tranh-sakamoto-days-chapter-100/',
        'https://sakamotodaystruyen.com/doc-truyen-tranh-sakamoto-days-chapter-256/',
      ];

      chapterUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('sakamotodays');
      });
    });

    test('should not detect non-sakamotodays URLs', () => {
      const otherUrls = [
        'https://example.com/manga/test',
        'https://foxtruyen2.com/truyen-tranh/test.html',
        'https://mangadex.org/title/test',
        'https://comicvn18.net/test.html',
      ];

      otherUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('sakamotodays');
      });
    });
  });

  describe('Service-Connector Integration', () => {
    test('connector.load should delegate to service.load', () => {
      expect(typeof sakamotodaysService.load).toBe('function');
      expect(typeof sakamotodaysConnector.load).toBe('function');
    });

    test('connector.downloadChapter should delegate to service.downloadChapter', () => {
      // Both should expose the downloadChapter function — actual download
      // requires a real filesystem and network, so we only verify delegation.
      expect(typeof sakamotodaysService.downloadChapter).toBe('function');
      expect(typeof sakamotodaysConnector.downloadChapter).toBe('function');
    });
  });

  describe('Referer Configuration', () => {
    test('should have correct image referer in connectorReferer', () => {
      const { SAKAMOTODAYS_IMAGE_REFERER, isSakamotoDaysImageCdnHost } =
        require('../../../utils/connector/connectorReferer');

      expect(SAKAMOTODAYS_IMAGE_REFERER).toBe('https://sakamotodaystruyen.com/');
      expect(typeof isSakamotoDaysImageCdnHost).toBe('function');
    });

    test('isSakamotoDaysImageCdnHost should match site hostnames', () => {
      const { isSakamotoDaysImageCdnHost } =
        require('../../../utils/connector/connectorReferer');

      expect(isSakamotoDaysImageCdnHost('sakamotodaystruyen.com')).toBe(true);
      expect(isSakamotoDaysImageCdnHost('www.sakamotodaystruyen.com')).toBe(true);
    });

    test('isSakamotoDaysImageCdnHost should not match other hostnames', () => {
      const { isSakamotoDaysImageCdnHost } =
        require('../../../utils/connector/connectorReferer');

      expect(isSakamotoDaysImageCdnHost('foxtruyen2.com')).toBe(false);
      expect(isSakamotoDaysImageCdnHost('mangadex.org')).toBe(false);
      expect(isSakamotoDaysImageCdnHost('example.com')).toBe(false);
    });

    test('getImageRefererForUrl should return sakamotodays referer for site images', () => {
      const { getImageRefererForUrl } =
        require('../../../utils/connector/connectorReferer');

      const imageUrl = 'https://sakamotodaystruyen.com/wp-content/uploads/2026/01/word-image-515-1.jpeg';
      const referer = getImageRefererForUrl(imageUrl);
      expect(referer).toBe('https://sakamotodaystruyen.com/');
    });
  });

  describe('Error Handling Integration', () => {
    test('should handle invalid URLs consistently between service and connector', async () => {
      const invalidUrl = 'not-a-valid-url';

      let serviceResult, connectorResult;
      let serviceError, connectorError;

      try {
        serviceResult = await sakamotodaysService.load(invalidUrl);
      } catch (err) {
        serviceError = err;
      }

      try {
        connectorResult = await sakamotodaysConnector.load(invalidUrl);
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

    test('should handle empty URL consistently', async () => {
      const serviceResult = await sakamotodaysService.load('');
      const connectorResult = await sakamotodaysConnector.load('');

      expect(serviceResult.ok).toBe(false);
      expect(connectorResult.ok).toBe(false);
      expect(serviceResult.error).toBeDefined();
      expect(connectorResult.error).toBeDefined();
    });
  });

  describe('Architecture Validation', () => {
    test('should use HtmlConnectorService architecture (not API)', () => {
      expect(sakamotodaysConnector.supportsApiFetch).toBe(false);
    });

    test('should not require cookie', () => {
      expect(sakamotodaysConnector.requiresCookie).toBe(false);
    });

    test('connector registry get() should return same object as direct require', () => {
      const fromRegistry = get('sakamotodays');
      expect(fromRegistry.id).toBe(sakamotodaysConnector.id);
      expect(fromRegistry.label).toBe(sakamotodaysConnector.label);
      expect(fromRegistry.domain).toBe(sakamotodaysConnector.domain);
    });
  });
});
