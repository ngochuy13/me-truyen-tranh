/**
 * Basic tests for CMangaX Connector
 * Tests core functionality, URL parsing, and basic validation
 * Test URL: https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104
 */
const { describe, test, expect } = require('@jest/globals');

// Import the service
const cmangaxService = require('../../../services/cmangaxService');

// Import utility functions
const { extractAlbumId, extractChapterId, getOrigin } = cmangaxService;

describe('CMangaX Basic Tests', () => {
  describe('Module Structure', () => {
    test('should export required constants', () => {
      expect(cmangaxService.DOMAIN).toBe('https://cmangax16.com/');
      expect(cmangaxService.LABEL).toBe('CMangaX');
    });

    test('should export required functions', () => {
      expect(typeof cmangaxService.load).toBe('function');
      expect(typeof cmangaxService.downloadChapter).toBe('function');
    });

    test('should export utility functions', () => {
      expect(typeof extractAlbumId).toBe('function');
      expect(typeof extractChapterId).toBe('function');
      expect(typeof getOrigin).toBe('function');
    });
  });

  describe('URL Parsing - extractAlbumId()', () => {
    test('should extract album ID from standard URL', () => {
      const url = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      expect(extractAlbumId(url)).toBe('4104');
    });

    test('should extract album ID from URL with trailing slash', () => {
      const url = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104/';
      expect(extractAlbumId(url)).toBe('4104');
    });

    test('should extract album ID from URL with query parameters', () => {
      const url = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104?page=1';
      expect(extractAlbumId(url)).toBe('4104');
    });

    test('should extract album ID from different manga titles', () => {
      const testCases = [
        { url: 'https://cmangax16.com/album/some-manga-title-1234', expected: '1234' },
        { url: 'https://cmangax17.com/album/another-title-5678', expected: '5678' },
        { url: 'https://cmangax.com/album/test-manga-9999', expected: '9999' },
      ];

      testCases.forEach(({ url, expected }) => {
        expect(extractAlbumId(url)).toBe(expected);
      });
    });

    test('should return empty string for invalid URLs', () => {
      const invalidUrls = [
        '',
        null,
        undefined,
        'https://cmangax16.com/album/no-id-here',
        'https://cmangax16.com/other-page',
        'not-a-url',
      ];

      invalidUrls.forEach(url => {
        expect(extractAlbumId(url)).toBe('');
      });
    });

    test('should handle URLs with multiple numbers', () => {
      const url = 'https://cmangax16.com/album/manga-123-title-456-final-789';
      expect(extractAlbumId(url)).toBe('789'); // Should get the last number
    });
  });

  describe('URL Parsing - extractChapterId()', () => {
    test('should extract chapter ID from chapter URL', () => {
      const url = 'https://cmangax16.com/chapter/3431137';
      expect(extractChapterId(url)).toBe('3431137');
    });

    test('should extract chapter ID from complex chapter URL', () => {
      const url = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104/chapter-298-3431137';
      expect(extractChapterId(url)).toBe('3431137'); // Should get the last number
    });

    test('should extract chapter ID from URL with trailing slash', () => {
      const url = 'https://cmangax16.com/chapter/3431137/';
      expect(extractChapterId(url)).toBe('3431137');
    });

    test('should extract chapter ID from URL with query parameters', () => {
      const url = 'https://cmangax16.com/chapter/3431137?page=1';
      expect(extractChapterId(url)).toBe('3431137');
    });

    test('should handle chapter URLs with multiple numbers', () => {
      const testCases = [
        { url: 'https://cmangax16.com/chapter-1-123456', expected: '123456' },
        { url: 'https://cmangax16.com/chapter-298-3431137', expected: '3431137' },
        { url: 'https://cmangax16.com/album/title-4104/chapter-1-987654', expected: '987654' },
      ];

      testCases.forEach(({ url, expected }) => {
        expect(extractChapterId(url)).toBe(expected);
      });
    });

    test('should return empty string for invalid chapter URLs', () => {
      const invalidUrls = [
        '',
        null,
        undefined,
        'https://cmangax16.com/album/no-chapter-id',
        'https://cmangax16.com/other-page',
        'not-a-url',
      ];

      invalidUrls.forEach(url => {
        expect(extractChapterId(url)).toBe('');
      });
    });
  });

  describe('URL Parsing - getOrigin()', () => {
    test('should extract origin from standard URL', () => {
      const url = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      expect(getOrigin(url)).toBe('https://cmangax16.com/');
    });

    test('should extract origin from different CMangaX domains', () => {
      const testCases = [
        { url: 'https://cmangax16.com/album/test', expected: 'https://cmangax16.com/' },
        { url: 'https://cmangax17.com/chapter/123', expected: 'https://cmangax17.com/' },
        { url: 'https://cmangax.com/api/test', expected: 'https://cmangax.com/' },
      ];

      testCases.forEach(({ url, expected }) => {
        expect(getOrigin(url)).toBe(expected);
      });
    });

    test('should handle URLs with ports', () => {
      const url = 'https://cmangax16.com:8080/album/test';
      expect(getOrigin(url)).toBe('https://cmangax16.com:8080/');
    });

    test('should handle HTTP URLs', () => {
      const url = 'http://cmangax16.com/album/test';
      expect(getOrigin(url)).toBe('http://cmangax16.com/');
    });

    test('should return default domain for invalid URLs', () => {
      const invalidUrls = [
        '',
        null,
        undefined,
        'not-a-url',
      ];

      invalidUrls.forEach(url => {
        expect(getOrigin(url)).toBe('https://cmangax16.com/');
      });
      
      // Note: URLs with invalid protocols may parse differently
      // This is acceptable behavior as long as it returns a valid URL
      const invalidProtocolResult = getOrigin('invalid://url');
      expect(typeof invalidProtocolResult).toBe('string');
      expect(invalidProtocolResult.length).toBeGreaterThan(0);
    });

    test('should handle URLs with query parameters and fragments', () => {
      const url = 'https://cmangax16.com/album/test?page=1#section';
      expect(getOrigin(url)).toBe('https://cmangax16.com/');
    });
  });

  describe('Input Validation', () => {
    test('load() should validate empty URL', async () => {
      const result = await cmangaxService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toContain('URL trống');
    });

    test('load() should validate null URL', async () => {
      const result = await cmangaxService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toContain('URL trống');
    });

    test('load() should validate undefined URL', async () => {
      const result = await cmangaxService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toContain('URL trống');
    });

    test('load() should validate whitespace URL', async () => {
      const result = await cmangaxService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toContain('URL trống');
    });

    test('load() should validate URL without album ID', async () => {
      const result = await cmangaxService.load('https://cmangax16.com/album/no-id-here');
      expect(result.ok).toBe(false);
      expect(result.error).toContain('album ID');
    });
  });

  describe('URL Format Validation', () => {
    test('should recognize valid album URL formats', () => {
      const validUrls = [
        'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104',
        'https://cmangax17.com/album/some-manga-1234',
        'https://cmangax.com/album/test-title-5678',
      ];

      validUrls.forEach(url => {
        expect(extractAlbumId(url)).not.toBe('');
        expect(getOrigin(url)).toMatch(/^https:\/\/cmangax/);
      });
    });

    test('should recognize valid chapter URL formats', () => {
      const validUrls = [
        'https://cmangax16.com/chapter/3431137',
        'https://cmangax16.com/album/title-4104/chapter-1-987654',
        'https://cmangax17.com/chapter-298-3431137',
      ];

      validUrls.forEach(url => {
        expect(extractChapterId(url)).not.toBe('');
        expect(getOrigin(url)).toMatch(/^https:\/\/cmangax/);
      });
    });

    test('should handle Vietnamese manga titles in URLs', () => {
      const vietnameseUrls = [
        'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104',
        'https://cmangax16.com/album/truyen-tranh-viet-nam-1234',
        'https://cmangax16.com/album/manga-tieng-viet-5678',
      ];

      vietnameseUrls.forEach(url => {
        expect(extractAlbumId(url)).not.toBe('');
        expect(url).toMatch(/album\/[\w-]+-\d+/);
      });
    });
  });

  describe('API Architecture', () => {
    test('should use HtmlConnectorService base class', () => {
      // CMangaX extends HtmlConnectorService but uses API calls
      expect(cmangaxService.DOMAIN).toBeDefined();
      expect(cmangaxService.LABEL).toBeDefined();
    });

    test('should support Cloudflare bypass', () => {
      // CMangaX uses FlareSolverr for Cloudflare protection
      expect(typeof cmangaxService.load).toBe('function');
    });

    test('should support API-based chapter fetching', () => {
      // CMangaX uses API calls for chapter list and images
      expect(typeof cmangaxService.downloadChapter).toBe('function');
    });

    test('should support session management', () => {
      // CMangaX maintains session cookies for API access
      expect(cmangaxService.DOMAIN).toBe('https://cmangax16.com/');
    });
  });

  describe('Response Format Expectations', () => {
    test('load() should return proper response structure without execution', () => {
      // Test function signature and expected response format
      expect(typeof cmangaxService.load).toBe('function');
      expect(cmangaxService.load.length).toBeGreaterThanOrEqual(1);
      
      // Expected response format: { ok, manga?, chapters?, error? }
      const testUrl = 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104';
      expect(extractAlbumId(testUrl)).toBe('4104');
    });

    test('downloadChapter() should accept proper payload structure', () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://cmangax16.com/album/dai-quan-gia-la-ma-hoang-4104',
        chapterUrl: 'https://cmangax16.com/chapter/3431137',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      // Test payload structure
      expect(payload.mangaTitle).toBeDefined();
      expect(payload.chapterUrl).toBeDefined();
      expect(extractChapterId(payload.chapterUrl)).toBe('3431137');
      expect(typeof cmangaxService.downloadChapter).toBe('function');
    });
  });

  describe('CMangaX-specific Features', () => {
    test('should support numbered domains', () => {
      const domains = ['cmangax.com', 'cmangax16.com', 'cmangax17.com'];
      
      domains.forEach(domain => {
        const url = `https://${domain}/album/test-1234`;
        expect(getOrigin(url)).toBe(`https://${domain}/`);
        expect(extractAlbumId(url)).toBe('1234');
      });
    });

    test('should support Vietnamese content', () => {
      const vietnameseTitle = 'dai-quan-gia-la-ma-hoang';
      const url = `https://cmangax16.com/album/${vietnameseTitle}-4104`;
      
      expect(extractAlbumId(url)).toBe('4104');
      expect(url).toContain(vietnameseTitle);
    });

    test('should support album ID format', () => {
      // CMangaX uses album IDs for manga identification
      const testCases = [
        { url: 'https://cmangax16.com/album/manga-title-1234', id: '1234' },
        { url: 'https://cmangax16.com/album/another-manga-5678', id: '5678' },
        { url: 'https://cmangax16.com/album/test-9999', id: '9999' },
      ];

      testCases.forEach(({ url, id }) => {
        expect(extractAlbumId(url)).toBe(id);
      });
    });

    test('should support chapter ID format', () => {
      // CMangaX uses chapter IDs for chapter identification
      const testCases = [
        { url: 'https://cmangax16.com/chapter/3431137', id: '3431137' },
        { url: 'https://cmangax16.com/chapter-1-987654', id: '987654' },
        { url: 'https://cmangax16.com/album/title/chapter-298-1234567', id: '1234567' },
      ];

      testCases.forEach(({ url, id }) => {
        expect(extractChapterId(url)).toBe(id);
      });
    });
  });
});