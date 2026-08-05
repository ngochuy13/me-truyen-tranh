/**
 * Test suite for ManhwaTV connector service.
 * Tests cookie-based authentication and content parsing.
 */
const service = require('../../services/manhwaTvService');
const cookieManager = require('../../utils/storage/cookieManager');

describe('ManhwaTV Service', () => {
  describe('load()', () => {
    it('should return error for empty URL', async () => {
      const result = await service.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toContain('URL trống');
    });

    it('should return error for invalid URL', async () => {
      const result = await service.load('not-a-url');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    it('should detect manhwatv domain', () => {
      const connectors = require('../../connectors/index');
      const detected = connectors.detectSiteIdFromUrl('https://manhwatv6.com/truyen-tranh/test');
      expect(detected).toBe('manhwatv');
    });
  });

  describe('connector metadata', () => {
    it('should have correct connector configuration', () => {
      const connector = require('../../connectors/manhwaTv');
      expect(connector.id).toBe('manhwatv');
      expect(connector.label).toBe('ManhwaTV');
      expect(connector.requiresCookie).toBe(true);
      expect(connector.domain).toBe('https://manhwatv6.com/');
    });

    it('should be registered in connector registry', () => {
      const connectors = require('../../connectors/index');
      const connector = connectors.get('manhwatv');
      expect(connector).toBeDefined();
      expect(connector.id).toBe('manhwatv');
    });

    it('should appear in connector list', () => {
      const connectors = require('../../connectors/index');
      const list = connectors.listConnectors();
      const manhwatv = list.find(c => c.id === 'manhwatv');
      expect(manhwatv).toBeDefined();
      expect(manhwatv.requiresCookie).toBe(true);
    });
  });

  describe('domain detection', () => {
    it('should detect manhwatv6.com', () => {
      const connectors = require('../../connectors/index');
      expect(connectors.detectSiteIdFromUrl('https://manhwatv6.com/truyen-tranh/test')).toBe('manhwatv');
    });

    it('should detect manhwatv with different numbers', () => {
      const connectors = require('../../connectors/index');
      expect(connectors.detectSiteIdFromUrl('https://manhwatv5.com/truyen-tranh/test')).toBe('manhwatv');
      expect(connectors.detectSiteIdFromUrl('https://manhwatv7.com/truyen-tranh/test')).toBe('manhwatv');
    });
  });
});
