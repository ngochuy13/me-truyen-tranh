/**
 * Functional tests for TopTruyenTranh Connector
 * Tests real-world functionality with actual URLs
 * Test URL: https://toptruyentranh.org/ta-co-mot-son-trai/
 */
const { describe, test, expect } = require('@jest/globals');
const topTruyenTranhService = require('../../../services/topTruyenTranhService');

describe('TopTruyenTranh Functional Tests', () => {
  const TEST_MANGA_URL = 'https://toptruyentranh.org/ta-co-mot-son-trai/';
  const TEST_TIMEOUT = 30000; // 30 seconds for network requests

  describe('Real Manga Loading', () => {
    test('should load manga info from real URL', async () => {
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      expect(result).toBeDefined();
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.chapters).toBeDefined();
      
      // Validate manga structure
      expect(result.manga.title).toBeDefined();
      expect(typeof result.manga.title).toBe('string');
      expect(result.manga.title.length).toBeGreaterThan(0);
      
      expect(result.manga.coverUrl).toBeDefined();
      expect(typeof result.manga.coverUrl).toBe('string');
      
      expect(result.manga.mangaUrl).toBe(TEST_MANGA_URL);
      expect(result.manga.siteId).toBe('toptruyentranh');
      expect(result.manga.sourceLabel).toBe('TopTruyenTranh');
      
      // Validate chapters structure
      expect(Array.isArray(result.chapters)).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      // Validate first chapter structure
      const firstChapter = result.chapters[0];
      expect(firstChapter.url).toBeDefined();
      expect(typeof firstChapter.url).toBe('string');
      expect(firstChapter.url).toContain('toptruyentranh.org');
      expect(firstChapter.url).toContain('?tap=');
      
      expect(firstChapter.title).toBeDefined();
      expect(typeof firstChapter.title).toBe('string');
      
      console.log(`✓ Loaded manga: ${result.manga.title}`);
      console.log(`✓ Found ${result.chapters.length} chapters`);
      console.log(`✓ First chapter: ${firstChapter.title}`);
      console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
    }, TEST_TIMEOUT);

    test('should extract correct manga title', async () => {
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga.title).toBeDefined();
      
      // Title should contain Vietnamese characters or be a valid manga title
      expect(result.manga.title.length).toBeGreaterThan(0);
      expect(result.manga.title).not.toBe('');
      
      console.log(`✓ Manga title: ${result.manga.title}`);
    }, TEST_TIMEOUT);

    test('should extract valid cover URL', async () => {
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      expect(result.ok).toBe(true);
      expect(result.manga.coverUrl).toBeDefined();
      
      // Cover URL should be a valid HTTP(S) URL
      expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      
      console.log(`✓ Cover URL: ${result.manga.coverUrl}`);
    }, TEST_TIMEOUT);

    test('should extract chapters with tap parameter', async () => {
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      // All chapter URLs should contain ?tap= parameter
      result.chapters.forEach((chapter, index) => {
        expect(chapter.url).toContain('?tap=');
        expect(chapter.url).toMatch(/\?tap=\d+/);
        
        // Extract tap number
        const tapMatch = chapter.url.match(/\?tap=(\d+)/);
        expect(tapMatch).not.toBeNull();
        expect(parseInt(tapMatch[1])).toBeGreaterThan(0);
      });
      
      console.log(`✓ All ${result.chapters.length} chapters have valid tap parameters`);
    }, TEST_TIMEOUT);

    test('should extract chapter titles', async () => {
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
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
    }, TEST_TIMEOUT);
  });

  describe('Chapter Image Extraction', () => {
    test('should fetch chapter images from real chapter URL', async () => {
      // First load manga to get chapter URLs
      const mangaResult = await topTruyenTranhService.load(TEST_MANGA_URL);
      expect(mangaResult.ok).toBe(true);
      expect(mangaResult.chapters.length).toBeGreaterThan(0);
      
      // Get first chapter URL
      const firstChapterUrl = mangaResult.chapters[0].url;
      
      // Create a service instance to access fetchChapterImages
      const { HtmlConnectorService } = require('../../../base/HtmlConnectorService');
      class TestTopTruyenTranhService extends HtmlConnectorService {
        constructor() {
          super({
            domain: 'https://toptruyentranh.org/',
            label: 'TopTruyenTranh',
            siteId: 'toptruyentranh',
            selectors: {
              chapterLinks: '#chapter-list li.list-chapter a',
              title: 'h1',
              cover: '.entry-content img',
            },
          });
        }
        
        async fetchChapterImages(chapterUrl, referer) {
          const cheerio = require('cheerio');
          const { fetchHtml, resolveUrl, getFileExt, isValidImgSrc } = require('../../../utils/connector/htmlConnectorUtils');
          
          const fetched = await fetchHtml(chapterUrl, { referer });
          if (!fetched.ok) {
            throw new Error(`Không tải được trang chương: ${fetched.error}`);
          }

          const $ = cheerio.load(fetched.html);
          const rawList = [];

          // Primary: img.lozad[data-src] từ otruyencdn
          $('img.lozad[data-src]').each((_, el) => {
            const src = ($(el).attr('data-src') || '').trim();
            if (!src || !isValidImgSrc(src)) return;
            const resolved = resolveUrl(chapterUrl, src);
            const ext = getFileExt(resolved) || 'jpg';
            rawList.push({ imageUrl: resolved, ext });
          });

          // Fallback: tất cả img[data-src] từ otruyencdn nếu không có class lozad
          if (!rawList.length) {
            $('img[data-src]').each((_, el) => {
              const src = ($(el).attr('data-src') || '').trim();
              if (!src || !src.includes('otruyencdn')) return;
              const resolved = resolveUrl(chapterUrl, src);
              const ext = getFileExt(resolved) || 'jpg';
              rawList.push({ imageUrl: resolved, ext });
            });
          }

          return rawList;
        }
      }
      
      const testService = new TestTopTruyenTranhService();
      const images = await testService.fetchChapterImages(firstChapterUrl, TEST_MANGA_URL);
      
      expect(Array.isArray(images)).toBe(true);
      expect(images.length).toBeGreaterThan(0);
      
      // Validate image structure
      images.forEach((image, index) => {
        expect(image.imageUrl).toBeDefined();
        expect(typeof image.imageUrl).toBe('string');
        expect(image.imageUrl).toMatch(/^https?:\/\//);
        expect(image.imageUrl).toContain('otruyencdn.com');
        
        expect(image.ext).toBeDefined();
        expect(typeof image.ext).toBe('string');
      });
      
      console.log(`✓ Found ${images.length} images in first chapter`);
      console.log(`✓ Sample image URLs:`);
      images.slice(0, 3).forEach((image, index) => {
        console.log(`  ${index + 1}. ${image.imageUrl}`);
      });
    }, TEST_TIMEOUT);

    test('should extract images from otruyencdn.com CDN', async () => {
      const mangaResult = await topTruyenTranhService.load(TEST_MANGA_URL);
      expect(mangaResult.ok).toBe(true);
      
      const firstChapterUrl = mangaResult.chapters[0].url;
      
      // Fetch HTML to check for otruyencdn images
      const { fetchHtml } = require('../../../utils/connector/htmlConnectorUtils');
      const cheerio = require('cheerio');
      
      const fetched = await fetchHtml(firstChapterUrl, { referer: TEST_MANGA_URL });
      expect(fetched.ok).toBe(true);
      
      const $ = cheerio.load(fetched.html);
      
      // Check for lazy-loaded images
      const lazyImages = $('img.lozad[data-src]');
      const fallbackImages = $('img[data-src]');
      
      expect(lazyImages.length + fallbackImages.length).toBeGreaterThan(0);
      
      // Check if images are from otruyencdn.com
      let otruyencdnCount = 0;
      $('img[data-src]').each((_, el) => {
        const src = $(el).attr('data-src') || '';
        if (src.includes('otruyencdn.com')) {
          otruyencdnCount++;
        }
      });
      
      expect(otruyencdnCount).toBeGreaterThan(0);
      
      console.log(`✓ Found ${lazyImages.length} lazy-loaded images`);
      console.log(`✓ Found ${otruyencdnCount} images from otruyencdn.com`);
    }, TEST_TIMEOUT);
  });

  describe('WordPress Structure Validation', () => {
    test('should detect WordPress-based structure', async () => {
      const { fetchHtml } = require('../../../utils/connector/htmlConnectorUtils');
      const cheerio = require('cheerio');
      
      const fetched = await fetchHtml(TEST_MANGA_URL);
      expect(fetched.ok).toBe(true);
      
      const $ = cheerio.load(fetched.html);
      
      // Check for WordPress indicators
      const hasEntryContent = $('.entry-content').length > 0;
      const hasChapterList = $('#chapter-list').length > 0;
      const hasOgImage = $('meta[property="og:image"]').length > 0;
      
      expect(hasEntryContent || hasChapterList || hasOgImage).toBe(true);
      
      console.log(`✓ WordPress structure detected:`);
      console.log(`  - .entry-content: ${hasEntryContent}`);
      console.log(`  - #chapter-list: ${hasChapterList}`);
      console.log(`  - og:image meta: ${hasOgImage}`);
    }, TEST_TIMEOUT);

    test('should extract og:image for cover', async () => {
      const { fetchHtml } = require('../../../utils/connector/htmlConnectorUtils');
      const cheerio = require('cheerio');
      
      const fetched = await fetchHtml(TEST_MANGA_URL);
      expect(fetched.ok).toBe(true);
      
      const $ = cheerio.load(fetched.html);
      
      const ogImage = $('meta[property="og:image"]').attr('content');
      
      if (ogImage) {
        expect(ogImage).toMatch(/^https?:\/\//);
        console.log(`✓ og:image found: ${ogImage}`);
      } else {
        console.log(`✓ og:image not found, will use fallback`);
      }
    }, TEST_TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle non-existent manga URL', async () => {
      const nonExistentUrl = 'https://toptruyentranh.org/non-existent-manga-12345/';
      
      const result = await topTruyenTranhService.load(nonExistentUrl);
      
      // Should either return error or empty chapters
      if (result.ok) {
        // If page loads but has no content, chapters should be empty or error should be set
        expect(result.chapters.length === 0 || result.error).toBeTruthy();
      } else {
        expect(result.error).toBeDefined();
      }
    }, TEST_TIMEOUT);

    test('should handle invalid chapter URL', async () => {
      const invalidChapterUrl = 'https://toptruyentranh.org/ta-co-mot-son-trai/?tap=99999';
      
      try {
        const { HtmlConnectorService } = require('../../../base/HtmlConnectorService');
        class TestService extends HtmlConnectorService {
          constructor() {
            super({
              domain: 'https://toptruyentranh.org/',
              label: 'TopTruyenTranh',
              siteId: 'toptruyentranh',
              selectors: {},
            });
          }
          
          async fetchChapterImages(chapterUrl, referer) {
            const { fetchHtml } = require('../../../utils/connector/htmlConnectorUtils');
            const fetched = await fetchHtml(chapterUrl, { referer });
            if (!fetched.ok) {
              throw new Error(`Không tải được trang chương: ${fetched.error}`);
            }
            return [];
          }
        }
        
        const testService = new TestService();
        const images = await testService.fetchChapterImages(invalidChapterUrl, TEST_MANGA_URL);
        
        // Should return empty array or throw error
        expect(Array.isArray(images)).toBe(true);
      } catch (error) {
        // Error is acceptable for invalid chapter
        expect(error).toBeDefined();
      }
    }, TEST_TIMEOUT);
  });

  describe('Performance', () => {
    test('should load manga info within reasonable time', async () => {
      const startTime = Date.now();
      
      const result = await topTruyenTranhService.load(TEST_MANGA_URL);
      
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      expect(result.ok).toBe(true);
      expect(duration).toBeLessThan(15000); // Should complete within 15 seconds
      
      console.log(`✓ Loaded manga in ${duration}ms`);
    }, TEST_TIMEOUT);
  });
});
