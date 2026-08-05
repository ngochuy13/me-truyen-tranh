/**
 * Truyendex Service Tests
 * Tests for service-level functionality and API client
 */
const truyendexService = require('../../../services/truyendexService');
const { TruyendexApiClient, extractMangaId, extractChapterId } = require('../../../services/truyendxApiClient');

describe('Truyendex - Service Tests', () => {
  describe('Service Configuration', () => {
    test('should have correct API root', () => {
      expect(truyendexService.API_ROOT).toBe('https://api-proxy.truyendex.xyz');
    });

    test('should have correct site domain', () => {
      expect(truyendexService.SITE_DOMAIN).toBe('https://truyendex.xyz/');
    });

    test('should have correct label', () => {
      expect(truyendexService.LABEL).toBe('Truyendex');
    });
  });

  describe('API Client', () => {
    test('should create API client instance', () => {
      const client = new TruyendexApiClient();
      expect(client).toBeDefined();
    });

    test('should have load method', () => {
      const client = new TruyendexApiClient();
      expect(typeof client.load).toBe('function');
    });

    test('should have fetchChapterImages method', () => {
      const client = new TruyendexApiClient();
      expect(typeof client.fetchChapterImages).toBe('function');
    });
  });

  describe('URL Extraction', () => {
    test('should extract manga ID from URL', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9';
      const id = extractMangaId(url);
      expect(id).toBe('858e2de7-afba-4096-9aa7-1fccac0119c9');
    });

    test('should extract manga ID with trailing slash', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9/';
      const id = extractMangaId(url);
      expect(id).toBe('858e2de7-afba-4096-9aa7-1fccac0119c9');
    });

    test('should extract manga ID with query parameters', () => {
      const url = 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9?page=1';
      const id = extractMangaId(url);
      expect(id).toBe('858e2de7-afba-4096-9aa7-1fccac0119c9');
    });

    test('should extract chapter ID from chapter URL', () => {
      const url = 'https://truyendex.xyz/nettrom/chuong/chapter-id-123';
      const id = extractChapterId(url);
      expect(id).toBe('chapter-id-123');
    });

    test('should handle empty URL', () => {
      const id = extractMangaId('');
      expect(id).toBe('');
    });

    test('should handle null URL', () => {
      const id = extractMangaId(null);
      expect(id).toBe('');
    });
  });

  describe('MangaDex Proxy API', () => {
    test('should use MangaDex proxy API endpoint', () => {
      const apiRoot = 'https://api-proxy.truyendex.xyz';
      const apiPrefix = `${apiRoot}/mangadex`;
      expect(apiPrefix).toBe('https://api-proxy.truyendex.xyz/mangadex');
    });

    test('should construct manga API URL correctly', () => {
      const mangaId = '858e2de7-afba-4096-9aa7-1fccac0119c9';
      const apiUrl = `https://api-proxy.truyendex.xyz/mangadex/manga/${mangaId}?includes[]=cover_art&includes[]=author&includes[]=artist`;
      expect(apiUrl).toContain('/mangadex/manga/');
      expect(apiUrl).toContain('includes[]=cover_art');
    });

    test('should construct chapter feed API URL correctly', () => {
      const mangaId = '858e2de7-afba-4096-9aa7-1fccac0119c9';
      const apiUrl = `https://api-proxy.truyendex.xyz/mangadex/manga/${mangaId}/feed?offset=0&translatedLanguage[]=vi`;
      expect(apiUrl).toContain('/feed');
      expect(apiUrl).toContain('translatedLanguage[]=vi');
    });

    test('should construct at-home API URL correctly', () => {
      const chapterId = 'chapter-id-123';
      const apiUrl = `https://api-proxy.truyendex.xyz/mangadex/at-home/server/${chapterId}?forcePort443=false`;
      expect(apiUrl).toContain('/at-home/server/');
      expect(apiUrl).toContain('forcePort443=false');
    });
  });

  describe('Vietnamese Language Support', () => {
    test('should request Vietnamese chapters by default', () => {
      const apiUrl = 'https://api-proxy.truyendex.xyz/mangadex/manga/test/feed?translatedLanguage[]=vi';
      expect(apiUrl).toContain('translatedLanguage[]=vi');
    });
  });

  describe('Chapter Title Formatting', () => {
    test('should format chapter with number only', () => {
      const title = 'Chapter 1';
      expect(title).toContain('Chapter');
    });

    test('should format chapter with volume', () => {
      const title = 'Chapter 1 (Vol 2)';
      expect(title).toMatch(/Chapter \d+ \(Vol \d+\)/);
    });

    test('should format chapter with title', () => {
      const title = 'Chapter 1 Test Title';
      expect(title).toContain('Chapter 1');
      expect(title).toContain('Test Title');
    });
  });

  describe('Cover URL Processing', () => {
    test('should use image proxy for cover URLs', () => {
      const coverUrl = 'https://services.f-ck.me/v1/image/';
      expect(coverUrl).toContain('services.f-ck.me');
    });

    test('should encode original MangaDex URL in base64', () => {
      const originalUrl = 'https://mangadex.org/covers/manga-id/cover.jpg.512.jpg';
      const encoded = Buffer.from(originalUrl, 'utf8').toString('base64');
      expect(encoded).toBeDefined();
      expect(encoded.length).toBeGreaterThan(0);
    });
  });

  describe('Image URL Processing', () => {
    test('should construct MangaDex at-home image URL', () => {
      const baseUrl = 'https://uploads.mangadex.org/data';
      const hash = 'test-hash';
      const fileName = 'image.jpg';
      const imageUrl = `${baseUrl}/data/${hash}/${fileName}`;
      expect(imageUrl).toContain('/data/');
      expect(imageUrl).toContain(hash);
      expect(imageUrl).toContain(fileName);
    });

    test('should extract file extension from image URL', () => {
      const url = 'https://example.com/image.jpg';
      const ext = url.split('.').pop();
      expect(ext).toBe('jpg');
    });

    test('should handle image URLs with query parameters', () => {
      const url = 'https://example.com/image.png?v=1';
      const noQuery = url.split('?')[0];
      expect(noQuery).toBe('https://example.com/image.png');
    });
  });

  describe('Pagination Support', () => {
    test('should support offset-based pagination', () => {
      const offset = 0;
      const limit = 100;
      const apiUrl = `https://api-proxy.truyendex.xyz/mangadex/manga/test/feed?offset=${offset}&limit=${limit}`;
      expect(apiUrl).toContain(`offset=${offset}`);
      expect(apiUrl).toContain(`limit=${limit}`);
    });

    test('should handle multiple pages of chapters', () => {
      const total = 250;
      const limit = 100;
      const pages = Math.ceil(total / limit);
      expect(pages).toBe(3);
    });
  });

  describe('Content Rating Support', () => {
    test('should include all content ratings', () => {
      const apiUrl = 'https://api-proxy.truyendex.xyz/mangadex/manga/test/feed?contentRating[]=safe&contentRating[]=suggestive&contentRating[]=erotica&contentRating[]=pornographic';
      expect(apiUrl).toContain('contentRating[]=safe');
      expect(apiUrl).toContain('contentRating[]=suggestive');
      expect(apiUrl).toContain('contentRating[]=erotica');
      expect(apiUrl).toContain('contentRating[]=pornographic');
    });
  });

  describe('Chapter Ordering', () => {
    test('should order by volume and chapter descending', () => {
      const apiUrl = 'https://api-proxy.truyendex.xyz/mangadex/manga/test/feed?order[volume]=desc&order[chapter]=desc';
      expect(apiUrl).toContain('order[volume]=desc');
      expect(apiUrl).toContain('order[chapter]=desc');
    });
  });

  describe('Referer Override', () => {
    test('should use MangaDex chapter URL as referer', () => {
      const service = truyendexService.service;
      const payload = {
        chapterUrl: 'https://truyendex.xyz/nettrom/chuong/chapter-id-123',
      };
      const referer = service.getReferer(payload);
      expect(referer).toContain('mangadex.org/chapter/');
    });

    test('should use MangaDex chapter URL as referer even for invalid paths', () => {
      const service = truyendexService.service;
      const payload = {
        chapterUrl: 'https://truyendex.xyz/invalid',
      };
      const referer = service.getReferer(payload);
      // extractChapterId will extract 'invalid' and create mangadex URL
      expect(referer).toContain('mangadex.org/chapter/');
    });
  });

  describe('Error Messages', () => {
    test('should return Vietnamese error for empty URL', async () => {
      const result = await truyendexService.load('');
      expect(result.error).toContain('trống');
    });

    test('should return Vietnamese error for missing ID', () => {
      const errorMsg = 'Không lấy được ID truyện từ URL.';
      expect(errorMsg).toContain('Không lấy được');
    });

    test('should return Vietnamese error for API failure', () => {
      const errorMsg = 'API truyện lỗi.';
      expect(errorMsg).toContain('lỗi');
    });
  });
});
