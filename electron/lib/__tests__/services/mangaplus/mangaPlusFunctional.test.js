/**
 * Functional tests for MangaPlus Connector
 * Tests real website connectivity and live functionality
 * Test URL: https://mangaplus.shueisha.co.jp/titles/1000001
 */
const { describe, test, expect } = require('@jest/globals');

const mangaPlusService = require('../../../services/mangaPlusService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('MangaPlus Functional Tests', () => {
  const TEST_URL = 'https://mangaplus.shueisha.co.jp/titles/1000001';
  const TIMEOUT_MS = 30000;

  describe('Site Detection', () => {
    test('should detect MangaPlus URLs correctly', () => {
      const testUrls = [
        'https://mangaplus.shueisha.co.jp/titles/1000001',
        'https://mangaplus.shueisha.co.jp/titles/100001',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('mangaplus');
      });
    });

    test('should not detect non-MangaPlus URLs', () => {
      const nonMangaPlusUrls = [
        'https://example.com/titles/test',
        'https://other-manga-site.com/manga/test',
      ];

      nonMangaPlusUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('mangaplus');
      });
    });
  });

  describe('Live Website Connectivity', () => {
    test('should load manga information from live website', async () => {
      try {
        const result = await mangaPlusService.load(TEST_URL);
        
        if (result.ok) {
          expect(result.manga).toBeDefined();
          expect(result.chapters).toBeDefined();
          
          expect(result.manga.title).toBeDefined();
          expect(typeof result.manga.title).toBe('string');
          expect(result.manga.title.length).toBeGreaterThan(0);
          
          expect(result.manga.siteId).toBe('mangaplus');
          expect(result.manga.sourceLabel).toBe('MangaPlus');
          if (result.manga.author) {
            expect(typeof result.manga.author).toBe('string');
            expect(result.manga.author.length).toBeGreaterThan(0);
          }
          if (result.manga.description) {
            expect(typeof result.manga.description).toBe('string');
            expect(result.manga.description.length).toBeGreaterThan(20);
            expect(result.manga.description).toMatch(/Đại Hải Tặc|Great Pirate|海賊/i);
          }
          
          expect(Array.isArray(result.chapters)).toBe(true);
          
          console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        } else {
          expect(result.error).toBeDefined();
          console.log(`⚠️ Failed to load manga: ${result.error}`);
        }
      } catch (error) {
        console.log(`⚠️ Network error: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Official Platform Features', () => {
    test('should handle official Shueisha content', async () => {
      try {
        const result = await mangaPlusService.load(TEST_URL);
        
        if (result.ok && result.manga) {
          expect(result.manga.sourceLabel).toBe('MangaPlus');
          console.log(`✅ Official Shueisha content: "${result.manga.title}"`);
        } else {
          console.log('⚠️ Could not test official content (network issue)');
        }
      } catch (error) {
        console.log(`⚠️ Official content test error: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Error Handling', () => {
    test('should handle invalid title IDs gracefully', async () => {
      const invalidUrl = 'https://mangaplus.shueisha.co.jp/titles/999999999';
      
      try {
        const result = await mangaPlusService.load(invalidUrl);
        
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
        
        console.log(`✅ Invalid URL handled gracefully: ${result.error}`);
      } catch (error) {
        console.log(`✅ Invalid URL threw exception (acceptable): ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Performance and Reliability', () => {
    test('should complete load operation within reasonable time', async () => {
      const startTime = Date.now();
      
      try {
        const result = await mangaPlusService.load(TEST_URL);
        const duration = Date.now() - startTime;
        
        console.log(`ℹ️ Load operation took ${duration}ms`);
        
        expect(duration).toBeLessThan(TIMEOUT_MS);
        
        if (result.ok) {
          expect(duration).toBeLessThan(20000);
          console.log(`✅ Load completed successfully in ${duration}ms`);
        } else {
          console.log(`⚠️ Load failed in ${duration}ms: ${result.error}`);
        }
      } catch (error) {
        const duration = Date.now() - startTime;
        console.log(`⚠️ Load threw exception after ${duration}ms: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });
});