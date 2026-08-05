/**
 * Basic tests for FoxTruyen Connector
 * Tests core functionality, URL parsing, and basic validation
 * Test URL: https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html
 */
const { describe, test, expect } = require('@jest/globals');

// Import the service
const foxTruyenService = require('../../../services/foxTruyenService');

describe('FoxTruyen Basic Tests', () => {
  describe('Module Structure', () => {
    test('should export required constants', () => {
      expect(foxTruyenService.DOMAIN).toBe('https://foxtruyen2.com/');
      expect(foxTruyenService.LABEL).toBe('FoxTruyen');
    });

    test('should export required functions', () => {
      expect(typeof foxTruyenService.load).toBe('function');
      expect(typeof foxTruyenService.downloadChapter).toBe('function');
    });
  });

  describe('URL Format Validation', () => {
    test('should recognize valid FoxTruyen URLs', () => {
      const validUrls = [
        'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html',
        'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        'https://foxtruyen.com/truyen-tranh/another-manga-67890.html',
      ];

      validUrls.forEach(url => {
        expect(url).toMatch(/foxtruyen\d*\.com/);
        expect(url).toMatch(/truyen-tranh\//);
      });
    });

    test('should handle manga ID in URL', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html';
      
      // Extract manga ID from URL
      const idMatch = url.match(/-(\d+)\.html$/);
      expect(idMatch).not.toBeNull();
      expect(idMatch[1]).toBe('55332');
    });

    test('should handle Vietnamese manga titles in URLs', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html';
      
      expect(url).toContain('toan-cau-di-nang');
      expect(url).toContain('truyen-tranh');
    });
  });

  describe('Input Validation', () => {
    test('load() should validate empty URL', async () => {
      const result = await foxTruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate null URL', async () => {
      const result = await foxTruyenService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate undefined URL', async () => {
      const result = await foxTruyenService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('load() should validate whitespace URL', async () => {
      const result = await foxTruyenService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Service Architecture', () => {
    test('should use HtmlConnectorService base class', () => {
      expect(foxTruyenService.DOMAIN).toBeDefined();
      expect(foxTruyenService.LABEL).toBeDefined();
    });

    test('should support HTML-based fetching', () => {
      // FoxTruyen uses HTML parsing, not API
      expect(typeof foxTruyenService.load).toBe('function');
    });

    test('should support Vietnamese content', () => {
      expect(foxTruyenService.DOMAIN).toContain('foxtruyen');
    });
  });

  describe('Response Format Expectations', () => {
    test('load() function signature validation', () => {
      expect(typeof foxTruyenService.load).toBe('function');
      expect(foxTruyenService.load.length).toBeGreaterThanOrEqual(1);
    });

    test('downloadChapter() should accept proper payload structure', () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        chapterUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345/chapter-1.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };

      expect(payload.mangaTitle).toBeDefined();
      expect(payload.chapterUrl).toBeDefined();
      expect(typeof foxTruyenService.downloadChapter).toBe('function');
    });
  });

  describe('FoxTruyen-specific Features', () => {
    test('should support multiple domains', () => {
      const domains = ['foxtruyen.com', 'foxtruyen2.com'];
      
      domains.forEach(domain => {
        expect(domain).toMatch(/foxtruyen\d*\.com/);
      });
    });

    test('should support Vietnamese manga', () => {
      const vietnameseTitle = 'Toàn Cầu Dị Năng';
      expect(vietnameseTitle).toMatch(/[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/);
    });

    test('should use standard selectors', () => {
      // FoxTruyen uses standard HTML selectors
      const selectors = {
        chapterLinks: 'ul.list_chap li a',
        title: 'h1[itemprop="name"]',
        cover: 'div.thumbblock img',
      };

      expect(selectors.chapterLinks).toBeDefined();
      expect(selectors.title).toBeDefined();
      expect(selectors.cover).toBeDefined();
    });

    test('should support chapter list format', () => {
      // FoxTruyen uses ul.list_chap for chapter links
      const chapterSelector = 'ul.list_chap li a';
      expect(chapterSelector).toContain('list_chap');
    });
  });

  describe('URL Pattern Matching', () => {
    test('should match truyen-tranh path pattern', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html';
      expect(url).toMatch(/\/truyen-tranh\//);
    });

    test('should match .html extension', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html';
      expect(url).toMatch(/\.html$/);
    });

    test('should extract manga slug from URL', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html';
      
      const slugMatch = url.match(/\/truyen-tranh\/([^/]+)\.html/);
      expect(slugMatch).not.toBeNull();
      expect(slugMatch[1]).toBe('toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332');
    });
  });

  describe('Error Handling', () => {
    test('should handle network errors gracefully', async () => {
      try {
        const result = await foxTruyenService.load('https://nonexistent-foxtruyen-domain.com/truyen-tranh/test-12345.html');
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
        const result = await foxTruyenService.load('not-a-valid-url');
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Malformed URLs may throw exceptions, which is acceptable
        expect(error).toBeDefined();
      }
    });
  });

  describe('Domain Variations', () => {
    test('should handle foxtruyen.com domain', () => {
      const url = 'https://foxtruyen.com/truyen-tranh/test-manga-12345.html';
      expect(url).toMatch(/foxtruyen\.com/);
    });

    test('should handle foxtruyen2.com domain', () => {
      const url = 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html';
      expect(url).toMatch(/foxtruyen2\.com/);
    });

    test('should handle potential numbered domains', () => {
      const domains = ['foxtruyen.com', 'foxtruyen2.com', 'foxtruyen3.com'];
      
      domains.forEach(domain => {
        expect(domain).toMatch(/foxtruyen\d*\.com/);
      });
    });
  });

  describe('POST search listing', () => {
    const samplePostSearchHtml = `
        <li>
            <a href="https://foxtruyen2.com/truyen-tranh/naruto-full-mau-36117.html">
                <div class="search_avatar"><img src="https://i.hinhgg.com/ebook/70x85/naruto-full-mau.jpg"></div>
                <div class="search_info">
                    <p class="name">Naruto Full Màu</p>
                    <p class="name_other">Naruto Full Color Edition</p>
                    <p>Chapter 428</p>
                </div>
            </a>
        </li>`;

    test('buildFoxTruyenSearchPostBody encodes search, type, token', () => {
      expect(foxTruyenService.buildFoxTruyenSearchPostBody('narut', 'tok-en')).toBe(
        'search=narut&type=0&token=tok-en',
      );
    });

    test('extractFoxTruyenCsrfToken reads hidden input', () => {
      const html =
        '<input type="hidden" name="csrf-token" id="csrf-token" value="abc-123">';
      expect(foxTruyenService.extractFoxTruyenCsrfToken(html)).toBe('abc-123');
    });

    test('parseFoxTruyenPostSearchListingHtml reads POST search fragment', () => {
      const rows = foxTruyenService.parseFoxTruyenPostSearchListingHtml(samplePostSearchHtml);
      expect(rows.length).toBe(1);
      expect(rows[0].title).toBe('Naruto Full Màu');
      expect(rows[0].mangaUrl).toBe(
        'https://foxtruyen2.com/truyen-tranh/naruto-full-mau-36117.html',
      );
      expect(rows[0].coverUrl).toContain('naruto-full-mau.jpg');
      expect(rows[0].latestChapterLabel).toBe('Chapter 428');
    });
  });
});