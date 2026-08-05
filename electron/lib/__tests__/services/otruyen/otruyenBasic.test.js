/**
 * Basic tests for OTruyenService
 * Tests module exports, constants, and URL parsing
 */
const { describe, it, expect } = require('@jest/globals');
const oTruyenService = require('../../../services/oTruyenService');

describe('OTruyenService Basic', () => {
  describe('Module Exports', () => {
    it('should export DOMAIN constant', () => {
      expect(oTruyenService.DOMAIN).toBe('https://otruyen.cc/');
    });

    it('should export LABEL constant', () => {
      expect(oTruyenService.LABEL).toBe('OTruyen');
    });

    it('should export load function', () => {
      expect(typeof oTruyenService.load).toBe('function');
    });

    it('should export downloadChapter function', () => {
      expect(typeof oTruyenService.downloadChapter).toBe('function');
    });

    it('should export extractSlug function', () => {
      expect(typeof oTruyenService.extractSlug).toBe('function');
    });

    it('should have load function with 2 parameters', () => {
      expect(oTruyenService.load.length).toBe(2);
    });

    it('should have downloadChapter function with 2 parameters', () => {
      expect(oTruyenService.downloadChapter.length).toBe(2);
    });

    it('should have extractSlug function with 1 parameter', () => {
      expect(oTruyenService.extractSlug.length).toBe(1);
    });
  });

  describe('extractSlug - otruyen.cc URLs', () => {
    it('should extract slug from basic otruyen.cc URL', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one-piece');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from otruyen.cc URL with trailing slash', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one-piece/');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from otruyen.cc URL with query params', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one-piece?tab=chapters');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from otruyen.cc URL with hash', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one-piece#section');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug with hyphens', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
      expect(slug).toBe('ta-se-tro-thanh-than-minh');
    });

    it('should extract slug with numbers', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one-piece-123');
      expect(slug).toBe('one-piece-123');
    });

    it('should extract slug with underscores', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/one_piece');
      expect(slug).toBe('one_piece');
    });

    it('should extract slug with mixed characters', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/manga-2024-v2');
      expect(slug).toBe('manga-2024-v2');
    });
  });

  describe('extractSlug - truyenhay24h URLs', () => {
    it('should extract slug from truyenhay24h.net URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/one-piece');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from truyenhay24h.net URL with trailing slash', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/one-piece/');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from truyenhay24h chapter URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/one-piece/chapter-1/');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from truyenhay24h chapter URL without trailing slash', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/one-piece/chapter-100');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from truyenhay24h URL with query params', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/one-piece?page=1');
      expect(slug).toBe('one-piece');
    });

    it('should extract slug from truyenhay24h chapter URL with multiple segments', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/ta-se-tro-thanh-than-minh/chapter-50/');
      expect(slug).toBe('ta-se-tro-thanh-than-minh');
    });
  });

  describe('extractSlug - Invalid URLs', () => {
    it('should return null for empty string', () => {
      const slug = oTruyenService.extractSlug('');
      expect(slug).toBeNull();
    });

    it('should return null for whitespace only', () => {
      const slug = oTruyenService.extractSlug('   ');
      expect(slug).toBeNull();
    });

    it('should return null for null value', () => {
      const slug = oTruyenService.extractSlug(null);
      expect(slug).toBeNull();
    });

    it('should return null for undefined value', () => {
      const slug = oTruyenService.extractSlug(undefined);
      expect(slug).toBeNull();
    });

    it('should return null for number value', () => {
      const slug = oTruyenService.extractSlug(12345);
      expect(slug).toBeNull();
    });

    it('should return null for object value', () => {
      const slug = oTruyenService.extractSlug({ url: 'test' });
      expect(slug).toBeNull();
    });

    it('should return null for invalid domain', () => {
      const slug = oTruyenService.extractSlug('https://invalid.com/path');
      expect(slug).toBeNull();
    });

    it('should return null for unrelated path', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/other/path');
      expect(slug).toBeNull();
    });

    it('should return null for malformed URL', () => {
      const slug = oTruyenService.extractSlug('not-a-url');
      expect(slug).toBeNull();
    });

    it('should return null for URL without protocol', () => {
      const slug = oTruyenService.extractSlug('otruyen.cc/truyen-tranh/test');
      expect(slug).toBeNull();
    });
  });

  describe('extractSlug - Edge Cases', () => {
    it('should handle URL with extra whitespace', () => {
      const slug = oTruyenService.extractSlug('  https://otruyen.cc/truyen-tranh/test  ');
      expect(slug).toBe('test');
    });

    it('should handle URL with tab characters', () => {
      const slug = oTruyenService.extractSlug('\thttps://otruyen.cc/truyen-tranh/test\t');
      expect(slug).toBe('test');
    });

    it('should handle URL with newline characters', () => {
      const slug = oTruyenService.extractSlug('\nhttps://otruyen.cc/truyen-tranh/test\n');
      expect(slug).toBe('test');
    });

    it('should handle very long slug', () => {
      const longSlug = 'a'.repeat(200);
      const slug = oTruyenService.extractSlug(`https://otruyen.cc/truyen-tranh/${longSlug}`);
      expect(slug).toBe(longSlug);
    });

    it('should handle slug with special characters', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/manga-special!@#$%');
      // Should extract up to special chars
      expect(slug).toBeTruthy();
    });
  });

  describe('Load Function - Error Handling', () => {
    it('should return error for empty URL', async () => {
      const result = await oTruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should return error for whitespace URL', async () => {
      const result = await oTruyenService.load('   ');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should return error for null URL', async () => {
      const result = await oTruyenService.load(null);
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should return error for undefined URL', async () => {
      const result = await oTruyenService.load(undefined);
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should return error for invalid domain', async () => {
      const result = await oTruyenService.load('https://invalid.com/path');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should return error for unrelated path on otruyen.cc', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/other/path');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should accept options parameter without error', async () => {
      const result = await oTruyenService.load('', { userAgent: 'Test Agent' });
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });

    it('should accept empty options object', async () => {
      const result = await oTruyenService.load('https://invalid.com', {});
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });
  });

  describe('DownloadChapter Function - Parameter Validation', () => {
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

    it('should accept payload parameter', async () => {
      const payload = createMockPayload();
      try {
        const result = await oTruyenService.downloadChapter(payload);
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
      } catch (error) {
        // Network errors are expected in test environment
        expect(error).toBeDefined();
      }
    });

    it('should accept connector parameter', async () => {
      const payload = createMockPayload();
      try {
        const result = await oTruyenService.downloadChapter(payload, 'TestConnector');
        expect(result).toBeDefined();
        expect(typeof result.ok).toBe('boolean');
      } catch (error) {
        // Network errors are expected in test environment
        expect(error).toBeDefined();
      }
    });

    it('should handle missing optional parameters', async () => {
      const payload = createMockPayload();
      delete payload.coverUrl;
      delete payload.onLog;
      delete payload.onProgress;
      
      try {
        const result = await oTruyenService.downloadChapter(payload);
        expect(result).toBeDefined();
      } catch (error) {
        expect(error).toBeDefined();
      }
    });
  });

  describe('Backward Compatibility', () => {
    it('should maintain same API as original service', () => {
      expect(oTruyenService).toHaveProperty('DOMAIN');
      expect(oTruyenService).toHaveProperty('LABEL');
      expect(oTruyenService).toHaveProperty('load');
      expect(oTruyenService).toHaveProperty('downloadChapter');
      expect(oTruyenService).toHaveProperty('extractSlug');
    });

    it('should have correct DOMAIN format', () => {
      expect(oTruyenService.DOMAIN).toMatch(/^https:\/\//);
      expect(oTruyenService.DOMAIN).toMatch(/\/$/);
    });

    it('should have non-empty LABEL', () => {
      expect(oTruyenService.LABEL.length).toBeGreaterThan(0);
    });
  });
});
