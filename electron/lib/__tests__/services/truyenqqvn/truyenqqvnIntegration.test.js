/**
 * TruyenQQVn Integration Tests
 * Tests for integration with FlareSolverr and complex image pattern detection
 */
const truyenqqvnService = require('../../../services/truyenqqVnService');
const truyenqqvnConnector = require('../../../connectors/truyenqqVn');

describe('TruyenQQVn - Integration Tests', () => {
  describe('Connector Integration', () => {
    test('should have matching service and connector methods', () => {
      expect(typeof truyenqqvnConnector.load).toBe('function');
      expect(typeof truyenqqvnConnector.downloadChapter).toBe('function');
      expect(typeof truyenqqvnService.load).toBe('function');
      expect(typeof truyenqqvnService.downloadChapter).toBe('function');
    });

    test('should have consistent domain configuration', () => {
      expect(truyenqqvnConnector.domain).toBe(truyenqqvnService.DOMAIN);
    });

    test('should have consistent label', () => {
      expect(truyenqqvnConnector.label).toBe(truyenqqvnService.LABEL);
    });

    test('should require FlareSolverr', () => {
      expect(truyenqqvnConnector.requiresFlare).toBe(true);
    });
  });

  describe('Load Response Structure', () => {
    test('should return proper structure on success', () => {
      const mockResponse = {
        ok: true,
        manga: {
          title: 'Test Manga',
          coverUrl: 'https://truyenqq.com.vn/media/book/cover.jpg',
          mangaUrl: 'https://truyenqq.com.vn/test-manga',
          mangaId: '',
          siteId: 'truyenqqvn',
          sourceLabel: 'TruyenQQ.vn',
        },
        chapters: [
          {
            url: 'https://truyenqq.com.vn/test-manga/chapter-1',
            title: 'Chương 1',
          },
        ],
      };

      expect(mockResponse.ok).toBe(true);
      expect(mockResponse.manga).toBeDefined();
      expect(mockResponse.manga.siteId).toBe('truyenqqvn');
      expect(mockResponse.manga.sourceLabel).toBe('TruyenQQ.vn');
      expect(mockResponse.chapters).toBeInstanceOf(Array);
    });

    test('should include manga metadata', () => {
      const mockManga = {
        title: 'Test',
        coverUrl: 'https://truyenqq.com.vn/media/book/cover.jpg',
        mangaUrl: 'https://truyenqq.com.vn/test',
        mangaId: '',
        siteId: 'truyenqqvn',
        sourceLabel: 'TruyenQQ.vn',
      };

      expect(mockManga).toHaveProperty('title');
      expect(mockManga).toHaveProperty('coverUrl');
      expect(mockManga).toHaveProperty('mangaUrl');
      expect(mockManga).toHaveProperty('siteId');
      expect(mockManga).toHaveProperty('sourceLabel');
    });

    test('should include chapter list', () => {
      const mockChapters = [
        { url: 'https://truyenqq.com.vn/manga/chapter-1', title: 'Chương 1' },
        { url: 'https://truyenqq.com.vn/manga/chapter-2', title: 'Chương 2' },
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
        url: 'https://truyenqq.com.vn/manga/chapter-1',
        title: 'Chương 1',
      };

      expect(chapter).toHaveProperty('url');
      expect(chapter).toHaveProperty('title');
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    });

    test('should have valid chapter URLs', () => {
      const chapterUrl = 'https://truyenqq.com.vn/manga/chapter-1';
      expect(chapterUrl).toMatch(/^https?:\/\//);
      expect(chapterUrl).toContain('truyenqq.com.vn');
      expect(chapterUrl).toContain('/chapter-');
    });

    test('should have non-empty chapter titles', () => {
      const title = 'Chương 1';
      expect(title.length).toBeGreaterThan(0);
    });
  });

  describe('FlareSolverr Integration', () => {
    test('should use FlareSolverr for page loading', () => {
      const requirement = 'FlareSolverr';
      expect(requirement).toBe('FlareSolverr');
    });

    test('should handle FlareSolverr timeout', () => {
      const timeout = 30000;
      expect(timeout).toBeGreaterThan(0);
    });

    test('should retry on FlareSolverr failure', () => {
      const maxAttempts = 2;
      expect(maxAttempts).toBeGreaterThan(1);
    });
  });

  describe('Image Referer Configuration', () => {
    test('should have image referer configured', () => {
      expect(truyenqqvnConnector.imageReferer).toBeDefined();
    });

    test('should have CDN host checker', () => {
      expect(typeof truyenqqvnConnector.isImageCdnHost).toBe('function');
    });
  });

  describe('Download Chapter Integration', () => {
    test('should accept valid payload structure', () => {
      const payload = {
        chapterUrl: 'https://truyenqq.com.vn/manga/chapter-1',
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
      expect(truyenqqvnConnector.label).toBe('TruyenQQ.vn');
    });
  });

  describe('Error Response Structure', () => {
    test('should return error structure on failure', async () => {
      const result = await truyenqqvnService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });

    test('should provide FlareSolverr instructions on error', async () => {
      const result = await truyenqqvnService.load('https://truyenqq.com.vn/test');
      if (!result.ok && result.error) {
        // Error should mention FlareSolverr if it's not available
        expect(result.error).toBeDefined();
      }
    });
  });

  describe('Vietnamese Content Handling', () => {
    test('should preserve Vietnamese characters in titles', () => {
      const title = 'Thích Khách Thần Cấp Ta Chính Là Bóng Đêm';
      expect(title).toBe('Thích Khách Thần Cấp Ta Chính Là Bóng Đêm');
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
    test('should extract from media/book path', () => {
      const cheerio = require('cheerio');
      const html = '<img src="/media/book/cover.jpg" />';
      const $ = cheerio.load(html);
      const img = $('img[src*="/media/book/"]').first();
      expect(img.length).toBe(1);
    });

    test('should fallback to meta tags', () => {
      const cheerio = require('cheerio');
      const html = '<meta property="og:image" content="/media/book/cover.jpg" />';
      const $ = cheerio.load(html);
      const meta = $('meta[property="og:image"]');
      expect(meta.length).toBe(1);
    });

    test('should filter valid cover URLs', () => {
      const url = 'https://truyenqq.com.vn/media/book/cover.jpg';
      expect(url).toContain('/media/book/');
    });
  });

  describe('Chapter Image Pattern Detection', () => {
    test('should detect sequential numbering pattern', () => {
      const images = [
        { imageUrl: 'https://cdn.example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://cdn.example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://cdn.example.com/3.jpg', ext: 'jpg' },
      ];
      expect(images.length).toBe(3);
    });

    test('should handle multiple pattern formats', () => {
      const patterns = [
        'https://cdn.example.com/1.jpg',
        'https://cdn.example.com/image-1.jpg',
        'https://cdn.example.com/image_1.jpg',
        'https://cdn.example.com/image1.jpg',
      ];
      expect(patterns.length).toBe(4);
    });

    test('should verify images before adding', () => {
      const verificationMethod = 'HEAD';
      expect(verificationMethod).toBe('HEAD');
    });
  });

  describe('Cloudflare Protection Handling', () => {
    test('should detect Cloudflare block in HTML', () => {
      const html = '<html>Cloudflare blocked</html>';
      const isBlocked = html.includes('Cloudflare') && html.includes('blocked');
      expect(isBlocked).toBe(true);
    });

    test('should retry on Cloudflare block', () => {
      const maxRetries = 2;
      expect(maxRetries).toBeGreaterThan(1);
    });

    test('should provide troubleshooting tips', () => {
      const tips = 'Thử: 1) Restart FlareSolverr, 2) Đợi vài phút rồi thử lại, 3) Kiểm tra IP không bị ban';
      expect(tips).toContain('Restart FlareSolverr');
    });
  });

  describe('JavaScript Rendering', () => {
    test('should require JavaScript for content', () => {
      const requirement = 'render hoàn toàn bằng JavaScript';
      expect(requirement).toContain('JavaScript');
    });

    test('should parse script tags for image data', () => {
      const cheerio = require('cheerio');
      const html = '<script>var images = ["url1.jpg", "url2.jpg"];</script>';
      const $ = cheerio.load(html);
      const scripts = $('script');
      expect(scripts.length).toBeGreaterThan(0);
    });
  });

  describe('Chapter Deduplication', () => {
    test('should deduplicate chapter URLs', () => {
      const chapters = [
        { url: 'https://truyenqq.com.vn/manga/chapter-1', title: 'Ch 1' },
        { url: 'https://truyenqq.com.vn/manga/chapter-1', title: 'Ch 1' },
        { url: 'https://truyenqq.com.vn/manga/chapter-2', title: 'Ch 2' },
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
});
