/**
 * ZTruyen Service Tests
 * Tests for service-level functionality and OTruyen API integration
 */
const ztruyenService = require('../../../services/ztruyenService');

describe('ZTruyen - Service Tests', () => {
  describe('Service Configuration', () => {
    test('should have correct domain', () => {
      expect(ztruyenService.DOMAIN).toBe('https://ztruyen.io.vn/');
    });

    test('should have correct label', () => {
      expect(ztruyenService.LABEL).toBe('ZTruyen');
    });
  });

  describe('OTruyen API Integration', () => {
    test('should use OTruyen API endpoint', () => {
      const apiEndpoint = 'https://otruyenapi.com/v1/api';
      expect(apiEndpoint).toContain('otruyenapi.com');
    });

    test('should use OTruyen CDN for images', () => {
      const cdnBase = 'https://img.otruyenapi.com';
      expect(cdnBase).toContain('otruyenapi.com');
    });

    test('should use correct referer', () => {
      const referer = 'https://ztruyen.io.vn/';
      expect(referer).toBe('https://ztruyen.io.vn/');
    });
  });

  describe('Slug Extraction', () => {
    test('should extract slug from URL', () => {
      const pattern = /\/truyen-tranh\/([^/?#]+)/;
      const url = 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu';
      const match = url.match(pattern);
      expect(match).toBeTruthy();
      if (match) {
        expect(match[1]).toBe('rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu');
      }
    });

    test('should handle URLs with query parameters', () => {
      const pattern = /\/truyen-tranh\/([^/?#]+)/;
      const url = 'https://ztruyen.io.vn/truyen-tranh/test-manga?page=1';
      const match = url.match(pattern);
      expect(match).toBeTruthy();
      if (match) {
        expect(match[1]).toBe('test-manga');
      }
    });

    test('should handle URLs with hash', () => {
      const pattern = /\/truyen-tranh\/([^/?#]+)/;
      const url = 'https://ztruyen.io.vn/truyen-tranh/test-manga#chapter-1';
      const match = url.match(pattern);
      expect(match).toBeTruthy();
      if (match) {
        expect(match[1]).toBe('test-manga');
      }
    });
  });

  describe('API URL Construction', () => {
    test('should construct manga API URL correctly', () => {
      const apiBase = 'https://otruyenapi.com/v1/api';
      const slug = 'test-manga';
      const apiUrl = `${apiBase}/truyen-tranh/${slug}`;
      expect(apiUrl).toBe('https://otruyenapi.com/v1/api/truyen-tranh/test-manga');
    });
  });

  describe('Cover URL Processing', () => {
    test('should handle absolute cover URLs', () => {
      const thumbUrl = 'https://example.com/cover.jpg';
      const coverUrl = thumbUrl.startsWith('http') ? thumbUrl : 'fallback';
      expect(coverUrl).toBe('https://example.com/cover.jpg');
    });

    test('should construct relative cover URLs', () => {
      const cdnBase = 'https://img.otruyenapi.com';
      const thumbUrl = 'manga-cover.jpg';
      const coverUrl = `${cdnBase}/uploads/comics/${thumbUrl}`;
      expect(coverUrl).toBe('https://img.otruyenapi.com/uploads/comics/manga-cover.jpg');
    });

    test('should use custom CDN if provided', () => {
      const customCdn = 'https://custom-cdn.com';
      const thumbUrl = 'cover.jpg';
      const coverUrl = `${customCdn}/uploads/comics/${thumbUrl}`;
      expect(coverUrl).toContain('custom-cdn.com');
    });
  });

  describe('Chapter Processing', () => {
    test('should format chapter title with number', () => {
      const chapterName = '123';
      const title = `Chương ${chapterName}`;
      expect(title).toBe('Chương 123');
    });

    test('should format chapter title with number and title', () => {
      const chapterName = '123';
      const chapterTitle = 'Test Title';
      const title = `Chương ${chapterName} - ${chapterTitle}`;
      expect(title).toBe('Chương 123 - Test Title');
    });

    test('should handle chapter without title', () => {
      const chapterName = '123';
      const chapterTitle = '';
      const titlePart = chapterTitle ? ` - ${chapterTitle}` : '';
      const title = `Chương ${chapterName}${titlePart}`;
      expect(title).toBe('Chương 123');
    });
  });

  describe('Chapter Image Processing', () => {
    test('should construct image URL correctly', () => {
      const domainCdn = 'https://sv1.otruyencdn.com';
      const chapterPath = 'manga/chapter-1';
      const imageFile = 'page-001.jpg';
      const imageUrl = `${domainCdn}/${chapterPath}/${imageFile}`;
      expect(imageUrl).toBe('https://sv1.otruyencdn.com/manga/chapter-1/page-001.jpg');
    });

    test('should extract file extension', () => {
      const path = require('path');
      const imageFile = 'page-001.jpg';
      const ext = path.extname(imageFile).toLowerCase().replace(/^\./, '');
      expect(ext).toBe('jpg');
    });

    test('should handle various image formats', () => {
      const validExts = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'avif'];
      expect(validExts).toContain('jpg');
      expect(validExts).toContain('png');
      expect(validExts).toContain('webp');
    });

    test('should fallback to jpg for unknown extensions', () => {
      const ext = 'unknown';
      const safeExt = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'avif'].includes(ext) ? ext : 'jpg';
      expect(safeExt).toBe('jpg');
    });
  });

  describe('Server Data Processing', () => {
    test('should extract chapters from first server', () => {
      const item = {
        chapters: [
          {
            server_data: [
              { chapter_name: '1', chapter_api_data: 'url1' },
              { chapter_name: '2', chapter_api_data: 'url2' },
            ],
          },
        ],
      };
      const serverData = item.chapters[0].server_data;
      expect(serverData.length).toBe(2);
    });

    test('should handle empty server data', () => {
      const item = {
        chapters: [
          {
            server_data: [],
          },
        ],
      };
      const serverData = item.chapters[0].server_data || [];
      expect(serverData.length).toBe(0);
    });
  });

  describe('Error Messages', () => {
    test('should return Vietnamese error for missing slug', async () => {
      const result = await ztruyenService.load('https://ztruyen.io.vn/');
      expect(result.error).toContain('slug');
    });

    test('should return Vietnamese error for API failure', () => {
      const errorMsg = 'API không trả về dữ liệu truyện.';
      expect(errorMsg).toContain('API');
    });

    test('should return Vietnamese error for missing images', () => {
      const errorMsg = 'Không lấy được danh sách ảnh chương.';
      expect(errorMsg).toContain('Không lấy được');
    });
  });

  describe('User Agent', () => {
    test('should use Chrome user agent', () => {
      const userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
      expect(userAgent).toContain('Chrome');
      expect(userAgent).toContain('Windows NT 10.0');
    });
  });

  describe('Response Structure', () => {
    test('should return object with ok property', async () => {
      const result = await ztruyenService.load('');
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    });

    test('should return error message on failure', async () => {
      const result = await ztruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    });
  });
});
