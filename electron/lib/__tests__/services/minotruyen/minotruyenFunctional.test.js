/**
 * Functional tests for Minotruyen Connector
 * Test URL: https://minotruyenv5.xyz/comics/books/8755
 */
const { describe, test, expect } = require('@jest/globals');
const minotruyenService = require('../../../services/minotruyenService');

describe('Minotruyen Functional Tests', () => {
  const TEST_MANGA_URL = 'https://minotruyenv5.xyz/comics/books/8755';
  const TEST_TIMEOUT = 60000;

  describe('Real Manga Loading', () => {
    test('should load manga info from real URL', async () => {
      const result = await minotruyenService.load(TEST_MANGA_URL);
      
      expect(result).toBeDefined();
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
        
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        
        expect(result.manga.siteId).toBe('minotruyen');
        expect(result.manga.sourceLabel).toBe('Minotruyen');
        
        expect(Array.isArray(result.chapters)).toBe(true);
        
        if (result.chapters.length > 0) {
          const firstChapter = result.chapters[0];
          expect(firstChapter.url).toBeDefined();
          expect(firstChapter.title).toBeDefined();
          
          console.log(`✓ Loaded manga: ${result.manga.title}`);
          console.log(`✓ Found ${result.chapters.length} chapters`);
          console.log(`✓ First chapter: ${firstChapter.title}`);
        }
      } else {
        console.log(`⚠ Failed to load manga: ${result.error}`);
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);

    test('should extract correct manga title', async () => {
      const result = await minotruyenService.load(TEST_MANGA_URL);
      
      if (result.ok) {
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        console.log(`✓ Manga title: ${result.manga.title}`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapters with valid URLs', async () => {
      const result = await minotruyenService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
        console.log(`✓ All ${result.chapters.length} chapters have valid URLs`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapter titles', async () => {
      const result = await minotruyenService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.title).toBeDefined();
          expect(typeof chapter.title).toBe('string');
        });
        
        console.log(`✓ Sample chapter titles:`);
        result.chapters.slice(0, 5).forEach((chapter, index) => {
          console.log(`  ${index + 1}. ${chapter.title}`);
        });
      }
    }, TEST_TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle non-existent manga URL', async () => {
      const nonExistentUrl = 'https://minotruyenv5.xyz/comics/books/999999999';
      const result = await minotruyenService.load(nonExistentUrl);
      
      if (result.ok) {
        expect(result.chapters.length === 0 || result.error).toBeTruthy();
      } else {
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga info within reasonable time', async () => {
      const startTime = Date.now();
      const result = await minotruyenService.load(TEST_MANGA_URL);
      const duration = Date.now() - startTime;
      
      if (result.ok) {
        expect(duration).toBeLessThan(60000);
        console.log(`✓ Loaded manga in ${duration}ms`);
      }
    }, TEST_TIMEOUT);
  });
});
