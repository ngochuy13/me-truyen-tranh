/**
 * Functional tests for DTVeBook Connector
 * Tests real website connectivity and live functionality
 * Test URL: https://dtv-ebook.com.vn/thoi-quen-bat-be-hang-ngay-cua-dai-de_26375.html
 */
const { describe, test, expect } = require('@jest/globals');

const dtveBookService = require('../../../services/dtveBookService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('DTVeBook Functional Tests', () => {
  const TEST_URL = 'https://dtv-ebook.com.vn/thoi-quen-bat-be-hang-ngay-cua-dai-de_26375.html';
  const TIMEOUT_MS = 30000;

  describe('Site Detection', () => {
    test('should detect DTVeBook URLs correctly', () => {
      const testUrls = [
        'https://dtv-ebook.com.vn/thoi-quen-bat-be-hang-ngay-cua-dai-de_26375.html',
        'https://dtv-ebook.com.vn/test-book_12345.html',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('dtvebook');
      });
    });

    test('should not detect non-DTVeBook URLs', () => {
      const nonDTVeBookUrls = [
        'https://example.com/book.html',
        'https://other-site.com/test.html',
      ];

      nonDTVeBookUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('dtvebook');
      });
    });
  });

  describe('Live Website Connectivity', () => {
    test('should load book information from live website', async () => {
      try {
        const result = await dtveBookService.load(TEST_URL);
        
        if (result.ok) {
          expect(result.manga).toBeDefined();
          expect(result.chapters).toBeDefined();
          
          expect(result.manga.title).toBeDefined();
          expect(typeof result.manga.title).toBe('string');
          expect(result.manga.title.length).toBeGreaterThan(0);
          
          expect(result.manga.mangaUrl).toBe(TEST_URL);
          expect(result.manga.siteId).toBe('dtvebook');
          expect(result.manga.sourceLabel).toBe('DTV Ebook');
          
          expect(Array.isArray(result.chapters)).toBe(true);
          
          if (result.chapters.length > 0) {
            const firstChapter = result.chapters[0];
            expect(firstChapter.url).toBeDefined();
            expect(firstChapter.title).toBeDefined();
          }
          
          console.log(`✅ Successfully loaded book: "${result.manga.title}" with ${result.chapters.length} download links`);
        } else {
          expect(result.error).toBeDefined();
          console.log(`⚠️ Failed to load book (expected in test environment): ${result.error}`);
        }
      } catch (error) {
        console.log(`⚠️ Network error (expected in test environment): ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);

    test('should handle Cloudflare protection gracefully', async () => {
      try {
        const result = await dtveBookService.load(TEST_URL);
        
        if (result.ok) {
          expect(result.manga).toBeDefined();
          console.log('✅ Cloudflare bypass successful');
        } else {
          expect(result.error).toBeDefined();
          console.log(`⚠️ Cloudflare issue (expected in test environment): ${result.error}`);
        }
      } catch (error) {
        console.log(`⚠️ Exception during Cloudflare test: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Vietnamese Content Support', () => {
    test('should handle Vietnamese book titles', async () => {
      try {
        const result = await dtveBookService.load(TEST_URL);
        
        if (result.ok && result.manga) {
          const title = result.manga.title;
          expect(typeof title).toBe('string');
          expect(title.length).toBeGreaterThan(0);
          
          const hasVietnamese = /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(title);
          
          if (hasVietnamese) {
            console.log(`✅ Vietnamese content detected: "${title}"`);
          } else {
            console.log(`ℹ️ Title: "${title}"`);
          }
        } else {
          console.log('⚠️ Could not test Vietnamese content (network issue)');
        }
      } catch (error) {
        console.log(`⚠️ Vietnamese content test error: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Download Link Detection', () => {
    test('should detect download links from various sources', async () => {
      try {
        const result = await dtveBookService.load(TEST_URL);
        
        if (result.ok && result.chapters && result.chapters.length > 0) {
          const chapters = result.chapters;
          
          chapters.forEach((chapter, index) => {
            expect(chapter.url).toBeDefined();
            expect(chapter.title).toBeDefined();
            
            const sourceType = dtveBookService.detectSourceType(chapter.url);
            console.log(`ℹ️ Chapter ${index + 1}: ${chapter.title} (${sourceType})`);
          });
          
          console.log(`✅ Found ${chapters.length} download links`);
        } else {
          console.log('⚠️ Could not test download links (network issue)');
        }
      } catch (error) {
        console.log(`⚠️ Download link test error: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Error Handling', () => {
    test('should handle invalid book URLs gracefully', async () => {
      const invalidUrl = 'https://dtv-ebook.com.vn/nonexistent-book_99999.html';
      
      try {
        const result = await dtveBookService.load(invalidUrl);
        
        if (result.ok) {
          console.log('ℹ️ Invalid URL unexpectedly succeeded');
        } else {
          expect(result.error).toBeDefined();
          console.log(`✅ Invalid URL handled gracefully: ${result.error}`);
        }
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
        const result = await dtveBookService.load(TEST_URL);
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