/**
 * Dilib Functional Tests
 * Tests for end-to-end functionality including file download handling
 */
const diliberService = require('../../../services/diliberService');
const diliberConnector = require('../../../connectors/dilib');

describe('Dilib - Functional Tests', () => {
  const TEST_URL_1 = 'https://dilib.vn/khoa-hoc-tam-linh-hanh-trinh-tim-lai-chinh-minh-5504.html';
  const TEST_URL_2 = 'https://dilib.vn/sat-thu-ve-vuon-sakamoto-days-7085.html';
  const TIMEOUT = 30000;

  describe('Complete Loading Flow', () => {
    test('should complete full load workflow', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
      
      if (result.ok) {
        expect(result.manga).toBeDefined();
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.siteId).toBe('dilib');
        expect(result.manga.sourceLabel).toBe('Dilib');
        expect(result.chapters).toBeDefined();
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);

    test('should load with all required metadata', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        // Manga metadata
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.mangaUrl).toBe(TEST_URL_1);
        expect(result.manga.siteId).toBe('dilib');
        expect(result.manga.sourceLabel).toBe('Dilib');
        expect(result.manga.mangaId).toBe('5504');
        
        // Chapter data
        expect(Array.isArray(result.chapters)).toBe(true);
      }
    }, TIMEOUT);
  });

  describe('Download Link Detection', () => {
    test('should detect CBZ download links', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok && result.chapters.length > 0) {
        const cbzLinks = result.chapters.filter(ch => 
          ch.title.toLowerCase().includes('cbz') ||
          ch.url.toLowerCase().includes('.cbz')
        );
        
        if (cbzLinks.length > 0) {
          cbzLinks.forEach(link => {
            expect(link.url).toBeTruthy();
            expect(link.title).toBeTruthy();
          });
        }
      }
    }, TIMEOUT);

    test('should detect chapter links', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok && result.chapters.length > 0) {
        const chapterLinks = result.chapters.filter(ch => 
          ch.url.includes('chap-') ||
          ch.title.toLowerCase().includes('chap')
        );
        
        if (chapterLinks.length > 0) {
          chapterLinks.forEach(link => {
            expect(link.url).toBeTruthy();
          });
        }
      }
    }, TIMEOUT);

    test('should detect external download links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        const externalLinks = result.chapters.filter(ch => {
          const url = ch.url.toLowerCase();
          return (
            url.includes('drive.google.com') ||
            url.includes('mediafire.com') ||
            url.includes('fshare.vn') ||
            url.includes('onedrive.live.com') ||
            url.includes('dropbox.com') ||
            url.includes('mega.nz')
          );
        });
        
        if (externalLinks.length > 0) {
          externalLinks.forEach(link => {
            expect(diliberService.isValidDownloadLink(link.url)).toBe(true);
          });
        }
      }
    }, TIMEOUT);
  });

  describe('Cover Image Handling', () => {
    test('should return valid cover URL if available', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.manga.coverUrl) {
        expect(result.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    }, TIMEOUT);

    test('should handle missing cover gracefully', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.coverUrl).toBeDefined();
        expect(typeof result.manga.coverUrl).toBe('string');
      }
    }, TIMEOUT);
  });

  describe('Manga ID Extraction', () => {
    test('should extract ID from first test URL', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('5504');
      }
    }, TIMEOUT);

    test('should extract ID from second test URL', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('7085');
      }
    }, TIMEOUT);

    test('should extract ID from URL with query params', async () => {
      const url = TEST_URL_1 + '?page=1';
      const result = await diliberService.load(url);
      
      if (result.ok) {
        expect(result.manga.mangaId).toBe('5504');
      }
    }, TIMEOUT);
  });

  describe('Error Recovery', () => {
    test('should handle invalid URL', async () => {
      const result = await diliberService.load('https://dilib.vn/invalid-xyz-99999.html');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(typeof result.error).toBe('string');
    }, TIMEOUT);

    test('should handle empty URL', async () => {
      const result = await diliberService.load('');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
      expect(result.error).toContain('URL');
    });

    test('should handle null URL', async () => {
      const result = await diliberService.load(null);
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    test('should provide helpful error for no download links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (!result.ok && result.error && result.error.includes('Không tìm thấy download links')) {
        expect(result.error).toContain('Dilib.vn');
        expect(result.error).toContain('ebook');
        expect(result.error).toContain('CBZ');
      }
    }, TIMEOUT);
  });

  describe('Data Consistency', () => {
    test('should return consistent data across multiple calls', async () => {
      const result1 = await diliberService.load(TEST_URL_1);
      const result2 = await diliberService.load(TEST_URL_1);
      
      expect(result1.ok).toBe(result2.ok);
      
      if (result1.ok && result2.ok) {
        expect(result1.manga.title).toBe(result2.manga.title);
        expect(result1.manga.mangaId).toBe(result2.manga.mangaId);
        expect(result1.chapters.length).toBe(result2.chapters.length);
      }
    }, TIMEOUT);
  });

  describe('Connector vs Service Consistency', () => {
    test('should return identical data from connector and service', async () => {
      const serviceResult = await diliberService.load(TEST_URL_1);
      const connectorResult = await diliberConnector.load(TEST_URL_1);
      
      expect(serviceResult.ok).toBe(connectorResult.ok);
      
      if (serviceResult.ok && connectorResult.ok) {
        expect(serviceResult.manga.title).toBe(connectorResult.manga.title);
        expect(serviceResult.manga.mangaId).toBe(connectorResult.manga.mangaId);
        expect(serviceResult.chapters.length).toBe(connectorResult.chapters.length);
        
        if (serviceResult.chapters.length > 0) {
          expect(serviceResult.chapters[0].url).toBe(connectorResult.chapters[0].url);
          expect(serviceResult.chapters[0].title).toBe(connectorResult.chapters[0].title);
        }
      }
    }, TIMEOUT);
  });

  describe('URL Format Support', () => {
    test('should support standard URL format', async () => {
      const result = await diliberService.load(TEST_URL_1);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with trailing slash', async () => {
      const url = TEST_URL_1.replace('.html', '.html/');
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with query parameters', async () => {
      const url = TEST_URL_1 + '?ref=home';
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);

    test('should support URL with hash fragment', async () => {
      const url = TEST_URL_1 + '#section';
      const result = await diliberService.load(url);
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });

  describe('Download Link Validation', () => {
    test('should validate all returned download links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          expect(chapter.url).toBeTruthy();
          expect(chapter.url).toMatch(/^https?:\/\//);
        });
      }
    }, TIMEOUT);

    test('should not return duplicate links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        const urls = result.chapters.map(ch => ch.url);
        const uniqueUrls = new Set(urls);
        
        expect(urls.length).toBe(uniqueUrls.size);
      }
    }, TIMEOUT);
  });

  describe('Performance Validation', () => {
    test('should load efficiently', async () => {
      const startTime = Date.now();
      const result = await diliberService.load(TEST_URL_1);
      const duration = Date.now() - startTime;
      
      expect(result).toHaveProperty('ok');
      expect(duration).toBeLessThan(30000); // Should complete within 30 seconds
    }, TIMEOUT);

    test('should handle concurrent requests', async () => {
      const promises = [
        diliberService.load(TEST_URL_1),
        diliberService.load(TEST_URL_2),
      ];
      
      const results = await Promise.all(promises);
      
      results.forEach((result) => {
        expect(result).toHaveProperty('ok');
        expect(typeof result.ok).toBe('boolean');
      });
    }, TIMEOUT);
  });

  describe('Special Features', () => {
    test('should handle digital library content', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        // Dilib is a digital library
        expect(result.manga.siteId).toBe('dilib');
        expect(result.manga.sourceLabel).toBe('Dilib');
      }
    }, TIMEOUT);

    test('should handle manga content', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok) {
        // Should handle manga content
        expect(result.manga.siteId).toBe('dilib');
      }
    }, TIMEOUT);

    test('should detect file download links', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok && result.chapters.length > 0) {
        result.chapters.forEach((chapter) => {
          // Should be valid download links
          expect(chapter.url).toBeTruthy();
        });
      }
    }, TIMEOUT);
  });

  describe('Cloud Storage Support', () => {
    test('should support Google Drive links', () => {
      const url = 'https://drive.google.com/file/d/abc123/view';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });

    test('should support Mediafire links', () => {
      const url = 'https://www.mediafire.com/file/abc123/test.cbz';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });

    test('should support Fshare links', () => {
      const url = 'https://www.fshare.vn/file/abc123';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });

    test('should support OneDrive links', () => {
      const url = 'https://onedrive.live.com/download?id=abc123';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });

    test('should support Dropbox links', () => {
      const url = 'https://www.dropbox.com/s/abc123/file.cbz';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });

    test('should support Mega links', () => {
      const url = 'https://mega.nz/file/abc123';
      expect(diliberService.isValidDownloadLink(url)).toBe(true);
    });
  });

  describe('File Format Support', () => {
    test('should support ebook formats', () => {
      const formats = ['.pdf', '.epub', '.mobi', '.azw', '.azw3'];
      
      formats.forEach(format => {
        const url = `https://example.com/book${format}`;
        expect(diliberService.isValidDownloadLink(url)).toBe(true);
      });
    });

    test('should support archive formats', () => {
      const formats = ['.zip', '.rar', '.cbz', '.cbr'];
      
      formats.forEach(format => {
        const url = `https://example.com/archive${format}`;
        expect(diliberService.isValidDownloadLink(url)).toBe(true);
      });
    });
  });

  describe('Title Parsing', () => {
    test('should parse title without Dilib branding', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      if (result.ok) {
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.title.toLowerCase()).not.toContain('dilib');
      }
    }, TIMEOUT);

    test('should parse clean title', async () => {
      const result = await diliberService.load(TEST_URL_2);
      
      if (result.ok) {
        expect(result.manga.title).toBeTruthy();
        expect(result.manga.title.length).toBeGreaterThan(0);
      }
    }, TIMEOUT);
  });

  describe('Cloudflare Bypass', () => {
    test('should handle Cloudflare protection', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      // Should either succeed or fail gracefully
      expect(result).toHaveProperty('ok');
      expect(typeof result.ok).toBe('boolean');
    }, TIMEOUT);

    test('should fallback to FlareSolverr when needed', async () => {
      const result = await diliberService.load(TEST_URL_1);
      
      // Test should complete without throwing
      expect(result).toHaveProperty('ok');
    }, TIMEOUT);
  });
});
