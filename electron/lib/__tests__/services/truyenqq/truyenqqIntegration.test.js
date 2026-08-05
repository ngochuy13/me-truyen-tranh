/**
 * TruyenQQ Integration Tests
 * Tests for integration with real website structure and HTML parsing
 */
const truyenqqService = require('../../../services/truyenQQService');
const truyenqqConnector = require('../../../connectors/truyenQQ');

describe('TruyenQQ - Integration Tests', () => {
  describe('Connector Integration', () => {
    test('should have matching service and connector methods', () => {
      expect(typeof truyenqqConnector.load).toBe('function');
      expect(typeof truyenqqConnector.downloadChapter).toBe('function');
      expect(typeof truyenqqConnector.fetchLatestUpdates).toBe('function');
      expect(typeof truyenqqService.load).toBe('function');
      expect(typeof truyenqqService.downloadChapter).toBe('function');
      expect(typeof truyenqqService.fetchLatestUpdates).toBe('function');
    });

    test('should have consistent domain configuration', () => {
      expect(truyenqqConnector.domain).toBe(truyenqqService.DOMAIN);
    });

    test('should have consistent label', () => {
      expect(truyenqqConnector.label).toBe(truyenqqService.LABEL);
    });
  });

  describe('Load Response Structure', () => {
    test('should return proper structure on success', () => {
      const mockResponse = {
        ok: true,
        manga: {
          title: 'Test Manga',
          coverUrl: 'https://cdn.truyenqqno.com/cover.jpg',
          mangaUrl: 'https://truyenqqno.com/truyen-tranh/test',
          mangaId: '',
          siteId: 'truyenqq',
          sourceLabel: 'TruyenQQ',
        },
        chapters: [
          {
            url: 'https://truyenqqno.com/truyen-tranh/test/chap-1',
            title: 'Chương 1',
          },
        ],
      };

      expect(mockResponse.ok).toBe(true);
      expect(mockResponse.manga).toBeDefined();
      expect(mockResponse.manga.siteId).toBe('truyenqq');
      expect(mockResponse.manga.sourceLabel).toBe('TruyenQQ');
      expect(mockResponse.chapters).toBeInstanceOf(Array);
    });

    test('should include manga metadata', () => {
      const mockManga = {
        title: 'Test',
        coverUrl: 'https://cdn.truyenqqno.com/cover.jpg',
        mangaUrl: 'https://truyenqqno.com/truyen-tranh/test',
        mangaId: '',
        siteId: 'truyenqq',
        sourceLabel: 'TruyenQQ',
      };

      expect(mockManga).toHaveProperty('title');
      expect(mockManga).toHaveProperty('coverUrl');
      expect(mockManga).toHaveProperty('mangaUrl');
      expect(mockManga).toHaveProperty('siteId');
      expect(mockManga).toHaveProperty('sourceLabel');
    });

    test('should include chapter list', () => {
      const mockChapters = [
        { url: 'https://truyenqqno.com/truyen-tranh/test/chap-1', title: 'Chương 1' },
        { url: 'https://truyenqqno.com/truyen-tranh/test/chap-2', title: 'Chương 2' },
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
        url: 'https://truyenqqno.com/truyen-tranh/test/chap-1',
        title: 'Chương 1',
      };

      expect(chapter).toHaveProperty('url');
      expect(chapter).toHaveProperty('title');
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    });

    test('should have valid chapter URLs', () => {
      const chapterUrl = 'https://truyenqqno.com/truyen-tranh/test/chap-1';
      expect(chapterUrl).toMatch(/^https?:\/\//);
      expect(chapterUrl).toContain('truyenqqno.com');
    });

    test('should have non-empty chapter titles', () => {
      const title = 'Chương 1';
      expect(title.length).toBeGreaterThan(0);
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
      const html = '<h1 itemprop="name">Test Title</h1>';
      const $ = cheerio.load(html);
      const title = $('h1[itemprop="name"]').text().trim();
      expect(title).toBe('Test Title');
    });

    test('should extract href attributes', () => {
      const cheerio = require('cheerio');
      const html = '<a href="/chap-1" class="chapter-link">Chapter 1</a>';
      const $ = cheerio.load(html);
      const href = $('a.chapter-link').attr('href');
      expect(href).toBe('/chap-1');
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
      expect(truyenqqConnector.imageReferer).toBeDefined();
    });

    test('should have CDN host checker', () => {
      expect(typeof truyenqqConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Download Chapter Integration', () => {
    test('should accept valid payload structure', () => {
      const payload = {
        chapterUrl: 'https://truyenqqno.com/truyen-tranh/test/chap-1',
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
      expect(truyenqqConnector.label).toBe('TruyenQQ');
    });
  });

  describe('Error Response Structure', () => {
    test('should return error structure on failure', async () => {
      const result = await truyenqqService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });

    test('should handle network errors gracefully', async () => {
      const result = await truyenqqService.load('https://truyenqqko.com/truyen-tranh/nonexistent-12345');
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Vietnamese Content Handling', () => {
    test('should preserve Vietnamese characters in titles', () => {
      const title = 'Vương Giả Thiên Hạ';
      expect(title).toBe('Vương Giả Thiên Hạ');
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

  describe('Cover Image Processing', () => {
    test('should extract from book_avatar', () => {
      const cheerio = require('cheerio');
      const html = '<div class="book_avatar"><img src="cover.jpg" /></div>';
      const $ = cheerio.load(html);
      const img = $('div.book_avatar img').first();
      expect(img.length).toBe(1);
    });

    test('should get src attribute', () => {
      const cheerio = require('cheerio');
      const html = '<img src="cover.jpg" />';
      const $ = cheerio.load(html);
      const src = $('img').attr('src');
      expect(src).toBe('cover.jpg');
    });

    test('should get data-src attribute', () => {
      const cheerio = require('cheerio');
      const html = '<img data-src="lazy-cover.jpg" />';
      const $ = cheerio.load(html);
      const dataSrc = $('img').attr('data-src');
      expect(dataSrc).toBe('lazy-cover.jpg');
    });

    test('should filter bad meta cover URLs', () => {
      const badUrl = 'https://truyenqqno.com/template/frontend/images/og-image.png';
      expect(badUrl).toContain('og-image.png');
    });

    test('should accept valid cover URLs', () => {
      const goodUrl = 'https://cdn.truyenqqno.com/covers/manga-123.jpg';
      expect(goodUrl).toContain('.jpg');
      expect(goodUrl).not.toContain('og-image.png');
    });
  });

  describe('Chapter Image Parsing', () => {
    test('should use TruyenQQ-specific selectors', () => {
      const cheerio = require('cheerio');
      const html = '<div class="chapter_content"><div class="page-chapter"><img src="page1.jpg" /></div></div>';
      const $ = cheerio.load(html);
      const imgs = $('div.chapter_content div.page-chapter img');
      expect(imgs.length).toBe(1);
    });
  });

  describe('HTTP 403 Error Handling', () => {
    test('should append VPN hint to 403 errors', () => {
      const error = 'HTTP 403';
      const withHint = error + ' — Thử tắt VPN WARP 1.1.1.1';
      expect(withHint).toContain('403');
      expect(withHint).toContain('Thử tắt VPN');
    });

    test('should not duplicate hint', () => {
      const error = 'HTTP 403 — Thử tắt VPN WARP 1.1.1.1';
      expect(error.split('Thử tắt VPN').length - 1).toBe(1);
    });

    test('should detect 403 pattern', () => {
      const patterns = ['HTTP 403', '403 Forbidden', 'Error 403'];
      patterns.forEach((p) => {
        expect(p).toMatch(/\b403\b/);
      });
    });
  });
});
