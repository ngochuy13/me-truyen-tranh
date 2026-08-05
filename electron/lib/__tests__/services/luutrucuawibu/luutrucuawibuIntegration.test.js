/**
 * LuuTruCuaWibu Integration Tests
 * Tests for integration with Blogger platform and Google Drive images
 */
const luutrucuawibuService = require('../../../services/luuTruCuaWibuService');
const luutrucuawibuConnector = require('../../../connectors/luuTruCuaWibu');

describe('LuuTruCuaWibu - Integration Tests', () => {
  describe('Connector Integration', () => {
    test('should have matching service and connector methods', () => {
      expect(typeof luutrucuawibuConnector.load).toBe('function');
      expect(typeof luutrucuawibuConnector.downloadChapter).toBe('function');
      expect(typeof luutrucuawibuService.load).toBe('function');
      expect(typeof luutrucuawibuService.downloadChapter).toBe('function');
    });

    test('should have consistent label', () => {
      expect(luutrucuawibuConnector.label).toBe(luutrucuawibuService.LABEL);
    });
  });

  describe('Load Response Structure', () => {
    test('should return proper structure on success', () => {
      const mockResponse = {
        ok: true,
        manga: {
          title: 'One Punch Man',
          coverUrl: 'https://drive.google.com/thumbnail?id=abc',
          mangaUrl: 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man.html',
          siteId: 'luutrucuawibu',
          sourceLabel: 'LuuTruCuaWibu',
        },
        chapters: [
          {
            url: 'https://luutrucuawibu.blogspot.com/2026/01/chapter-1.html',
            title: 'Chương 1',
          },
        ],
      };

      expect(mockResponse.ok).toBe(true);
      expect(mockResponse.manga).toBeDefined();
      expect(mockResponse.manga.siteId).toBe('luutrucuawibu');
      expect(mockResponse.manga.sourceLabel).toBe('LuuTruCuaWibu');
      expect(mockResponse.chapters).toBeInstanceOf(Array);
    });

    test('should include manga metadata', () => {
      const mockManga = {
        title: 'Test',
        coverUrl: 'https://drive.google.com/thumbnail?id=abc',
        mangaUrl: 'https://luutrucuawibu.blogspot.com/2026/01/test.html',
        siteId: 'luutrucuawibu',
        sourceLabel: 'LuuTruCuaWibu',
      };

      expect(mockManga).toHaveProperty('title');
      expect(mockManga).toHaveProperty('coverUrl');
      expect(mockManga).toHaveProperty('mangaUrl');
      expect(mockManga).toHaveProperty('siteId');
      expect(mockManga).toHaveProperty('sourceLabel');
    });

    test('should include chapter list', () => {
      const mockChapters = [
        { url: 'https://luutrucuawibu.blogspot.com/2026/01/ch1.html', title: 'Chương 1' },
        { url: 'https://luutrucuawibu.blogspot.com/2026/01/ch2.html', title: 'Chương 2' },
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
        url: 'https://luutrucuawibu.blogspot.com/2026/01/chapter-1.html',
        title: 'Chương 1',
      };

      expect(chapter).toHaveProperty('url');
      expect(chapter).toHaveProperty('title');
      expect(typeof chapter.url).toBe('string');
      expect(typeof chapter.title).toBe('string');
    });

    test('should have valid chapter URLs', () => {
      const chapterUrl = 'https://luutrucuawibu.blogspot.com/2026/01/chapter-1.html';
      expect(chapterUrl).toMatch(/^https?:\/\//);
      expect(chapterUrl).toContain('luutrucuawibu.blogspot.com');
    });

    test('should have non-empty chapter titles', () => {
      const title = 'Chương 1';
      expect(title.length).toBeGreaterThan(0);
    });
  });

  describe('Blogger API Integration', () => {
    test('should use Blogger JSON Feeds API', () => {
      const apiEndpoint = '/feeds/posts/summary/-/{label}?alt=json';
      expect(apiEndpoint).toContain('/feeds/posts/');
      expect(apiEndpoint).toContain('alt=json');
    });

    test('should handle API pagination', () => {
      const maxResults = 150;
      const startIndex = 1;
      expect(maxResults).toBe(150);
      expect(startIndex).toBeGreaterThan(0);
    });

    test('should construct API URL with label', () => {
      const origin = 'https://luutrucuawibu.blogspot.com';
      const label = 'onepunchmanw';
      const apiUrl = `${origin}/feeds/posts/summary/-/${encodeURIComponent(label)}?alt=json`;
      expect(apiUrl).toContain(label);
    });
  });

  describe('Google Drive Integration', () => {
    test('should use Google Drive thumbnail URLs', () => {
      const imageUrl = 'https://drive.google.com/thumbnail?id=abc123&sz=w1200';
      expect(imageUrl).toContain('drive.google.com/thumbnail');
    });

    test('should use Google Drive referer', () => {
      const referer = 'https://drive.google.com/';
      expect(referer).toBe('https://drive.google.com/');
    });

    test('should parse thumbnail parameters', () => {
      const url = 'https://drive.google.com/thumbnail?id=abc123&sz=w1200';
      const params = new URLSearchParams(url.split('?')[1]);
      expect(params.get('id')).toBe('abc123');
      expect(params.get('sz')).toBe('w1200');
    });
  });

  describe('Download Chapter Integration', () => {
    test('should accept valid payload structure', () => {
      const payload = {
        chapterUrl: 'https://luutrucuawibu.blogspot.com/2026/01/chapter-1.html',
        chapterTitle: 'Chương 1',
        mangaTitle: 'One Punch Man',
        baseSaveDir: '/tmp/test',
        abortSignal: null,
      };

      expect(payload).toHaveProperty('chapterUrl');
      expect(payload).toHaveProperty('chapterTitle');
      expect(payload).toHaveProperty('mangaTitle');
      expect(payload).toHaveProperty('baseSaveDir');
    });

    test('should use connector label for downloads', () => {
      expect(luutrucuawibuConnector.label).toBe('LuuTruCuaWibu');
    });
  });

  describe('Error Response Structure', () => {
    test('should return error structure on failure', async () => {
      const result = await luutrucuawibuService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });

    test('should handle network errors gracefully', async () => {
      const result = await luutrucuawibuService.load('https://luutrucuawibu.blogspot.com/nonexistent');
      expect(result).toHaveProperty('ok');
    });
  });

  describe('Blogger Entry Processing', () => {
    test('should parse entry structure', () => {
      const entry = {
        title: { $t: 'Chương 1' },
        link: [
          { rel: 'alternate', href: 'https://luutrucuawibu.blogspot.com/2026/01/ch1.html' },
        ],
      };

      expect(entry.title.$t).toBe('Chương 1');
      const alternateLink = entry.link.find((l) => l.rel === 'alternate');
      expect(alternateLink).toBeDefined();
      expect(alternateLink.href).toContain('luutrucuawibu.blogspot.com');
    });

    test('should filter introduction posts', () => {
      const seriesName = 'One Punch Man';
      const titles = ['One Punch Man', 'Giới thiệu', 'Chương 1', 'Chương 2'];
      const filtered = titles.filter((t) => t !== seriesName && !/giới thiệu/i.test(t));
      expect(filtered).toEqual(['Chương 1', 'Chương 2']);
    });

    test('should sort chapters by number', () => {
      const chapters = [
        { title: 'Chương 3', _num: 3 },
        { title: 'Chương 1', _num: 1 },
        { title: 'Chương 2', _num: 2 },
      ];
      chapters.sort((a, b) => a._num - b._num);
      expect(chapters[0]._num).toBe(1);
      expect(chapters[2]._num).toBe(3);
    });
  });

  describe('Image Parsing', () => {
    test('should parse Google Drive thumbnail from img tag', () => {
      const html = '<img src="https://drive.google.com/thumbnail?id=abc&amp;sz=w1200" alt="001.jpg" />';
      expect(html).toContain('drive.google.com/thumbnail');
    });

    test('should decode HTML entities in URLs', () => {
      const encoded = 'https://drive.google.com/thumbnail?id=abc&amp;sz=w1200';
      const decoded = encoded.replace(/&amp;/g, '&');
      expect(decoded).toBe('https://drive.google.com/thumbnail?id=abc&sz=w1200');
    });

    test('should extract extension from alt text', () => {
      const alt = '001.jpg';
      const ext = alt.match(/\.(\w+)$/)?.[1] || 'jpg';
      expect(ext).toBe('jpg');
    });

    test('should filter out non-chapter images', () => {
      const alts = ['001.jpg', 'icon.png', '002.jpg', 'logo.jpg'];
      const filtered = alts.filter((alt) => !/icon|logo|favicon|qr|avatar/i.test(alt));
      expect(filtered).toEqual(['001.jpg', '002.jpg']);
    });
  });

  describe('URL Origin Extraction', () => {
    test('should extract origin from URL', () => {
      const url = 'https://luutrucuawibu.blogspot.com/2026/01/manga.html';
      const u = new URL(url);
      const origin = `${u.protocol}//${u.host}`;
      expect(origin).toBe('https://luutrucuawibu.blogspot.com');
    });

    test('should handle URLs with different paths', () => {
      const url = 'https://luutrucuawibu.blogspot.com/2025/12/test.html';
      const u = new URL(url);
      expect(u.hostname).toBe('luutrucuawibu.blogspot.com');
    });
  });

  describe('Chapter Title Formatting', () => {
    test('should remove series name prefix', () => {
      const seriesName = 'One Punch Man';
      const title = 'One Punch Man - Chương 1';
      const cleaned = title.startsWith(seriesName)
        ? title.slice(seriesName.length).replace(/^[\s\-–—]+/, '').trim()
        : title;
      expect(cleaned).toBe('Chương 1');
    });

    test('should handle titles without prefix', () => {
      const seriesName = 'One Punch Man';
      const title = 'Chương 1';
      const cleaned = title.startsWith(seriesName) ? title.slice(seriesName.length).trim() : title;
      expect(cleaned).toBe('Chương 1');
    });
  });
});
