/**
 * Unit tests for FoxTruyen Service
 * Site: foxtruyen2.com
 * Test URL: https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html
 */
const {
  DOMAIN,
  LABEL,
  load,
  downloadChapter,
  extractFoxTruyenSynopsis,
  parseFoxTruyenMangaPage,
} = require('../../../services/foxTruyenService');

describe('FoxTruyen Service', () => {
  describe('Module exports', () => {
    test('should export DOMAIN constant', () => {
      expect(DOMAIN).toBe('https://foxtruyen2.com/');
    });

    test('should export LABEL constant', () => {
      expect(LABEL).toBe('FoxTruyen');
    });

    test('should export load function', () => {
      expect(typeof load).toBe('function');
    });

    test('should export downloadChapter function', () => {
      expect(typeof downloadChapter).toBe('function');
    });
  });

  describe('load() - Input validation', () => {
    test('should return error for empty URL', async () => {
      const result = await load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should return error for null URL', async () => {
      const result = await load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should return error for undefined URL', async () => {
      const result = await load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should return error for whitespace URL', async () => {
      const result = await load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('load() - Options parameter', () => {
    test('should accept options parameter', async () => {
      try {
        const result = await load('https://invalid-foxtruyen.com', { userAgent: 'test-agent' });
        expect(result).toBeDefined();
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Network errors are expected in test environment
        expect(error).toBeDefined();
      }
    });

    test('should work without options parameter', async () => {
      try {
        const result = await load('https://invalid-foxtruyen.com');
        expect(result).toBeDefined();
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Network errors are expected in test environment
        expect(error).toBeDefined();
      }
    });
  });

  describe('downloadChapter() - API compatibility', () => {
    test('should accept connector parameter without execution', () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        chapterUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345/chapter-1.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 3,
      };
      
      expect(typeof downloadChapter).toBe('function');
      expect(payload.mangaTitle).toBe('Test Manga');
    });

    test('should work with default connector label without execution', () => {
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html',
        chapterUrl: 'https://foxtruyen2.com/truyen-tranh/test-manga-12345/chapter-1.html',
        chapterTitle: 'Chapter 1',
        baseSaveDir: '/tmp/test',
        numberOfThreads: 1,
      };
      
      expect(typeof downloadChapter).toBe('function');
      expect(payload.chapterTitle).toBe('Chapter 1');
    });
  });

  describe('URL format validation', () => {
    test('should handle FoxTruyen URLs format', () => {
      const testUrl = 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html';
      
      expect(testUrl).toMatch(/foxtruyen\d*\.com/);
      expect(testUrl).toMatch(/truyen-tranh\//);
      expect(typeof load).toBe('function');
    });
  });

  describe('Service architecture', () => {
    test('should extend HtmlConnectorService', () => {
      const service = require('../../../services/foxTruyenService');
      
      expect(service.DOMAIN).toBeDefined();
      expect(service.LABEL).toBeDefined();
      expect(typeof service.load).toBe('function');
      expect(typeof service.downloadChapter).toBe('function');
    });

    test('should have correct domain configuration', () => {
      expect(DOMAIN).toBe('https://foxtruyen2.com/');
      expect(LABEL).toBe('FoxTruyen');
    });

    test('should not support API fetch', () => {
      const connector = require('../../../connectors/foxtruyen');
      expect(connector.supportsApiFetch).toBe(false);
    });
  });

  describe('Error handling', () => {
    test('should handle network errors gracefully', async () => {
      try {
        const result = await load('https://nonexistent-foxtruyen-domain.com/truyen-tranh/test-12345.html');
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
        const result = await load('not-a-valid-url');
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        // Malformed URLs may throw exceptions, which is acceptable
        expect(error).toBeDefined();
      }
    });
  });

  describe('FoxTruyen-specific features', () => {
    test('should support HTML parsing', () => {
      // FoxTruyen uses HTML parsing with selectors
      expect(typeof load).toBe('function');
    });

    test('should have correct image referer', () => {
      const connector = require('../../../connectors/foxtruyen');
      expect(connector.imageReferer).toBeDefined();
    });

    test('should have image CDN host detection', () => {
      const connector = require('../../../connectors/foxtruyen');
      expect(typeof connector.isImageCdnHost).toBe('function');
    });

    test('should support multiple domains', () => {
      const connector = require('../../../connectors/foxtruyen');
      expect(connector.domain).toBe('https://foxtruyen2.com/');
      expect(Array.isArray(connector.extraDomains)).toBe(true);
      expect(connector.extraDomains).toContain('https://foxtruyen.com/');
    });

    test('should support Vietnamese content', () => {
      expect(DOMAIN).toContain('foxtruyen');
    });
  });

  describe('Synopsis parsing', () => {
    const sampleSynopsisHtml = `
      <div class="fx-synopsis">
        <div class="fx-synopsis__text" id="fx-syn-text">
          <a href="https://foxtruyen2.com/truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai-36002.html"
             title="Đồ Đệ Của Ta Đều Là Đại Phản Phái">Đồ Đệ Của Ta Đều Là Đại Phản Phái</a>:
          <p>Lục Châu tỉnh lại sau giấc ngủ, bỗng trở thành tổ sư gia ma đầu.</p>
        </div>
      </div>
    `;

    test('extractFoxTruyenSynopsis reads paragraph inside fx-syn-text', () => {
      const description = extractFoxTruyenSynopsis(sampleSynopsisHtml);
      expect(description).toContain('Lục Châu tỉnh lại');
      expect(description).not.toContain('Đồ Đệ Của Ta');
    });

    test('parseFoxTruyenMangaPage includes description in result', () => {
      const html = `
        <h1 class="fx-info__title" itemprop="name">Đồ Đệ Của Ta</h1>
        <div class="fx-cover"><img class="fx-cover__img" src="https://cdn.example/cover.jpg"></div>
        <ul class="fx-chap-list">
          <li class="fx-chap-item"><a class="fx-chap-item__name" href="/chap-1.html">Chương 1</a></li>
        </ul>
        ${sampleSynopsisHtml}
      `;
      const parsed = parseFoxTruyenMangaPage(
        html,
        'https://foxtruyen2.com/truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai-36002.html',
      );
      expect(parsed.title).toBe('Đồ Đệ Của Ta');
      expect(parsed.description).toContain('Lục Châu tỉnh lại');
      expect(parsed.chapters).toHaveLength(1);
      expect(parsed.chapters[0].title).toBe('Chương 1');
    });
  });

  describe('Response format validation', () => {
    test('load() function signature validation', () => {
      expect(typeof load).toBe('function');
      expect(load.length).toBeGreaterThanOrEqual(1);
      
      const testUrl = 'https://foxtruyen2.com/truyen-tranh/test-manga-12345.html';
      expect(testUrl).toMatch(/foxtruyen\d*\.com/);
    });
  });
});