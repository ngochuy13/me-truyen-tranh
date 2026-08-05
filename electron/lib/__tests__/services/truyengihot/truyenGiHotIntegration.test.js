/**
 * Integration tests for TruyenGiHotService (live OTruyen API)
 */
const { describe, it, expect, beforeAll } = require('@jest/globals');
const truyenGiHotService = require('../../../services/truyenGiHotService');

const TEST_MANGA_URL = 'https://truyengihot.org/truyen/usogui';

jest.setTimeout(30000);

describe('TruyenGiHotService Integration', () => {
  describe('Load Manga - Real API', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await truyenGiHotService.load(TEST_MANGA_URL);
    });

    it('should successfully load manga from truyengihot URL', () => {
      expect(loadResult.ok).toBe(true);
    });

    it('should return Usogui metadata', () => {
      expect(loadResult.manga.title).toMatch(/Usogui/i);
      expect(loadResult.manga.siteId).toBe('truyengihot');
      expect(loadResult.manga.sourceLabel).toBe('TruyenGiHot');
      expect(loadResult.manga.mangaUrl).toBe(TEST_MANGA_URL);
    });

    it('should return chapters from OTruyen CDN', () => {
      expect(loadResult.chapters.length).toBeGreaterThan(100);
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.url).toMatch(/otruyencdn\.com/);
        expect(chapter.title).toMatch(/Chương/i);
      });
    });
  });
});
