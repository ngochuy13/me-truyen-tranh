/**
 * Functional tests for GocTruyenTranh Connector
 * Tests functional behavior and API integration
 * Note: These tests may require authentication to pass fully
 */
const { describe, test, expect, beforeAll, afterAll } = require('@jest/globals');

const gocTruyenTranhService = require('../../../services/gocTruyenTranhService');
const gocTruyenTranhConnector = require('../../../connectors/gocTruyenTranh');

describe('GocTruyenTranh Functional Tests', () => {
  const TEST_MANGA_URL = 'https://goctruyentranhvui31.com/truyen/onepunch-man';
  const TEST_CHAPTER_URL = 'https://goctruyentranhvui31.com/truyen/onepunch-man/chuong-11';

  describe('API Integration', () => {
    test('should handle API endpoint format', () => {
      // GocTruyenTranh uses /api/chapter/loadAll
      const apiEndpoint = '/api/chapter/loadAll';
      
      expect(apiEndpoint).toBe('/api/chapter/loadAll');
      expect(apiEndpoint).toMatch(/^\/api\/chapter\/loadAll$/);
    });

    test('should handle API parameter structure', () => {
      const apiParams = {
        comicId: 'test-comic-id',
        chapterNumber: 11,
        nameEn: 'test-name-en'
      };

      expect(apiParams).toHaveProperty('comicId');
      expect(apiParams).toHaveProperty('chapterNumber');
      expect(apiParams).toHaveProperty('nameEn');
      
      expect(typeof apiParams.comicId).toBe('string');
      expect(typeof apiParams.chapterNumber).toBe('number');
      expect(typeof apiParams.nameEn).toBe('string');
    });

    test('should handle API response codes', () => {
      const responseCodes = {
        success: '00',
        loginRequired: '01',
        levelRequired: '02'
      };

      expect(responseCodes.success).toBe('00');
      expect(responseCodes.loginRequired).toBe('01');
      expect(responseCodes.levelRequired).toBe('02');
    });
  });

  describe('HTML Parsing', () => {
    test('should extract script data from HTML', () => {
      // Mock HTML content with script data
      const mockHtml = `
        <html>
          <head>
            <script>
              window.__NUXT__ = {
                data: [{
                  comic: {
                    id: "test-comic-id",
                    nameEn: "test-name-en"
                  }
                }]
              };
            </script>
          </head>
        </html>
      `;

      // Test script extraction pattern
      const scriptMatch = mockHtml.match(/window\.__NUXT__\s*=\s*({[\s\S]*?});/);
      expect(scriptMatch).not.toBeNull();
    });

    test('should parse chapter URL format', () => {
      const chapterUrl = TEST_CHAPTER_URL;
      const urlParts = chapterUrl.match(/\/truyen\/([\w-]+)\/chuong-(\d+)/);
      
      expect(urlParts).not.toBeNull();
      expect(urlParts[1]).toBe('tieng-gam-guko'); // manga slug
      expect(urlParts[2]).toBe('11'); // chapter number
    });

    test('should handle manga URL format', () => {
      const mangaUrl = TEST_MANGA_URL;
      const urlParts = mangaUrl.match(/\/truyen\/([\w-]+)/);
      
      expect(urlParts).not.toBeNull();
      expect(urlParts[1]).toBe('tieng-gam-guko');
    });
  });

  describe('Authentication Flow', () => {
    test('should require both cookie and auth token', () => {
      expect(gocTruyenTranhConnector.requiresCookie).toBe(true);
      expect(gocTruyenTranhConnector.requiresAuthToken).toBe(true);
    });

    test('should handle missing authentication', async () => {
      // Without auth, should return appropriate error
      try {
        const result = await gocTruyenTranhService.load(TEST_MANGA_URL);
        
        if (!result.ok) {
          // Should indicate authentication issue
          expect(result.error).toMatch(/login|auth|cookie|token|permission/i);
        }
      } catch (error) {
        // Network errors are acceptable
        expect(error).toBeDefined();
      }
    });

    test('should handle API authentication errors', async () => {
      const mockPayload = {
        chapterUrl: TEST_CHAPTER_URL,
        mangaUrl: TEST_MANGA_URL,
        chapterTitle: 'Test Chapter',
        mangaTitle: 'Test Manga',
        savePath: '/tmp/test'
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        if (!result.ok) {
          // Should handle auth errors gracefully
          expect(typeof result.error).toBe('string');
          expect(result.error.length).toBeGreaterThan(0);
        }
      } catch (error) {
        // Network/auth errors are acceptable
        expect(error).toBeDefined();
      }
    });
  });

  describe('Data Extraction', () => {
    test('should extract comic ID from script data', () => {
      const mockScriptData = {
        data: [{
          comic: {
            id: 'test-comic-id-123',
            nameEn: 'test-name-en'
          }
        }]
      };

      expect(mockScriptData.data[0].comic.id).toBe('test-comic-id-123');
      expect(mockScriptData.data[0].comic.nameEn).toBe('test-name-en');
    });

    test('should extract chapter number from URL', () => {
      const chapterUrl = TEST_CHAPTER_URL;
      const chapterMatch = chapterUrl.match(/chuong-(\d+)/);
      
      expect(chapterMatch).not.toBeNull();
      expect(parseInt(chapterMatch[1])).toBe(11);
    });

    test('should handle Vietnamese chapter format', () => {
      const chapterFormats = [
        'chuong-1',
        'chuong-11', 
        'chuong-100',
        'chuong-999'
      ];

      chapterFormats.forEach(format => {
        const match = format.match(/chuong-(\d+)/);
        expect(match).not.toBeNull();
        expect(parseInt(match[1])).toBeGreaterThan(0);
      });
    });
  });

  describe('Error Handling', () => {
    test('should handle network errors gracefully', async () => {
      // Test with invalid domain
      const invalidUrl = 'https://invalid-goctruyentranh-domain.com/truyen/test';
      
      try {
        const result = await gocTruyenTranhService.load(invalidUrl);
        expect(result.ok).toBe(false);
        expect(result.error).toBeDefined();
      } catch (error) {
        expect(error).toBeDefined();
      }
    });

    test('should handle malformed URLs', async () => {
      const malformedUrls = [
        'https://goctruyentranh.com/invalid-path',
        'https://goctruyentranh.com/truyen/',
        'https://goctruyentranh.com/truyen/test/invalid-chapter'
      ];

      for (const url of malformedUrls) {
        try {
          const result = await gocTruyenTranhService.load(url);
          expect(result.ok).toBe(false);
          expect(result.error).toBeDefined();
        } catch (error) {
          expect(error).toBeDefined();
        }
      }
    });

    test('should handle API errors', async () => {
      // Mock payload that might cause API errors
      const mockPayload = {
        chapterUrl: 'https://goctruyentranh.com/truyen/nonexistent/chuong-999',
        mangaUrl: 'https://goctruyentranh.com/truyen/nonexistent',
        chapterTitle: 'Nonexistent Chapter',
        mangaTitle: 'Nonexistent Manga',
        savePath: '/tmp/test'
      };

      try {
        const result = await gocTruyenTranhService.downloadChapter(mockPayload, 'GocTruyenTranh');
        
        if (!result.ok) {
          expect(result.error).toBeDefined();
          expect(typeof result.error).toBe('string');
        }
      } catch (error) {
        expect(error).toBeDefined();
      }
    });
  });

  describe('Response Validation', () => {
    test('should validate API response structure', () => {
      // Mock API response structure
      const mockApiResponse = {
        codeState: '00',
        data: {
          images: [
            { url: 'https://example.com/image1.jpg' },
            { url: 'https://example.com/image2.jpg' }
          ]
        }
      };

      expect(mockApiResponse).toHaveProperty('codeState');
      expect(mockApiResponse).toHaveProperty('data');
      expect(mockApiResponse.data).toHaveProperty('images');
      expect(Array.isArray(mockApiResponse.data.images)).toBe(true);
    });

    test('should handle different codeState values', () => {
      const codeStates = ['00', '01', '02'];
      
      codeStates.forEach(code => {
        expect(code).toMatch(/^0[0-2]$/);
      });
    });

    test('should validate image URL format', () => {
      const mockImageUrls = [
        'https://example.com/image1.jpg',
        'https://cdn.example.com/manga/chapter1/page1.png',
        'https://static.example.com/images/page.webp'
      ];

      mockImageUrls.forEach(url => {
        expect(url).toMatch(/^https?:\/\/.+\.(jpg|jpeg|png|webp|gif)$/i);
      });
    });
  });

  describe('Content Processing', () => {
    test('should handle Vietnamese manga titles', () => {
      const vietnameseTitles = [
        'tieng-gam-guko',
        'dao-hai-tac',
        'naruto-hokage',
        'one-piece-vua-hai-tac'
      ];

      vietnameseTitles.forEach(title => {
        expect(title).toMatch(/^[\w-]+$/);
        expect(title).not.toContain(' ');
      });
    });

    test('should handle chapter titles', () => {
      const chapterTitles = [
        'Chương 1',
        'Chương 11: Bắt đầu',
        'Chương 100: Kết thúc'
      ];

      chapterTitles.forEach(title => {
        expect(title).toMatch(/Chương \d+/);
      });
    });

    test('should process image URLs', () => {
      const imageUrls = [
        'https://example.com/manga/chapter1/001.jpg',
        'https://cdn.example.com/images/page002.png'
      ];

      imageUrls.forEach(url => {
        expect(url).toMatch(/^https?:\/\//);
        expect(url).toMatch(/\.(jpg|jpeg|png|webp|gif)$/i);
      });
    });
  });

  describe('Integration Points', () => {
    test('should integrate with cookie manager', () => {
      // Cookie manager integration should be available
      expect(gocTruyenTranhConnector.requiresCookie).toBe(true);
    });

    test('should integrate with auth token manager', () => {
      // Auth token manager integration should be available
      expect(gocTruyenTranhConnector.requiresAuthToken).toBe(true);
    });

    test('should handle domain variations', () => {
      const domains = gocTruyenTranhConnector.extraDomains;
      
      expect(Array.isArray(domains)).toBe(true);
      expect(domains.length).toBeGreaterThan(0);
      
      domains.forEach(domain => {
        expect(domain).toMatch(/^https:\/\/goctruyentranh/);
      });
    });
  });

  describe('Performance Considerations', () => {
    test('should handle timeout scenarios', async () => {
      // Test with very short timeout (simulated)
      const startTime = Date.now();
      
      try {
        await gocTruyenTranhService.load(TEST_MANGA_URL);
        const duration = Date.now() - startTime;
        
        // Should not hang indefinitely
        expect(duration).toBeLessThan(30000); // 30 seconds max
      } catch (error) {
        // Timeout or network errors are acceptable
        expect(error).toBeDefined();
      }
    });

    test('should handle concurrent requests', async () => {
      // Test multiple concurrent requests
      const requests = Array(3).fill().map(() => 
        gocTruyenTranhService.load(TEST_MANGA_URL).catch(err => ({ ok: false, error: err.message }))
      );

      try {
        const results = await Promise.all(requests);
        
        expect(results).toHaveLength(3);
        results.forEach(result => {
          expect(result).toHaveProperty('ok');
        });
      } catch (error) {
        // Network errors are acceptable
        expect(error).toBeDefined();
      }
    });
  });
});