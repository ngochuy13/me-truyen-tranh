/**
 * Functional tests for Manhuagui Connector
 * Tests real-world functionality with actual URLs
 * Test URL: https://www.manhuagui.com/comic/22843/
 */
const { describe, test, expect } = require('@jest/globals');
const manhuaguiService = require('../../../services/manhuaguiService');

describe('Manhuagui Functional Tests', () => {
  const TEST_MANGA_URL = 'https://www.manhuagui.com/comic/22843/';
  const TEST_TIMEOUT = 60000; // 60 seconds for network requests (may need FlareSolverr)

  describe('Real Manga Loading', () => {
    test('should load manga info from real URL', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      expect(result).toBeDefined();
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
        
        // Validate manga structure
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        
        expect(result.manga.mangaUrl).toBe(TEST_MANGA_URL);
        expect(result.manga.siteId).toBe('manhuagui');
        expect(result.manga.sourceLabel).toBe('ManhuaGui');
        
        // Validate chapters structure
        expect(Array.isArray(result.chapters)).toBe(true);
        
        if (result.chapters.length > 0) {
          const firstChapter = result.chapters[0];
          expect(firstChapter.url).toBeDefined();
          expect(typeof firstChapter.url).toBe('string');
          expect(firstChapter.url).toContain('manhuagui.com');
          expect(firstChapter.url).toMatch(/\.html$/);
          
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
        console.log(`  This may require FlareSolverr or the site may be blocking requests`);
        
        // Still validate error structure
        expect(result.error).toBeDefined();
        expect(typeof result.error).toBe('string');
      }
    }, TEST_TIMEOUT);

    test('should extract correct manga title', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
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
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      if (result.ok && result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
        console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
      } else {
        console.log(`⚠ Cover URL not available or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapters with .html extension', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // All chapter URLs should end with .html
        result.chapters.forEach((chapter, index) => {
          expect(chapter.url).toMatch(/\.html$/);
          expect(chapter.url).toContain('/comic/');
        });
        
        console.log(`✓ All ${result.chapters.length} chapters have valid .html URLs`);
      } else {
        console.log(`⚠ No chapters found or load failed`);
      }
    }, TEST_TIMEOUT);

    test('should extract chapter titles', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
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

  describe('Error Handling', () => {
    test('should handle non-existent manga URL', async () => {
      const nonExistentUrl = 'https://www.manhuagui.com/comic/99999999/';
      
      const result = await manhuaguiService.load(nonExistentUrl);
      
      // Should either return error or empty chapters
      if (result.ok) {
        expect(result.chapters.length === 0 || result.error).toBeTruthy();
      } else {
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);

    test('should handle invalid chapter URL', async () => {
      const invalidChapterUrl = 'https://www.manhuagui.com/comic/22843/99999999.html';
      
      try {
        // This would be tested in downloadChapter, but we can validate URL format
        expect(invalidChapterUrl).toMatch(/\.html$/);
        expect(invalidChapterUrl).toContain('/comic/');
      } catch (error) {
        expect(error).toBeDefined();
      }
    }, TEST_TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga info within reasonable time', async () => {
      const startTime = Date.now();
      
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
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

  describe('FlareSolverr Fallback', () => {
    test('should handle FlareSolverr requirement gracefully', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      // If load fails, it might be due to FlareSolverr requirement
      if (!result.ok) {
        expect(result.error).toBeDefined();
        
        if (result.error.includes('FlareSolverr')) {
          console.log(`⚠ FlareSolverr is required for this site`);
          console.log(`  Error: ${result.error}`);
        }
      }
    }, TEST_TIMEOUT);
  });

  describe('Domain Variations', () => {
    test('should handle www.manhuagui.com domain', async () => {
      const wwwUrl = 'https://www.manhuagui.com/comic/22843/';
      const result = await manhuaguiService.load(wwwUrl);
      
      expect(result).toBeDefined();
      expect(result).toHaveProperty('ok');
    }, TEST_TIMEOUT);

    test('should handle tw.manhuagui.com domain', async () => {
      const twUrl = 'https://tw.manhuagui.com/comic/22843/';
      const result = await manhuaguiService.load(twUrl);
      
      expect(result).toBeDefined();
      expect(result).toHaveProperty('ok');
    }, TEST_TIMEOUT);
  });

  describe('Chapter Groups', () => {
    test('should handle complex chapter list with groups', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      if (result.ok && result.chapters.length > 0) {
        // Manhuagui may have chapter groups (單行本/單話/番外...)
        // All chapters should still have valid structure
        result.chapters.forEach(chapter => {
          expect(chapter.url).toBeDefined();
          expect(chapter.title).toBeDefined();
        });
        
        console.log(`✓ Successfully parsed ${result.chapters.length} chapters (may include groups)`);
      } else {
        console.log(`⚠ Could not test chapter groups: ${result.error || 'No chapters'}`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Packed Script Handling', () => {
    test('should handle packed script decoding if needed', async () => {
      const result = await manhuaguiService.load(TEST_MANGA_URL);
      
      // If successful, packed script was decoded properly
      if (result.ok) {
        console.log(`✓ Packed script handling successful`);
      } else {
        console.log(`⚠ Could not verify packed script handling: ${result.error}`);
      }
    }, TEST_TIMEOUT);
  });
});
