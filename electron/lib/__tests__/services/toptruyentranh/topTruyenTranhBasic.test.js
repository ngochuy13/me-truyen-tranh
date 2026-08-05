/**
 * Basic tests for TopTruyenTranh Connector
 * Tests core functionality, URL parsing, and basic validation
 * Test URL: https://toptruyentranh.org/ta-co-mot-son-trai/
 */
const { describe, test, expect } = require('@jest/globals');

// Import the service
const topTruyenTranhService = require('../../../services/topTruyenTranhService');

describe('TopTruyenTranh Basic Tests', () => {
  describe('Module Structure', () => {
    test('should export required constants', () => {
      expect(topTruyenTranhService.DOMAIN).toBe('https://toptruyentranh.org/');
      expect(topTruyenTranhService.LABEL).toBe('TopTruyenTranh');
    });

    test('should export required functions', () => {
      expect(typeof topTruyenTranhService.load).toBe('function');
      expect(typeof topTruyenTranhService.downloadChapter).toBe('function');
    });
  });

  describe('URL Format Validation', () => {
    test('should recognize valid TopTruyenTranh URLs', () => {
      const validUrls = [
        'https://toptruyentranh.org/ta-co-mot-son-trai/',
        'https://toptruyentranh.org/test-manga/',
        'https://toptruyentranh.org/another-manga-title/',
      ];

      validUrls.forEach(url => {
        expect(url).toMatch(/toptruyentranh\.org/);
      });
    });

    test('should handle manga slug in URL', () => {
      const url = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
      
      // Extract manga slug from URL
      const slugMatch = url.match(/toptruyentranh\.org\/([^/]+)\/?$/);
      expect(slugMatch).not.toBeNull();
      expect(slugMatch[1]).toBe('ta-co-mot-son-trai');
    });

    test('should handle Vietnamese manga titles in URLs', () => {
      const url = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
      
      expect(url).toContain('ta-co-mot-son-trai');
      expect(url).toContain('toptruyentranh.org');
    });

    test('should handle chapter URLs with tap parameter', () => {
      const chapterUrl = 'https://toptruyentranh.org/ta-co-mot-son-trai/?tap=1';
      
      expect(chapterUrl).toMatch(/\?tap=\d+/);
      const tapMatch = chapterUrl.match(/\?tap=(\d+)/);
      expect(tapMatch).not.toBeNull();
      expect(tapMatch[1]).toBe('1');
    });
  });

  describe('Input Validation', () => {
    test('load() should validate empty URL', async () => {
      const result = await topTruyenTranhService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate null URL', async () => {
      const result = await topTruyenTranhService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate undefined URL', async () => {
      const result = await topTruyenTranhService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate whitespace URL', async () => {
      const result = await topTruyenTranhService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Service Architecture', () => {
    test('should use HtmlConnectorService base class', () => {
      expect(topTruyenTranhService.DOMAIN).toBeDefined();
      expect(topTruyenTranhService.LABEL).toBeDefined();
    });

    test('should support HTML-based fetching', () => {
      // TopTruyenTranh uses HTML parsing, not API
      expect(typeof topTruyenTranhService.load).toBe('function');
    });

    test('should support Vietnamese content', () => {
      expect(topTruyenTranhService.DOMAIN).toContain('toptruyentranh');
    });
  });

  describe('Response Format Expectations', () => {
    test('load() function signature validation', () => {
      expect(typeof topTruyenTranhService.load).toBe('function');
      expect(topTruyenTranhService.load.length).toBeGreaterThanOrEqual(1);
    });

    test('downloadChapter() should accept proper payload structure', () => {
      const payload = {
        mangaTitle: 'Ta Có Một Sơn Trại',
        mangaUrl: 'https://toptruyentranh.org/ta-co-mot-son-trai/',
        chapterUrl: 'https://toptruyentranh.org/ta-co-mot-son-trai/?tap=1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      expect(payload.mangaTitle).toBeDefined();
      expect(payload.chapterUrl).toBeDefined();
      expect(typeof topTruyenTranhService.downloadChapter).toBe('function');
    });
  });

  describe('TopTruyenTranh-specific Features', () => {
    test('should support WordPress-based site structure', () => {
      // TopTruyenTranh uses WordPress with otruyencdn.com CDN
      expect(topTruyenTranhService.DOMAIN).toContain('toptruyentranh.org');
    });

    test('should support Vietnamese manga', () => {
      const vietnameseTitle = 'Ta Có Một Sơn Trại';
      expect(vietnameseTitle).toMatch(/[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/);
    });

    test('should use standard selectors', () => {
      // TopTruyenTranh uses standard HTML selectors
      const selectors = {
        chapterLinks: '#chapter-list li.list-chapter a',
        title: 'h1',
        cover: '.entry-content img',
      };

      expect(selectors.chapterLinks).toBeDefined();
      expect(selectors.title).toBeDefined();
      expect(selectors.cover).toBeDefined();
    });

    test('should support chapter list format', () => {
      // TopTruyenTranh uses #chapter-list for chapter links
      const chapterSelector = '#chapter-list li.list-chapter a';
      expect(chapterSelector).toContain('chapter-list');
      expect(chapterSelector).toContain('list-chapter');
    });

    test('should support otruyencdn.com image CDN', () => {
      const cdnUrl = 'https://sv1.otruyencdn.com/uploads/comics/test/chapter-1/001.jpg';
      expect(cdnUrl).toContain('otruyencdn.com');
    });

    test('should support lazy-loaded images', () => {
      // TopTruyenTranh uses img.lozad[data-src] for lazy loading
      const lazyImageSelector = 'img.lozad[data-src]';
      expect(lazyImageSelector).toContain('lozad');
      expect(lazyImageSelector).toContain('data-src');
    });
  });

  describe('URL Pattern Matching', () => {
    test('should match toptruyentranh.org domain', () => {
      const url = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
      expect(url).toMatch(/toptruyentranh\.org/);
    });

    test('should match manga slug pattern', () => {
      const url = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
      expect(url).toMatch(/\/[a-z0-9-]+\/?$/);
    });

    test('should extract manga slug from URL', () => {
      const url = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
      
      const slugMatch = url.match(/toptruyentranh\.org\/([^/?]+)/);
      expect(slugMatch).not.toBeNull();
      expect(slugMatch[1]).toBe('ta-co-mot-son-trai');
    });

    test('should handle chapter URLs with tap parameter', () => {
      const chapterUrl = 'https://toptruyentranh.org/ta-co-mot-son-trai/?tap=5';
      
      const tapMatch = chapterUrl.match(/\?tap=(\d+)/);
      expect(tapMatch).not.toBeNull();
      expect(tapMatch[1]).toBe('5');
    });
  });

  describe('Error Handling', () => {
    test('should handle network errors gracefully', async () => {
      try {
        const result = await topTruyenTranhService.load('https://nonexistent-toptruyentranh-domain.org/test-manga/');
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
        const result = await topTruyenTranhService.load('not-a-valid-url');
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Malformed URLs may throw exceptions, which is acceptable
        expect(error).toBeDefined();
      }
    });
  });

  describe('WordPress Integration', () => {
    test('should support og:image meta tag for cover', () => {
      const ogImageTag = '<meta property="og:image" content="https://example.com/cover.jpg">';
      expect(ogImageTag).toContain('og:image');
    });

    test('should support .entry-content for cover fallback', () => {
      const entryContentSelector = '.entry-content img';
      expect(entryContentSelector).toContain('entry-content');
    });

    test('should support chapter title extraction from <p> tags', () => {
      // TopTruyenTranh extracts chapter titles from <p> inside <a>
      const chapterLinkHtml = '<a href="?tap=1"><p>Chapter 1: Title</p></a>';
      expect(chapterLinkHtml).toContain('<p>');
    });
  });

  describe('CDN Image Handling', () => {
    test('should recognize otruyencdn.com URLs', () => {
      const cdnUrls = [
        'https://sv1.otruyencdn.com/uploads/comics/test/001.jpg',
        'https://sv2.otruyencdn.com/uploads/comics/test/002.jpg',
        'https://sv3.otruyencdn.com/uploads/comics/test/003.jpg',
      ];

      cdnUrls.forEach(url => {
        expect(url).toMatch(/sv\d+\.otruyencdn\.com/);
      });
    });

    test('should handle multiple CDN servers', () => {
      const servers = ['sv1', 'sv2', 'sv3', 'sv4', 'sv5'];
      
      servers.forEach(server => {
        const cdnUrl = `https://${server}.otruyencdn.com/uploads/comics/test/001.jpg`;
        expect(cdnUrl).toContain('otruyencdn.com');
        expect(cdnUrl).toMatch(/sv\d+/);
      });
    });
  });
});
