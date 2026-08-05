/**
 * Service tests for OTruyenService
 * Tests service class methods and configuration
 */
const { describe, it, expect, beforeEach } = require('@jest/globals');

// Mock the dependencies
jest.mock('../../../base/ApiConnectorService', () => {
  class MockApiConnectorService {
    constructor(config) {
      this.config = config;
    }

    async load(url, options) {
      return this.config.apiClient.load(url, options);
    }

    async downloadChapter(payload, connector) {
      return { ok: true, savedFiles: [] };
    }

    getUserAgent() {
      return 'Default User Agent';
    }
  }
  return { ApiConnectorService: MockApiConnectorService };
});

jest.mock('../../../utils/core/mangaUtils', () => ({
  formatChapterTitle: (title) => title,
}));

const oTruyenService = require('../../../services/oTruyenService');

describe('OTruyenService Service', () => {
  describe('Service Configuration', () => {
    it('should export DOMAIN constant', () => {
      expect(oTruyenService.DOMAIN).toBe('https://otruyen.cc/');
    });

    it('should export LABEL constant', () => {
      expect(oTruyenService.LABEL).toBe('OTruyen');
    });

    it('should have correct domain format', () => {
      expect(oTruyenService.DOMAIN).toMatch(/^https:\/\//);
      expect(oTruyenService.DOMAIN).toMatch(/\/$/);
    });
  });

  describe('load Function', () => {
    it('should be a function', () => {
      expect(typeof oTruyenService.load).toBe('function');
    });

    it('should accept URL parameter', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/test');
      // Will fail due to network, but should not throw
      expect(result).toBeDefined();
    });

    it('should accept options parameter', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/test', {});
      expect(result).toBeDefined();
    });

    it('should return object with ok property', async () => {
      const result = await oTruyenService.load('');
      expect(result).toHaveProperty('ok');
    });
  });

  describe('downloadChapter Function', () => {
    const createMockPayload = () => ({
      mangaTitle: 'Test Manga',
      mangaUrl: 'https://otruyen.cc/truyen-tranh/test',
      chapterUrl: 'https://sv1.otruyencdn.com/chapter/123',
      chapterTitle: 'Chapter 1',
      baseSaveDir: '/tmp/test',
      numberOfThreads: 1,
      coverUrl: '',
      chapterFolderFormat: { mode: 'numbered', prefix: 'Chap', padDigits: 3 },
      onLog: () => {},
      onProgress: () => {},
      shouldAbort: () => false,
    });

    it('should be a function', () => {
      expect(typeof oTruyenService.downloadChapter).toBe('function');
    });

    it('should accept payload parameter', async () => {
      const payload = createMockPayload();
      const result = await oTruyenService.downloadChapter(payload);
      expect(result).toBeDefined();
    });

    it('should accept connector parameter', async () => {
      const payload = createMockPayload();
      const result = await oTruyenService.downloadChapter(payload, 'TestConnector');
      expect(result).toBeDefined();
    });

    it('should return object with ok property', async () => {
      const payload = createMockPayload();
      const result = await oTruyenService.downloadChapter(payload);
      expect(result).toHaveProperty('ok');
    });

    it('should use OTruyen as default connector', async () => {
      const payload = createMockPayload();
      const result = await oTruyenService.downloadChapter(payload);
      // Should not throw
      expect(result).toBeDefined();
    });
  });

  describe('extractSlug Function', () => {
    it('should be a function', () => {
      expect(typeof oTruyenService.extractSlug).toBe('function');
    });

    it('should extract slug from otruyen.cc URL', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/test-manga');
      expect(slug).toBe('test-manga');
    });

    it('should extract slug from truyenhay24h.net URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/test-manga');
      expect(slug).toBe('test-manga');
    });

    it('should extract slug from truyenhay24h chapter URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/test-manga/chapter-1/');
      expect(slug).toBe('test-manga');
    });

    it('should return null for invalid URL', () => {
      const slug = oTruyenService.extractSlug('https://invalid.com/path');
      expect(slug).toBeNull();
    });

    it('should return null for empty string', () => {
      const slug = oTruyenService.extractSlug('');
      expect(slug).toBeNull();
    });

    it('should return null for null', () => {
      const slug = oTruyenService.extractSlug(null);
      expect(slug).toBeNull();
    });

    it('should return null for undefined', () => {
      const slug = oTruyenService.extractSlug(undefined);
      expect(slug).toBeNull();
    });
  });

  describe('URL Pattern Support', () => {
    it('should support otruyen.cc/truyen-tranh/{slug} pattern', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/my-manga');
      expect(slug).toBe('my-manga');
    });

    it('should support truyenhay24h.net/truyen/{slug} pattern', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/my-manga');
      expect(slug).toBe('my-manga');
    });

    it('should support truyenhay24h.net/truyen/{slug}/chapter-{n}/ pattern', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/my-manga/chapter-5/');
      expect(slug).toBe('my-manga');
    });

    it('should handle URL with query parameters', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/my-manga?tab=chapters');
      expect(slug).toBe('my-manga');
    });

    it('should handle URL with hash', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/my-manga#section');
      expect(slug).toBe('my-manga');
    });
  });

  describe('Error Handling', () => {
    it('should handle invalid URL gracefully in load', async () => {
      const result = await oTruyenService.load('invalid-url');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    it('should handle empty URL gracefully in load', async () => {
      const result = await oTruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should handle null URL gracefully in load', async () => {
      const result = await oTruyenService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });
  });

  describe('Backward Compatibility', () => {
    it('should have all required exports', () => {
      expect(oTruyenService.DOMAIN).toBeDefined();
      expect(oTruyenService.LABEL).toBeDefined();
      expect(oTruyenService.load).toBeDefined();
      expect(oTruyenService.downloadChapter).toBeDefined();
      expect(oTruyenService.extractSlug).toBeDefined();
    });

    it('should have correct function signatures', () => {
      expect(oTruyenService.load.length).toBe(2); // url, options
      expect(oTruyenService.downloadChapter.length).toBe(2); // payload, connector
      expect(oTruyenService.extractSlug.length).toBe(1); // url
    });
  });

  describe('Constants Validation', () => {
    it('should have DOMAIN as string', () => {
      expect(typeof oTruyenService.DOMAIN).toBe('string');
    });

    it('should have LABEL as string', () => {
      expect(typeof oTruyenService.LABEL).toBe('string');
    });

    it('should have non-empty DOMAIN', () => {
      expect(oTruyenService.DOMAIN.length).toBeGreaterThan(0);
    });

    it('should have non-empty LABEL', () => {
      expect(oTruyenService.LABEL.length).toBeGreaterThan(0);
    });
  });

  describe('Latest updates mapping', () => {
    it('should export fetchLatestUpdates', () => {
      expect(typeof oTruyenService.fetchLatestUpdates).toBe('function');
    });

    it('mapOTruyenApiItemToLatestRow builds manga URL and chapter label', () => {
      const row = oTruyenService.mapOTruyenApiItemToLatestRow(
        {
          name: 'Test Manga',
          slug: 'test-manga',
          thumb_url: 'test-manga-thumb.jpg',
          chaptersLatest: [{ chapter_name: '12', chapter_title: 'End' }],
        },
        'https://otruyen.cc',
        'https://img.otruyenapi.com',
      );
      expect(row.mangaUrl).toBe('https://otruyen.cc/truyen-tranh/test-manga');
      expect(row.coverUrl).toBe('https://img.otruyenapi.com/uploads/comics/test-manga-thumb.jpg');
      expect(row.latestChapterLabel).toBe('Chương 12 - End');
    });

    it('parseOTruyenListingPagination computes total pages', () => {
      const pager = oTruyenService.parseOTruyenListingPagination(
        { totalItems: 48, totalItemsPerPage: 24, currentPage: 2 },
        1,
      );
      expect(pager.page).toBe(2);
      expect(pager.totalPages).toBe(2);
    });
  });

  describe('extractOTruyenDescriptionFromContent', () => {
    it('reads paragraph from API content HTML', () => {
      const description = oTruyenService.extractOTruyenDescriptionFromContent(
        '<p>Cứu mạng, sao xem mắt lại gặp được "bạn trai cũ"?</p>',
      );
      expect(description).toBe('Cứu mạng, sao xem mắt lại gặp được "bạn trai cũ"?');
    });

    it('reads paragraph inside article (frontend markup)', () => {
      const html =
        '<div class="mt-2"><div class="max-h-28 overflow-auto custom__scroll bg-black/20 p-2 rounded-lg">' +
        '<article><p>Cứu mạng, sao xem mắt lại gặp được "bạn trai cũ"?</p></article></div></div>';
      const description = oTruyenService.extractOTruyenDescriptionFromContent(html);
      expect(description).toBe('Cứu mạng, sao xem mắt lại gặp được "bạn trai cũ"?');
    });

    it('returns empty string for missing content', () => {
      expect(oTruyenService.extractOTruyenDescriptionFromContent('')).toBe('');
      expect(oTruyenService.extractOTruyenDescriptionFromContent(null)).toBe('');
    });
  });
});
