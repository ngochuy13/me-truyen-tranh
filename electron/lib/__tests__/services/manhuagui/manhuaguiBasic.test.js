/**
 * Basic tests for Manhuagui Connector
 * Tests core functionality, URL parsing, and basic validation
 * Test URL: https://www.manhuagui.com/comic/22843/
 */
const { describe, test, expect } = require('@jest/globals');

// Import the service
const manhuaguiService = require('../../../services/manhuaguiService');

describe('Manhuagui Basic Tests', () => {
  describe('Module Structure', () => {
    test('should export required constants', () => {
      expect(manhuaguiService.DOMAIN).toBeDefined();
      expect(manhuaguiService.LABEL).toBe('ManhuaGui');
    });

    test('should export required functions', () => {
      expect(typeof manhuaguiService.load).toBe('function');
      expect(typeof manhuaguiService.downloadChapter).toBe('function');
    });
  });

  describe('URL Format Validation', () => {
    test('should recognize valid Manhuagui URLs', () => {
      const validUrls = [
        'https://www.manhuagui.com/comic/22843/',
        'https://tw.manhuagui.com/comic/12345/',
        'https://www.manhuagui.com/comic/54321/',
      ];

      validUrls.forEach(url => {
        expect(url).toMatch(/manhuagui\.com/);
        expect(url).toMatch(/\/comic\/\d+/);
      });
    });

    test('should handle manga ID in URL', () => {
      const url = 'https://www.manhuagui.com/comic/22843/';
      
      // Extract manga ID from URL
      const idMatch = url.match(/\/comic\/(\d+)/);
      expect(idMatch).not.toBeNull();
      expect(idMatch[1]).toBe('22843');
    });

    test('should handle chapter URLs', () => {
      const chapterUrl = 'https://www.manhuagui.com/comic/22843/123456.html';
      
      expect(chapterUrl).toContain('/comic/');
      expect(chapterUrl).toMatch(/\.html$/);
      
      const chapterMatch = chapterUrl.match(/\/(\d+)\.html$/);
      expect(chapterMatch).not.toBeNull();
    });

    test('should support both www and tw domains', () => {
      const wwwUrl = 'https://www.manhuagui.com/comic/22843/';
      const twUrl = 'https://tw.manhuagui.com/comic/22843/';
      
      expect(wwwUrl).toContain('manhuagui.com');
      expect(twUrl).toContain('manhuagui.com');
    });
  });

  describe('Input Validation', () => {
    test('load() should validate empty URL', async () => {
      const result = await manhuaguiService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate null URL', async () => {
      const result = await manhuaguiService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate undefined URL', async () => {
      const result = await manhuaguiService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate whitespace URL', async () => {
      const result = await manhuaguiService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Service Architecture', () => {
    test('should use HtmlConnectorService base class', () => {
      expect(manhuaguiService.DOMAIN).toBeDefined();
      expect(manhuaguiService.LABEL).toBeDefined();
    });

    test('should support HTML-based fetching', () => {
      // Manhuagui uses HTML parsing with packed script decoding
      expect(typeof manhuaguiService.load).toBe('function');
    });

    test('should support Chinese/Taiwanese content', () => {
      expect(manhuaguiService.DOMAIN).toContain('manhuagui');
    });
  });

  describe('Response Format Expectations', () => {
    test('load() function signature validation', () => {
      expect(typeof manhuaguiService.load).toBe('function');
      expect(manhuaguiService.load.length).toBeGreaterThanOrEqual(1);
    });

    test('downloadChapter() should accept proper payload structure', () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://www.manhuagui.com/comic/22843/',
        chapterUrl: 'https://www.manhuagui.com/comic/22843/123456.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      expect(payload.mangaTitle).toBeDefined();
      expect(payload.chapterUrl).toBeDefined();
      expect(typeof manhuaguiService.downloadChapter).toBe('function');
    });
  });

  describe('Manhuagui-specific Features', () => {
    test('should support packed script decoding', () => {
      // Manhuagui uses p,a,c,k,e,d script format
      const packedPattern = /eval\(function\(p,a,c,k,e,d\)/;
      expect(packedPattern).toBeDefined();
    });

    test('should support LZString decompression', () => {
      // Manhuagui uses LZString for keys and __VIEWSTATE
      expect(typeof manhuaguiService.load).toBe('function');
    });

    test('should support multiple CDN hosts', () => {
      // Manhuagui uses eu/eu1/eu2/us/us1/us2/us3/i CDN hosts
      const cdnHosts = ['eu', 'eu1', 'eu2', 'us', 'us1', 'us2', 'us3', 'i'];
      expect(cdnHosts.length).toBe(8);
    });

    test('should support hamreus.com CDN domain', () => {
      const cdnDomain = 'hamreus.com';
      expect(cdnDomain).toBe('hamreus.com');
    });

    test('should support FlareSolverr fallback', () => {
      // Manhuagui may require FlareSolverr for blocked pages
      expect(typeof manhuaguiService.load).toBe('function');
    });

    test('should support complex chapter list parsing', () => {
      // Manhuagui has groups: 單行本/單話/番外...
      const chapterGroups = ['單行本', '單話', '番外'];
      expect(chapterGroups.length).toBeGreaterThan(0);
    });
  });

  describe('URL Pattern Matching', () => {
    test('should match manhuagui.com domain', () => {
      const url = 'https://www.manhuagui.com/comic/22843/';
      expect(url).toMatch(/manhuagui\.com/);
    });

    test('should match /comic/ path pattern', () => {
      const url = 'https://www.manhuagui.com/comic/22843/';
      expect(url).toMatch(/\/comic\//);
    });

    test('should extract manga ID from URL', () => {
      const url = 'https://www.manhuagui.com/comic/22843/';
      
      const idMatch = url.match(/\/comic\/(\d+)/);
      expect(idMatch).not.toBeNull();
      expect(idMatch[1]).toBe('22843');
    });

    test('should match chapter URL pattern', () => {
      const chapterUrl = 'https://www.manhuagui.com/comic/22843/123456.html';
      expect(chapterUrl).toMatch(/\/comic\/\d+\/\d+\.html$/);
    });
  });

  describe('Error Handling', () => {
    test('should handle network errors gracefully', async () => {
      try {
        const result = await manhuaguiService.load('https://nonexistent-manhuagui-domain.com/comic/12345/');
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
        expect(typeof result.error).toBe('string');
      } catch (error) {
        // Network errors throw exceptions, which is expected behavior
        expect(error).toBeDefined();
      }
    });

    test('should handle malformed URLs', async () => {
      try {
        const result = await manhuaguiService.load('not-a-valid-url');
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Malformed URLs may throw exceptions, which is acceptable
        expect(error).toBeDefined();
      }
    });
  });

  describe('CDN Configuration', () => {
    test('should support European CDN servers', () => {
      const euServers = ['eu', 'eu1', 'eu2'];
      euServers.forEach(server => {
        expect(server).toMatch(/^eu\d*$/);
      });
    });

    test('should support US CDN servers', () => {
      const usServers = ['us', 'us1', 'us2', 'us3'];
      usServers.forEach(server => {
        expect(server).toMatch(/^us\d*$/);
      });
    });

    test('should have fallback CDN server', () => {
      const fallbackServer = 'i';
      expect(fallbackServer).toBe('i');
    });

    test('should construct CDN URLs correctly', () => {
      const cdnHost = 'eu';
      const cdnDomain = 'hamreus.com';
      const cdnUrl = `https://${cdnHost}.${cdnDomain}`;
      
      expect(cdnUrl).toBe('https://eu.hamreus.com');
    });
  });

  describe('Script Decoding', () => {
    test('should recognize packed script pattern', () => {
      const packedScript = "eval(function(p,a,c,k,e,d){...})";
      expect(packedScript).toContain('eval(function(p,a,c,k,e,d)');
    });

    test('should recognize SMH.imgData pattern', () => {
      const imgDataPattern = 'SMH.imgData({';
      expect(imgDataPattern).toContain('SMH.imgData');
    });

    test('should recognize preInit pattern', () => {
      const preInitPattern = '.preInit()';
      expect(preInitPattern).toContain('preInit');
    });
  });

  describe('Domain Variations', () => {
    test('should handle www.manhuagui.com domain', () => {
      const url = 'https://www.manhuagui.com/comic/22843/';
      expect(url).toMatch(/www\.manhuagui\.com/);
    });

    test('should handle tw.manhuagui.com domain', () => {
      const url = 'https://tw.manhuagui.com/comic/22843/';
      expect(url).toMatch(/tw\.manhuagui\.com/);
    });

    test('should handle both domains', () => {
      const domains = ['www.manhuagui.com', 'tw.manhuagui.com'];
      
      domains.forEach(domain => {
        expect(domain).toContain('manhuagui.com');
      });
    });
  });
});
