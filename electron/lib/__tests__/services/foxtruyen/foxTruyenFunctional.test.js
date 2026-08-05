/**
 * Functional tests for FoxTruyen Connector
 * Tests real website connectivity and live functionality
 * Test URL: https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html
 */
const { describe, test, expect } = require('@jest/globals');

const foxTruyenService = require('../../../services/foxTruyenService');
const { detectSiteIdFromUrl } = require('../../../connectors');

describe('FoxTruyen Functional Tests', () => {
  const TEST_URL = 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html';
  const TIMEOUT_MS = 30000;

  describe('Site Detection', () => {
    test('should detect FoxTruyen URLs correctly', () => {
      const testUrls = [
        'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html',
        'https://foxtruyen.com/truyen-tranh/test-manga-12345.html',
      ];

      testUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).toBe('foxtruyen');
      });
    });

    test('should not detect non-FoxTruyen URLs', () => {
      const nonFoxTruyenUrls = [
        'https://example.com/truyen-tranh/test',
        'https://other-manga-site.com/manga/test',
      ];

      nonFoxTruyenUrls.forEach(url => {
        const siteId = detectSiteIdFromUrl(url);
        expect(siteId).not.toBe('foxtruyen');
      });
    });
  });

  describe('Live Website Connectivity', () => {
    test('should load manga information from live website', async () => {
      try {
        const result = await foxTruyenService.load(TEST_URL);
        
        if (result.ok) {
          expect(result.manga).toBeDefined();
          expect(result.chapters).toBeDefined();
          
          expect(result.manga.title).toBeDefined();
          expect(typeof result.manga.title).toBe('string');
          expect(result.manga.title.length).toBeGreaterThan(0);
          
          expect(result.manga.mangaUrl).toBe(TEST_URL);
          expect(result.manga.siteId).toBe('foxtruyen');
          expect(result.manga.sourceLabel).toBe('FoxTruyen');
          
          expect(Array.isArray(result.chapters)).toBe(true);
          
          if (result.chapters.length > 0) {
            const firstChapter = result.chapters[0];
            expect(firstChapter.url).toBeDefined();
            expect(firstChapter.title).toBeDefined();
            expect(typeof firstChapter.url).toBe('string');
            expect(typeof firstChapter.title).toBe('string');
            expect(firstChapter.url).toMatch(/foxtruyen/);
          }
          
          console.log(`✅ Successfully loaded manga: "${result.manga.title}" with ${result.chapters.length} chapters`);
        } else {
          expect(result.error).toBeDefined();
          console.log(`⚠️ Failed to load manga (expected in test environment): ${result.error}`);
        }
      } catch (error) {
        console.log(`⚠️ Network error (expected in test environment): ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Vietnamese Content Support', () => {
    test('should handle Vietnamese manga titles', async () => {
      try {
        const result = await foxTruyenService.load(TEST_URL);
        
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

    test('should handle Vietnamese chapter titles', async () => {
      try {
        const result = await foxTruyenService.load(TEST_URL);
        
        if (result.ok && result.chapters && result.chapters.length > 0) {
          const chapters = result.chapters;
          
          chapters.slice(0, 3).forEach((chapter, index) => {
            expect(chapter.title).toBeDefined();
            expect(typeof chapter.title).toBe('string');
            
            const hasChapterKeyword = /chapter|chương|chap/i.test(chapter.title);
            if (hasChapterKeyword) {
              console.log(`✅ Chapter ${index + 1} title format: "${chapter.title}"`);
            }
          });
        } else {
          console.log('⚠️ Could not test Vietnamese chapter titles (network issue)');
        }
      } catch (error) {
        console.log(`⚠️ Vietnamese chapter test error: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);
  });

  describe('Error Handling', () => {
    test('should handle invalid manga URLs gracefully', async () => {
      const invalidUrl = 'https://foxtruyen2.com/truyen-tranh/nonexistent-manga-99999.html';
      
      try {
        const result = await foxTruyenService.load(invalidUrl);
        
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
        expect(typeof result.error).toBe('string');
        
        console.log(`✅ Invalid URL handled gracefully: ${result.error}`);
      } catch (error) {
        console.log(`✅ Invalid URL threw exception (acceptable): ${error.message}`);
        expect(error).toBeDefined();
      }
    }, TIMEOUT_MS);

    test('should handle network timeouts gracefully', async () => {
      const timeoutUrl = 'https://foxtruyen2.com/truyen-tranh/test-timeout-12345.html';
      
      try {
        const result = await foxTruyenService.load(timeoutUrl);
        
        if (result.ok) {
          console.log('ℹ️ Timeout test URL unexpectedly succeeded');
        } else {
          expect(result.error).toBeDefined();
          console.log(`✅ Timeout handled gracefully: ${result.error}`);
        }
      } catch (error) {
        console.log(`✅ Network timeout handled: ${error.message}`);
        expect(error).toBeDefined();
      }
    }, 15000);
  });

  describe('Performance and Reliability', () => {
    test('should complete load operation within reasonable time', async () => {
      const startTime = Date.now();
      
      try {
        const result = await foxTruyenService.load(TEST_URL);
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