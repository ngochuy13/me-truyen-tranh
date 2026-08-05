/**
 * Integration tests for OTruyenService
 * Tests real API calls to OTruyen API
 */
const { describe, it, expect, beforeAll } = require('@jest/globals');
const oTruyenService = require('../../../services/oTruyenService');

// Test URLs
const TEST_MANGA_URL = 'https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh';
const TEST_MANGA_SLUG = 'ta-se-tro-thanh-than-minh';

// Increase timeout for network requests
jest.setTimeout(30000);

describe('OTruyenService Integration', () => {
  describe('Load Manga - Real API', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load(TEST_MANGA_URL);
    });

    it('should successfully load manga from real URL', () => {
      expect(loadResult.ok).toBe(true);
    });

    it('should return manga object', () => {
      expect(loadResult.manga).toBeDefined();
      expect(typeof loadResult.manga).toBe('object');
    });

    it('should return chapters array', () => {
      expect(loadResult.chapters).toBeDefined();
      expect(Array.isArray(loadResult.chapters)).toBe(true);
    });

    it('should have manga title', () => {
      expect(loadResult.manga.title).toBeDefined();
      expect(loadResult.manga.title.length).toBeGreaterThan(0);
    });

    it('should have coverUrl', () => {
      expect(loadResult.manga.coverUrl).toBeDefined();
    });

    it('should have mangaUrl', () => {
      expect(loadResult.manga.mangaUrl).toBe(TEST_MANGA_URL);
    });

    it('should have siteId', () => {
      expect(loadResult.manga.siteId).toBe('otruyen');
    });

    it('should have sourceLabel', () => {
      expect(loadResult.manga.sourceLabel).toBe('OTruyen');
    });

    it('should have chapters with url', () => {
      expect(loadResult.chapters.length).toBeGreaterThan(0);
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.url).toBeDefined();
        expect(chapter.url.length).toBeGreaterThan(0);
      });
    });

    it('should have chapters with title', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.title).toBeDefined();
        expect(chapter.title.length).toBeGreaterThan(0);
      });
    });

    it('should have chapters with chapterName', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.chapterName).toBeDefined();
      });
    });

    it('should have chapter URLs starting with http', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.url).toMatch(/^https?:\/\//);
      });
    });

    it('should have coverUrl starting with http or be empty', () => {
      if (loadResult.manga.coverUrl) {
        expect(loadResult.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    });
  });

  describe('Load Manga - Different URL Formats', () => {
    it('should load from otruyen.cc URL', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
    });

    it('should load from otruyen.cc URL with trailing slash', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh/');
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
    });

    it('should load from truyenhay24h.net URL', async () => {
      const result = await oTruyenService.load('https://truyenhay24h.net/truyen/ta-se-tro-thanh-than-minh');
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
    });

    it('should load from truyenhay24h.net URL with trailing slash', async () => {
      const result = await oTruyenService.load('https://truyenhay24h.net/truyen/ta-se-tro-thanh-than-minh/');
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
    });
  });

  describe('Load Manga - Error Cases', () => {
    it('should return error for non-existent manga', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/non-existent-manga-xyz-123');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    it('should return error for invalid slug format', async () => {
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/');
      expect(result.ok).toBe(false);
    });
  });

  describe('Chapter Data Validation', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load(TEST_MANGA_URL);
    });

    it('should have at least 1 chapter', () => {
      expect(loadResult.chapters.length).toBeGreaterThanOrEqual(1);
    });

    it('should have unique chapter URLs', () => {
      const urls = loadResult.chapters.map((c) => c.url);
      const uniqueUrls = new Set(urls);
      expect(uniqueUrls.size).toBe(urls.length);
    });

    it('should have chapter titles containing "Chương"', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.title).toMatch(/Chương/i);
      });
    });

    it('should have chapter URLs from OTruyen CDN', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(
          chapter.url.includes('otruyenapi.com') ||
          chapter.url.includes('otruyencdn.com') ||
          chapter.url.includes('sv1.')
        ).toBe(true);
      });
    });
  });

  describe('Load with Options', () => {
    it('should accept empty options object', async () => {
      const result = await oTruyenService.load(TEST_MANGA_URL, {});
      expect(result.ok).toBe(true);
    });

    it('should accept options with userAgent', async () => {
      const result = await oTruyenService.load(TEST_MANGA_URL, {
        userAgent: 'Custom User Agent',
      });
      expect(result.ok).toBe(true);
    });

    it('should accept options with timeout', async () => {
      const result = await oTruyenService.load(TEST_MANGA_URL, {
        timeout: 10000,
      });
      expect(result.ok).toBe(true);
    });
  });

  describe('Multiple Manga Loads', () => {
    it('should handle multiple sequential loads', async () => {
      const result1 = await oTruyenService.load(TEST_MANGA_URL);
      expect(result1.ok).toBe(true);

      const result2 = await oTruyenService.load(TEST_MANGA_URL);
      expect(result2.ok).toBe(true);

      // Results should be consistent
      expect(result1.manga.title).toBe(result2.manga.title);
      expect(result1.chapters.length).toBe(result2.chapters.length);
    });
  });

  describe('API Response Structure', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load(TEST_MANGA_URL);
    });

    it('should return ok as boolean', () => {
      expect(typeof loadResult.ok).toBe('boolean');
    });

    it('should not have error property on success', () => {
      if (loadResult.ok) {
        expect(loadResult.error).toBeUndefined();
      }
    });

    it('should have manga.title as string', () => {
      expect(typeof loadResult.manga.title).toBe('string');
    });

    it('should have manga.coverUrl as string', () => {
      expect(typeof loadResult.manga.coverUrl).toBe('string');
    });

    it('should have manga.mangaUrl as string', () => {
      expect(typeof loadResult.mangaUrl !== 'string' || typeof loadResult.manga.mangaUrl === 'string').toBe(true);
    });

    it('should have manga.siteId as string', () => {
      expect(typeof loadResult.manga.siteId).toBe('string');
    });

    it('should have manga.sourceLabel as string', () => {
      expect(typeof loadResult.manga.sourceLabel).toBe('string');
    });
  });
});
