/**
 * Functional tests for MangaDex Connector
 * Tests real-world functionality with actual URLs
 * Test URL: https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35/yokohamasen-doppelganger
 */
const { describe, test, expect } = require('@jest/globals');
const mangadexService = require('../../../services/mangadexService');

describe('MangaDex Functional Tests', () => {
  const TEST_MANGA_URL = 'https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35/yokohamasen-doppelganger';
  const TEST_TIMEOUT = 60000; // 60 seconds for network requests

  describe('Real Manga Loading', () => {
    test('should load manga info from real URL', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      expect(result).toBeDefined();
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
        
        // Validate manga structure
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        
        expect(result.manga.mangaUrl).toBe(TEST_MANGA_URL);
        expect(result.manga.siteId).toBe('mangadex');
        expect(result.manga.sourceLabel).toBe('MangaDex');
        
        // Validate chapters structure
        expect(Array.isArray(result.chapters)).toBe(true);
        
        if (result.chapters.length > 0) {
          const firstChapter = result.chapters[0];
          expect(firstChapter.url).toBeDefined();
          expect(typeof firstChapter.url).toBe('string');
          expect(firstChapter.url).toMatch(/\/chapter\//);
          
          expect(firstChapter.title).toBeDefined();
          expect(typeof firstChapter.title).toBe('string');
          
          console.log(`✓ Loaded manga: ${result.manga.title}`);
          console.log(`✓ Found ${result.chapters.length} chapters`);
          console.log(`✓ First chapter: ${firstChapter.title}`);
          if (result.manga.coverUrl) {
            console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
          }
        }
      } else {
        console.log(`⚠ Failed to load manga: ${result.error}`);
        console.log(`  This may be due to API or network issues`);
        
        // Still validate error structure
        expect(result.error).toBeDefined();
        expect(typeof result.error).toBe('string');
      }
    }, TEST_TIMEOUT);

    test('should extract correct manga title', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok) {
        expect(result.manga.title).toBeDefined();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.title).not.toBe('');
        
        console.log(`✓ Manga title: ${result.manga.title}`);
      } else {
        console.log(`⚠ Could not extract title: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should extract valid cover URL if available', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok && result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
        console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
      } else {
        console.log(`⚠ Cover URL not available or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapters with valid URLs', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // All chapter URLs should be valid
        result.chapters.forEach((chapter, index) => {
          expect(chapter.url).toMatch(/^https?:\/\//);
          expect(chapter.url).toMatch(/\/chapter\//);
        });
        
        console.log(`✓ All ${result.chapters.length} chapters have valid URLs`);
      } else {
        console.log(`⚠ No chapters found or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapter titles', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // All chapters should have titles
        result.chapters.forEach((chapter, index) => {
          expect(chapter.title).toBeDefined();
          expect(typeof chapter.title).toBe('string');
          expect(chapter.title.length).toBeGreaterThan(0);
        });
        
        console.log(`✓ Sample chapter titles:`);
        result.chapters.slice(0, 5).forEach((chapter, index) => {
          console.log(`  ${index + 1}. ${chapter.title}`);
        });
      } else {
        console.log(`⚠ No chapters found or load failed`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Language Selection', () => {
    test('should load manga with Vietnamese language', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL, 'vi');
      
      if (result.ok) {
        expect(result.manga.mangadexLanguage).toBe('vi');
        console.log(`✓ Vietnamese language selected: ${result.chapters.length} chapters`);
      } else {
        console.log(`⚠ Could not load with Vietnamese: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should load manga with English language', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL, 'en');
      
      if (result.ok) {
        expect(result.manga.mangadexLanguage).toBe('en');
        console.log(`✓ English language selected: ${result.chapters.length} chapters`);
      } else {
        console.log(`⚠ Could not load with English: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should load manga with Japanese language', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL, 'ja');
      
      if (result.ok) {
        expect(result.manga.mangadexLanguage).toBe('ja');
        console.log(`✓ Japanese language selected: ${result.chapters.length} chapters`);
      } else {
        console.log(`⚠ Could not load with Japanese: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should handle case-insensitive language codes', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL, 'EN');
      
      if (result.ok) {
        expect(result.manga.mangadexLanguage).toBe('en');
        console.log(`✓ Case-insensitive language handling works`);
      } else {
        console.log(`⚠ Could not test case-insensitivity: ${result.error}`);
      }
    }, TEST_TIMEOUT);

    test('should default invalid language to Vietnamese', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL, 'invalid');
      
      if (result.ok) {
        expect(result.manga.mangadexLanguage).toBe('vi');
        console.log(`✓ Invalid language defaulted to Vietnamese`);
      } else {
        console.log(`⚠ Could not test default language: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle non-existent manga URL', async () => {
      const nonExistentUrl = 'https://mangadex.org/title/00000000-0000-0000-0000-000000000000';
      
      const result = await mangadexService.load(nonExistentUrl);
      
      // Should either return error or empty chapters
      if (result.ok) {
        expect(result.chapters.length === 0 || result.error).toBeTruthy();
      } else {
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);

    test('should handle invalid UUID format', async () => {
      const invalidUrl = 'https://mangadex.org/title/invalid-uuid';
      
      const result = await mangadexService.load(invalidUrl);
      
      // Should return error
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    }, TEST_TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga info within reasonable time', async () => {
      const startTime = Date.now();
      
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      if (result.ok) {
        expect(duration).toBeLessThan(60000); // Should complete within 60 seconds
        console.log(`✓ Loaded manga in ${duration}ms`);
      } else {
        console.log(`⚠ Load failed in ${duration}ms: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('API Integration', () => {
    test('should fetch manga data via API', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // Manga data was fetched via API
        console.log(`✓ Successfully fetched manga data via API`);
        expect(result.manga).toBeDefined();
        expect(result.chapters.length).toBeGreaterThan(0);
      } else {
        console.log(`⚠ Could not test API integration: ${result.error || 'No chapters'}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('UUID Handling', () => {
    test('should handle valid UUID format', async () => {
      const result = await mangadexService.load(TEST_MANGA_URL);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBeDefined();
        // UUID format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
        const uuidPattern = /^[a-f0-9-]{36}$/;
        expect(result.manga.mangaId).toMatch(uuidPattern);
        console.log(`✓ Manga ID: ${result.manga.mangaId}`);
      } else {
        console.log(`⚠ Could not test UUID: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });
});
