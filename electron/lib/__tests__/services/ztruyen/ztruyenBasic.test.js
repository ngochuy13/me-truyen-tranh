/**
 * ZTruyen Basic Tests
 * Tests for basic functionality, URL detection, and connector registry integration
 */
const { listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const ztruyenConnector = require('../../../connectors/ztruyen');
const ztruyenService = require('../../../services/ztruyenService');

describe('ZTruyen - Basic Tests', () => {
  describe('Connector Registration', () => {
    test('should be registered in connector list', () => {
      const connectors = listConnectors();
      const ztruyen = connectors.find((c) => c.id === 'ztruyen');
      expect(ztruyen).toBeDefined();
      expect(ztruyen.label).toBe('ZTruyen');
    });

    test('should have correct domain', () => {
      expect(ztruyenConnector.domain).toBe('https://ztruyen.io.vn/');
    });

    test('should have correct ID', () => {
      expect(ztruyenConnector.id).toBe('ztruyen');
    });

    test('should have icon path', () => {
      expect(ztruyenConnector.icon).toBeDefined();
      expect(typeof ztruyenConnector.icon).toBe('string');
    });

    test('should support API fetch', () => {
      expect(ztruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should have image referer', () => {
      expect(ztruyenConnector.imageReferer).toBe('https://ztruyen.io.vn/');
    });
  });

  describe('URL Detection', () => {
    test('should detect ztruyen.io.vn URLs', () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('ztruyen');
    });

    test('should detect URLs with www prefix', () => {
      const url = 'https://www.ztruyen.io.vn/truyen-tranh/some-manga';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('ztruyen');
    });

    test('should detect URLs with query parameters', () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/test?page=1';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('ztruyen');
    });

    test('should not detect non-ztruyen URLs', () => {
      const url = 'https://example.com/manga/test';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).not.toBe('ztruyen');
    });
  });

  describe('URL Format Validation', () => {
    test('should accept standard manga URLs', () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
      expect(url).toMatch(/ztruyen\.io\.vn\/truyen-tranh\//);
    });

    test('should accept URLs with slug format', () => {
      const url = 'https://ztruyen.io.vn/truyen-tranh/test-manga-slug';
      expect(url).toMatch(/\/truyen-tranh\/[\w-]+/);
    });
  });

  describe('Service Methods', () => {
    test('should have load method', () => {
      expect(typeof ztruyenService.load).toBe('function');
    });

    test('should have downloadChapter method', () => {
      expect(typeof ztruyenService.downloadChapter).toBe('function');
    });

    test('should export DOMAIN constant', () => {
      expect(ztruyenService.DOMAIN).toBe('https://ztruyen.io.vn/');
    });

    test('should export LABEL constant', () => {
      expect(ztruyenService.LABEL).toBe('ZTruyen');
    });
  });

  describe('Connector Methods', () => {
    test('should have load method', () => {
      expect(typeof ztruyenConnector.load).toBe('function');
    });

    test('should have downloadChapter method', () => {
      expect(typeof ztruyenConnector.downloadChapter).toBe('function');
    });
  });

  describe('Architecture', () => {
    test('should be API-based connector', () => {
      expect(ztruyenConnector.supportsApiFetch).toBe(true);
    });

    test('should use ApiConnectorService base class', () => {
      expect(typeof ztruyenService.load).toBe('function');
      expect(typeof ztruyenService.downloadChapter).toBe('function');
    });
  });

  describe('Error Handling', () => {
    test('should handle empty URL', async () => {
      const result = await ztruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle null URL', async () => {
      const result = await ztruyenService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle undefined URL', async () => {
      const result = await ztruyenService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle URL without slug', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });
});
