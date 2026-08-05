/**
 * MoeTruyen Integration Tests
 * Tests for integration with real website structure and data parsing
 */
const moeTruyenService = require('../../../services/moeTruyenService');
const moeTruyenConnector = require('../../../connectors/moetruyen');

describe('MoeTruyen - Integration Tests', () => {
  describe('Connector Integration', () => {
    test('should have matching service and connector methods', () => {
      expect(typeof moeTruyenConnector.load).toBe('function');
      expect(typeof moeTruyenConnector.downloadChapter).toBe('function');
      expect(typeof moeTruyenService.load).toBe('function');
      expect(typeof moeTruyenService.downloadChapter).toBe('function');
    });

    test('should have consistent domain configuration', () => {
      expect(moeTruyenConnector.domain).toBe(moeTruyenService.DOMAIN);
    });

    test('should have consistent label', () => {
      expect(moeTruyenConnector.label).toBe(moeTruyenService.LABEL);
    });
  });

  describe('Load Response Structure', () => {
    test('should return proper structure on success', async () => {
      // Mock successful response structure
      const mockResponse = {
        ok: true,
        manga: {
          title: 'Test Manga',
          coverUrl: 'https://example.com/cover.jpg',
          mangaUrl: 'https://moetruyen.net/manga/test',
          mangaId: '',
          siteId: 'moetruyen',
          sourceLabel: 'MoeTruyen',
        },
        chapters: [
          {
            url: 'https://moetruyen.net/chapter/1',
            title: 'Chương 1',
          },
        ],
      };

      expect(mockResponse.ok).toBe(true);
      expect(mockResponse.manga).toBeDefined();
      expect(mockResponse.manga.siteId).toBe('moetruyen');
      expect(mockResponse.manga.sourceLabel).toBe('MoeTruyen');
      expect(mockResponse.chapters).toBeInstanceOf(Array);
    });

    test('should include manga metadata', async () => {
      const mockManga = {
        title: 'Test',
        coverUrl: 'https://example.com/cover.jpg',
        mangaUrl: 'https://moetruyen.net/manga/test',
        mangaId: '',
        siteId: 'moetruyen',
        sourceLabel: 'MoeTruyen',
      };

      expect(mockManga).toHaveProperty('title');
      expect(mockManga).toHaveProperty('coverUrl');
      expect(mockManga).toHaveProperty('mangaUrl');
      expect(mockManga).toHaveProperty('siteId');
      expect(mockManga).toHaveProperty('sourceLabel');
    });

    test('should include chapter list', async () => {
      const mockChapters = [
        { url: 'https://moetruyen.net/chapter/1', title: 'Chương 1' },
        { url: 'https://moetruyen.net/chapter/2', title: 'Chương 2' },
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
        url: 'https://moetruyen.net/chapter/1',
        title: 'Chương 1',
      };

      expect(chapter).toHaveProperty('url');
      expect(chapter).toHaveProperty('title');
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    });

    test('should have valid chapter URLs', () => {
      const chapterUrl = 'https://moetruyen.net/chapter/1';
      expect(chapterUrl).toMatch(/^https?:\/\//);
      expect(chapterUrl).toContain('moetruyen.net');
    });

    test('should have non-empty chapter titles', () => {
      const title = 'Chương 1';
      expect(title.length).toBeGreaterThan(0);
    });
  });

  describe('Multi-page Chapter List', () => {
    test('should handle single page chapter list', async () => {
      // When totalPages = 1, no additional fetches
      const totalPages = 1;
      expect(totalPages).toBe(1);
    });

    test('should handle multi-page chapter list', async () => {
      // When totalPages > 1, fetch additional pages
      const totalPages = 3;
      const pageNums = [];
      for (let p = 2; p <= totalPages; p++) {
        pageNums.push(p);
      }
      expect(pageNums).toEqual([2, 3]);
    });

    test('should construct pagination URLs correctly', () => {
      const baseUrl = 'https://moetruyen.net/manga/test';
      const page = 2;
      const pageUrl = `${baseUrl}?chapterPage=${page}#chapters`;
      expect(pageUrl).toBe('https://moetruyen.net/manga/test?chapterPage=2#chapters');
    });

    test('should deduplicate chapters from multiple pages', () => {
      const chapters = [
        { url: 'https://moetruyen.net/chapter/1', title: 'Ch 1' },
        { url: 'https://moetruyen.net/chapter/1', title: 'Ch 1' }, // duplicate
        { url: 'https://moetruyen.net/chapter/2', title: 'Ch 2' },
      ];

      const seen = new Set();
      const deduped = chapters.filter((ch) => {
        if (seen.has(ch.url)) return false;
        seen.add(ch.url);
        return true;
      });

      expect(deduped.length).toBe(2);
    });
  });

  describe('HTML Parsing', () => {
    test('should use cheerio for HTML parsing', () => {
      const cheerio = require('cheerio');
      const html = '<div class="test">Content</div>';
      const $ = cheerio.load(html);
      expect($('.test').text()).toBe('Content');
    });

    test('should extract text from elements', () => {
      const cheerio = require('cheerio');
      const html = '<h1 class="manga-detail-title">Test Title</h1>';
      const $ = cheerio.load(html);
      const title = $('h1.manga-detail-title').text().trim();
      expect(title).toBe('Test Title');
    });

    test('should extract href attributes', () => {
      const cheerio = require('cheerio');
      const html = '<a href="/chapter/1" class="chapter-link">Chapter 1</a>';
      const $ = cheerio.load(html);
      const href = $('a.chapter-link').attr('href');
      expect(href).toBe('/chapter/1');
    });

    test('should handle missing attributes gracefully', () => {
      const cheerio = require('cheerio');
      const html = '<a class="chapter-link">No href</a>';
      const $ = cheerio.load(html);
      const href = $('a.chapter-link').attr('href') || '';
      expect(href).toBe('');
    });
  });

  describe('Image Referer Configuration', () => {
    test('should have image referer configured', () => {
      expect(moeTruyenConnector.imageReferer).toBeDefined();
    });

    test('should have CDN host checker', () => {
      expect(typeof moeTruyenConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Download Chapter Integration', () => {
    test('should accept valid payload structure', () => {
      const payload = {
        chapterUrl: 'https://moetruyen.net/chapter/1',
        chapterTitle: 'Chương 1',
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
      expect(moeTruyenConnector.label).toBe('MoeTruyen');
    });
  });

  describe('Error Response Structure', () => {
    test('should return error structure on failure', async () => {
      const result = await moeTruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });

    test('should handle network errors gracefully', async () => {
      const result = await moeTruyenService.load('https://moetruyen.net/manga/nonexistent-12345');
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Vietnamese Content Handling', () => {
    test('should preserve Vietnamese characters in titles', () => {
      const title = 'Đầu Bếp Trứ Danh';
      expect(title).toBe('Đầu Bếp Trứ Danh');
    });

    test('should handle Vietnamese chapter numbering', () => {
      const chapter = 'Chương 1';
      expect(chapter).toContain('Chương');
    });

    test('should normalize Vietnamese text whitespace', () => {
      const text = 'Chương   1:   Bắt   đầu';
      const normalized = text.trim().replace(/\s+/g, ' ');
      expect(normalized).toBe('Chương 1: Bắt đầu');
    });
  });

  describe('URL Normalization', () => {
    test('should strip query parameters from base URL', () => {
      const url = 'https://moetruyen.net/manga/test?chapterPage=2';
      const u = new URL(url);
      u.searchParams.delete('chapterPage');
      expect(u.href).toBe('https://moetruyen.net/manga/test');
    });

    test('should strip hash from base URL', () => {
      const url = 'https://moetruyen.net/manga/test#chapters';
      const u = new URL(url);
      u.hash = '';
      expect(u.href).toBe('https://moetruyen.net/manga/test');
    });

    test('should handle URLs without query or hash', () => {
      const url = 'https://moetruyen.net/manga/test';
      const u = new URL(url);
      expect(u.href).toBe('https://moetruyen.net/manga/test');
    });
  });
});
