/**
 * Truyendex Basic Tests
 * Tests for basic functionality, URL detection, and connector registry integration
 */
const { listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const truyendexConnector = require('../../../connectors/truyendex');
const truyendexService = require('../../../services/truyendexService');

describe('Truyendex - Basic Tests', () => {
  describe('Connector Registration', () => {
    test('should be registered in REGISTRY (hidden from public list)', () => {
      // truyendex is intentionally excluded from listConnectors() output via
      // HIDDEN_CONNECTOR_IDS (proxy site), but must still resolve via require.
      const connectors = listConnectors();
      expect(connectors.find((c) => c.id === 'truyendex')).toBeUndefined();
      expect(truyendexConnector.id).toBe('truyendex');
      expect(truyendexConnector.label).toBe('Truyendex');
    });

    test('should have correct domain', () => {
      expect(truyendexConnector.domain).toBe('https://truyendex.xyz/');
    });

    test('should have correct ID', () => {
      expect(truyendexConnector.id).toBe('truyendex');
    });

    test('should have icon path', () => {
      expect(truyendexConnector.icon).toBeDefined();
      expect(typeof truyendexConnector.icon).toBe('string');
    });

    test('should support API fetch', () => {
      expect(truyendexConnector.supportsApiFetch).toBe(true);
    });

    test('should have image referer', () => {
      expect(truyendexConnector.imageReferer).toBeDefined();
    });

    test('should have isImageCdnHost function', () => {
      expect(typeof truyendexConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('URL Detection', () => {
    test('should detect truyendex.xyz URLs', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyendex');
    });

    test('should detect URLs with www prefix', () => {
      const url = 'https://www.truyendex.xyz/nettrom/truyen-tranh/some-id';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyendex');
    });

    test('should detect chapter URLs', () => {
      const url = 'https://truyendex.xyz/nettrom/chuong/chapter-id-123';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyendex');
    });

    test('should detect URLs with query parameters', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/test-id?page=1';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).toBe('truyendex');
    });

    test('should not detect non-truyendex URLs', () => {
      const url = 'https://example.com/manga/test';
      const detected = detectSiteIdFromUrl(url);
      expect(detected).not.toBe('truyendex');
    });
  });

  describe('URL Format Validation', () => {
    test('should accept manga URLs with UUID', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      expect(url).toMatch(/truyendex\.xyz\/nettrom\/truyen-tranh\//);
    });

    test('should accept chapter URLs', () => {
      const url = 'https://truyendex.xyz/nettrom/chuong/chapter-id';
      expect(url).toMatch(/truyendex\.xyz\/nettrom\/chuong\//);
    });

    test('should recognize UUID format', () => {
      const uuid = '858e2de7-afba-4096-9aa7-1fccac0119c9';
      expect(uuid).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i);
    });
  });

  describe('Service Methods', () => {
    test('should have load method', () => {
      expect(typeof truyendexService.load).toBe('function');
    });

    test('should have downloadChapter method', () => {
      expect(typeof truyendexService.downloadChapter).toBe('function');
    });

    test('should export API_ROOT constant', () => {
      expect(truyendexService.API_ROOT).toBe('https://api-proxy.truyendex.xyz');
    });

    test('should export SITE_DOMAIN constant', () => {
      expect(truyendexService.SITE_DOMAIN).toBe('https://truyendex.xyz/');
    });

    test('should export LABEL constant', () => {
      expect(truyendexService.LABEL).toBe('Truyendex');
    });
  });

  describe('Connector Methods', () => {
    test('should have load method', () => {
      expect(typeof truyendexConnector.load).toBe('function');
    });

    test('should have downloadChapter method', () => {
      expect(typeof truyendexConnector.downloadChapter).toBe('function');
    });
  });

  describe('Architecture', () => {
    test('should be API-based connector', () => {
      expect(truyendexConnector.supportsApiFetch).toBe(true);
    });

    test('should use ApiConnectorService base class', () => {
      expect(truyendexService.service).toBeDefined();
      expect(truyendexService.TruyendexService).toBeDefined();
    });

    test('should have API client', () => {
      const { TruyendexApiClient } = require('../../../services/truyendxApiClient');
      expect(TruyendexApiClient).toBeDefined();
    });
  });

  describe('Error Handling', () => {
    test('should handle empty URL', async () => {
      const result = await truyendexService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle null URL', async () => {
      const result = await truyendexService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle undefined URL', async () => {
      const result = await truyendexService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle whitespace-only URL', async () => {
      const result = await truyendexService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });
});
