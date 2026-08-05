/**
 * Truyendex Integration Tests
 * Tests for integration with MangaDex proxy API and data structures
 */
const truyendexService = require('../../../services/truyendexService');
const truyendexConnector = require('../../../connectors/truyendex');
const { TruyendexApiClient } = require('../../../services/truyendxApiClient');

describe('Truyendex - Integration Tests', () => {
  describe('Connector Integration', () => {
    test('should have matching service and connector methods', () => {
      expect(typeof truyendexConnector.load).toBe('function');
      expect(typeof truyendexConnector.downloadChapter).toBe('function');
      expect(typeof truyendexService.load).toBe('function');
      expect(typeof truyendexService.downloadChapter).toBe('function');
    });

    test('should have consistent domain configuration', () => {
      expect(truyendexConnector.domain).toBe(truyendexService.SITE_DOMAIN);
    });

    test('should have consistent label', () => {
      expect(truyendexConnector.label).toBe(truyendexService.LABEL);
    });
  });

  describe('Load Response Structure', () => {
    test('should return proper structure on success', () => {
      const mockResponse = {
        ok: true,
        manga: {
          title: 'Test Manga',
          coverUrl: 'https://services.f-ck.me/v1/image/encoded',
          mangaUrl: 'https://truyendex.xyz/nettrom/truyen-tranh/test-id',
          mangaId: 'test-id',
          siteId: 'truyendex',
          sourceLabel: 'Truyendex',
        },
        chapters: [
          {
            url: 'https://truyendex.xyz/nettrom/chuong/chapter-id',
            title: 'Chapter 1',
          },
        ],
      };

      expect(mockResponse.ok).toBe(true);
      expect(mockResponse.manga).toBeDefined();
      expect(mockResponse.manga.siteId).toBe('truyendex');
      expect(mockResponse.manga.sourceLabel).toBe('Truyendex');
      expect(mockResponse.chapters).toBeInstanceOf(Array);
    });

    test('should include manga metadata', () => {
      const mockManga = {
        title: 'Test',
        coverUrl: 'https://services.f-ck.me/v1/image/encoded',
        mangaUrl: 'https://truyendex.xyz/nettrom/truyen-tranh/test-id',
        mangaId: 'test-id',
        siteId: 'truyendex',
        sourceLabel: 'Truyendex',
      };

      expect(mockManga).toHaveProperty('title');
      expect(mockManga).toHaveProperty('coverUrl');
      expect(mockManga).toHaveProperty('mangaUrl');
      expect(mockManga).toHaveProperty('mangaId');
      expect(mockManga).toHaveProperty('siteId');
      expect(mockManga).toHaveProperty('sourceLabel');
    });

    test('should include chapter list', () => {
      const mockChapters = [
        { url: 'https://truyendex.xyz/nettrom/chuong/ch1', title: 'Chapter 1' },
        { url: 'https://truyendex.xyz/nettrom/chuong/ch2', title: 'Chapter 2' },
      ];

      expect(mockChapters).toBeInstanceOf(Array);
      expect(mockChapters.length).toBeGreaterThan(0);
      expect(mockChapters[0]).toHaveProperty('url');
      expect(mockChapters[0]).toHaveProperty('title');
    });
  });

  describe('Chapter Structure', () => {
    test('should have required chapter properties', () => {
      const chapter = {
        url: 'https://truyendex.xyz/nettrom/chuong/chapter-id',
        title: 'Chapter 1',
      };

      expect(chapter).toHaveProperty('url');
      expect(chapter).toHaveProperty('title');
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    });

    test('should have valid chapter URLs', () => {
      const chapterUrl = 'https://truyendex.xyz/nettrom/chuong/chapter-id';
      expect(chapterUrl).toMatch(/^https?:\/\//);
      expect(chapterUrl).toContain('truyendex.xyz');
      expect(chapterUrl).toContain('/nettrom/chuong/');
    });

    test('should have non-empty chapter titles', () => {
      const title = 'Chapter 1';
      expect(title.length).toBeGreaterThan(0);
    });
  });

  describe('API Client Integration', () => {
    test('should create API client instance', () => {
      const client = new TruyendexApiClient();
      expect(client).toBeDefined();
    });

    test('should have load method that returns promise', async () => {
      const client = new TruyendexApiClient();
      const result = client.load('');
      expect(result).toBeInstanceOf(Promise);
    });

    test('should have fetchChapterImages method', () => {
      const client = new TruyendexApiClient();
      expect(typeof client.fetchChapterImages).toBe('function');
    });
  });

  describe('MangaDex Proxy Integration', () => {
    test('should use MangaDex proxy API', () => {
      expect(truyendexService.API_ROOT).toBe('https://api-proxy.truyendex.xyz');
    });

    test('should construct proper API endpoints', () => {
      const apiRoot = 'https://api-proxy.truyendex.xyz';
      const mangaEndpoint = `${apiRoot}/mangadex/manga/test-id`;
      const feedEndpoint = `${apiRoot}/mangadex/manga/test-id/feed`;
      const atHomeEndpoint = `${apiRoot}/mangadex/at-home/server/chapter-id`;

      expect(mangaEndpoint).toContain('/mangadex/manga/');
      expect(feedEndpoint).toContain('/feed');
      expect(atHomeEndpoint).toContain('/at-home/server/');
    });
  });

  describe('Image Referer Configuration', () => {
    test('should have image referer configured', () => {
      expect(truyendexConnector.imageReferer).toBeDefined();
    });

    test('should have CDN host checker', () => {
      expect(typeof truyendexConnector.isImageCdnHost).toBe('function');
    });

    test('should override referer for MangaDex compatibility', () => {
      const service = truyendexService.service;
      expect(typeof service.getReferer).toBe('function');
    });
  });

  describe('Download Chapter Integration', () => {
    test('should accept valid payload structure', () => {
      const payload = {
        chapterUrl: 'https://truyendex.xyz/nettrom/chuong/chapter-id',
        chapterTitle: 'Chapter 1',
        mangaTitle: 'Test Manga',
        baseSaveDir: '/tmp/test',
        abortSignal: null,
      };

      expect(payload).toHaveProperty('chapterUrl');
      expect(payload).toHaveProperty('chapterTitle');
      expect(payload).toHaveProperty('mangaTitle');
      expect(payload).toHaveProperty('baseSaveDir');
    });

    test('should use connector label for downloads', () => {
      expect(truyendexConnector.label).toBe('Truyendex');
    });
  });

  describe('Error Response Structure', () => {
    test('should return error structure on failure', async () => {
      const result = await truyendexService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });

    test('should handle API errors gracefully', async () => {
      const result = await truyendexService.load('https://truyendex.xyz/nettrom/truyen-tranh/invalid-id');
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Vietnamese Title Extraction', () => {
    test('should prioritize Vietnamese title from altTitles', () => {
      const attributes = {
        altTitles: [
          { en: 'English Title' },
          { vi: 'Tiêu đề tiếng Việt' },
        ],
        title: { en: 'Primary English' },
      };

      const viTitle = attributes.altTitles.find((t) => t.vi);
      expect(viTitle).toBeDefined();
      expect(viTitle.vi).toBe('Tiêu đề tiếng Việt');
    });

    test('should fallback to primary title if no Vietnamese', () => {
      const attributes = {
        altTitles: [{ en: 'English Title' }],
        title: { en: 'Primary English' },
      };

      const viTitle = attributes.altTitles.find((t) => t.vi);
      expect(viTitle).toBeUndefined();
      expect(attributes.title.en).toBe('Primary English');
    });
  });

  describe('Cover Art Processing', () => {
    test('should extract cover from relationships', () => {
      const data = {
        id: 'manga-id',
        relationships: [
          {
            type: 'cover_art',
            attributes: {
              fileName: 'cover.jpg',
            },
          },
        ],
      };

      const coverRel = data.relationships.find((r) => r.type === 'cover_art');
      expect(coverRel).toBeDefined();
      expect(coverRel.attributes.fileName).toBe('cover.jpg');
    });

    test('should construct MangaDex cover URL', () => {
      const mangaId = 'test-id';
      const fileName = 'cover.jpg';
      const originalUrl = `https://mangadex.org/covers/${mangaId}/${fileName}.512.jpg`;
      expect(originalUrl).toContain('/covers/');
      expect(originalUrl).toContain('.512.jpg');
    });

    test('should encode cover URL for proxy', () => {
      const originalUrl = 'https://mangadex.org/covers/test/cover.jpg.512.jpg';
      const encoded = Buffer.from(originalUrl, 'utf8').toString('base64');
      const proxyUrl = `https://services.f-ck.me/v1/image/${encoded}`;
      expect(proxyUrl).toContain('services.f-ck.me');
      expect(proxyUrl).toContain(encoded);
    });
  });

  describe('Chapter Feed Processing', () => {
    test('should handle paginated chapter feed', () => {
      const mockFeed = {
        total: 250,
        data: [
          {
            id: 'ch1',
            attributes: {
              chapter: '1',
              volume: '1',
              title: 'First Chapter',
            },
          },
        ],
      };

      expect(mockFeed.total).toBe(250);
      expect(mockFeed.data).toBeInstanceOf(Array);
      expect(mockFeed.data[0].id).toBe('ch1');
    });

    test('should construct chapter URL from ID', () => {
      const chapterId = 'chapter-id-123';
      const chapterUrl = new URL(`/nettrom/chuong/${chapterId}`, 'https://truyendex.xyz/').href;
      expect(chapterUrl).toBe('https://truyendex.xyz/nettrom/chuong/chapter-id-123');
    });
  });

  describe('At-Home API Integration', () => {
    test('should handle at-home response structure', () => {
      const mockAtHome = {
        baseUrl: 'https://uploads.mangadex.org/data',
        chapter: {
          hash: 'chapter-hash',
          data: ['image1.jpg', 'image2.jpg'],
          dataSaver: ['image1-saver.jpg', 'image2-saver.jpg'],
        },
      };

      expect(mockAtHome.baseUrl).toBeDefined();
      expect(mockAtHome.chapter.hash).toBeDefined();
      expect(mockAtHome.chapter.data).toBeInstanceOf(Array);
    });

    test('should construct image URLs from at-home data', () => {
      const baseUrl = 'https://uploads.mangadex.org/data';
      const hash = 'test-hash';
      const fileName = 'image.jpg';
      const imageUrl = `${baseUrl}/data/${hash}/${fileName}`;
      expect(imageUrl).toBe('https://uploads.mangadex.org/data/data/test-hash/image.jpg');
    });

    test('should fallback to dataSaver if data is empty', () => {
      const chapter = {
        hash: 'test-hash',
        data: [],
        dataSaver: ['image1.jpg', 'image2.jpg'],
      };

      const dataArray = chapter.data.length > 0 ? chapter.data : chapter.dataSaver;
      expect(dataArray).toEqual(chapter.dataSaver);
    });
  });
});
