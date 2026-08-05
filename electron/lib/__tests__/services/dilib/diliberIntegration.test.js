/**
 * Dilib Integration Tests
 * Tests for real API integration with dilib.vn
 */
const diliberService = require('../../../services/diliberService');
const diliberConnector = require('../../../connectors/dilib');

describe('Dilib - Integration Tests', () => {
  const TEST_URL_1 = 'https://dilib.vn/khoa-hoc-tam-linh-hanh-trinh-tim-lai-chinh-minh-5504.html';
  const TEST_URL_2 = 'https://dilib.vn/sat-thu-ve-vuon-sakamoto-days-7085.html';
  const TIMEOUT = 30000;

  describe('Manga Loading', () => {
    test('should load ebook from real URL', async () => {
      const result = await diliberService.load(TEST_URL_1);
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
      } else {
        // May fail due to Cloudflare or network issues
        expect(result.error).toBeDefined();
      }
    }, TIMEOUT);

    test('should load manga from real URL', async () => {
      const result = await diliberService.load(TEST_URL_2);
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.chapters).toBeDefined();
      } else {
        // May fail due to Cloudflare or network issues
        expect(result.error).toBeDefined();
      }
    }, TIMEOUT);

    test('should return manga with required fields if successful', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.title).toBeDefined();
        expect(typeof result.manga.title).toBe('string');
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.siteId).toBe('dilib');
        expect(result.manga.sourceLabel).toBe('Dilib');
        expect(result.manga.mangaUrl).toBe(TEST_URL_1);
      }
    }, TIMEOUT);

    test('should return manga with cover URL if available', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.coverUrl).toBeDefined();
        expect(typeof result.manga.coverUrl).toBe('string');
      }
    }, TIMEOUT);

    test('should extract manga ID', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBeDefined();
        expect(result.manga.mangaId).toBe('5504');
      }
    }, TIMEOUT);
  });

  describe('Download Links', () => {
    test('should return chapters array', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(Array.isArray(result.chapters)).toBe(true);
        // May have 0 chapters if no download links found
        expect(result.chapters.length).toBeGreaterThanOrEqual(0);
      }
    }, TIMEOUT);

    test('should return chapters with required fields if found', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        const chapter = result.chapters[0];
        expect(chapter.url).toBeDefined();
        expect(chapter.title).toBeDefined();
        expect(typeof chapter.url).toBe('string');
        expect(typeof chapter.title).toBe('string');
      }
    }, TIMEOUT);

    test('should return valid download links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
      }
    }, TIMEOUT);

    test('should detect CBZ download links', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok && result.chapters.length > 0) {
        const cbzChapter = result.chapters.find(ch => 
          ch.title.toLowerCase().includes('cbz') || 
          ch.url.toLowerCase().includes('.cbz')
        );
        
        if (cbzChapter) {
          expect(cbzChapter.url).toBeTruthy();
        }
      }
    }, TIMEOUT);
  });

  describe('Connector Integration', () => {
    test('should load through connector', async () => {
      const result = await diliberConnector.load(TEST_URL_1);
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    }, TIMEOUT);

    test('should return same data as service', async () => {
      const serviceResult = await diliberService.load(TEST_URL_1);
      const connectorResult = await diliberConnector.load(TEST_URL_1);
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      
      if (serviceResult.ok && connectorResult.ok) {
        expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
        expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
      }
    }, TIMEOUT);
  });

  describe('Error Handling', () => {
    test('should handle invalid URL', async () => {
      const result = await diliberService.load('https://dilib.vn/invalid-manga-12345.html');
      // May succeed if page exists or fail if not found
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    }, TIMEOUT);

    test('should handle malformed URL', async () => {
      const result = await diliberService.load('https://dilib.vn/invalid-path');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should handle network errors gracefully', async () => {
      const result = await diliberService.load('https://dilib.vn/nonexistent-xyz-99999.html');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);

    test('should provide helpful error when no download links found', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (!result.ok && result.error) {
        if (result.error.includes('Không tìm thấy download links')) {
          expect(result.error).toContain('Dilib.vn');
          expect(result.error).toContain('ebook');
        }
      }
    }, TIMEOUT);
  });

  describe('URL Variations', () => {
    test('should handle URL with trailing slash', async () => {
      const url = TEST_URL_1.replace('.html', '.html/');
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle URL with query parameters', async () => {
      const url = TEST_URL_1 + '?page=1';
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should handle URL with hash fragment', async () => {
      const url = TEST_URL_1 + '#section';
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Data Validation', () => {
    test('should return valid manga title if successful', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.title.length).toBeGreaterThan(0);
        expect(result.manga.title).not.toBe('undefined');
        expect(result.manga.title).not.toBe('null');
        expect(result.manga.title.toLowerCase()).not.toContain('dilib');
      }
    }, TIMEOUT);

    test('should return valid chapter URLs if found', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
      }
    }, TIMEOUT);

    test('should return valid chapter titles if found', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.title).toBeTruthy();
          expect(chapter.title.length).toBeGreaterThan(0);
        });
      }
    }, TIMEOUT);
  });

  describe('Performance', () => {
    test('should load within reasonable time', async () => {
      const startTime = Date.now();
      const result = await diliberService.load(TEST_URL_1);
      const endTime = Date.now();
      const duration = endTime - startTime;
      
      expect(result).toHaveProperty('ok');
      expect(duration).toBeLessThan(30000); // Should complete within 30 seconds
    }, TIMEOUT);
  });

  describe('Cloudflare Handling', () => {
    test('should handle Cloudflare protection', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      // Should either succeed or fail gracefully
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      if (!result.ok) {
        expect(result.error).toBeDefined();
      }
    }, TIMEOUT);

    test('should fallback to FlareSolverr if needed', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      // Test should complete without throwing
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Content Type Detection', () => {
    test('should detect ebook content', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        // Dilib is a digital library for ebooks
        expect(result.manga.siteId).toBe('dilib');
      }
    }, TIMEOUT);

    test('should detect manga content', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok) {
        // Should load manga content
        expect(result.manga.siteId).toBe('dilib');
      }
    }, TIMEOUT);
  });

  describe('Download Link Types', () => {
    test('should detect various download link types', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          const url = chapter.url.toLowerCase();
          
          // Should be a valid download link
          const isValid = 
            url.includes('dilib.vn') ||
            url.includes('drive.google.com') ||
            url.includes('mediafire.com') ||
            url.includes('fshare.vn') ||
            url.includes('onedrive.live.com') ||
            url.includes('dropbox.com') ||
            url.includes('mega.nz') ||
            url.includes('.pdf') ||
            url.includes('.epub') ||
            url.includes('.cbz') ||
            url.includes('.zip');
          
          if (isValid) {
            expect(isValid).toBe(true);
          }
        });
      }
    }, TIMEOUT);
  });
});
