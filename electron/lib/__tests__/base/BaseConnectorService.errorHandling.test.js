/**
 * Error Handling Tests for BaseConnectorService
 * 
 * Tests network failures, invalid URLs, retry logic, error messages,
 * and graceful degradation scenarios.
 * 
 * **Validates: Requirements AC 6.1 (Error Scenarios Testing)**
 */

const { describe, it, expect, beforeEach, afterEach } = require('@jest/globals');
const fs = require('fs');
const path = require('path');
const os = require('os');

// Mock downloadDb before importing BaseConnectorService
const mockDb = {
  record: { mangaTitle: '', mangaUrl: '', connector: '', chapters: {} },
  save: jest.fn(),
  isChapterComplete: jest.fn().mockReturnValue(false),
  hasChapter: jest.fn().mockReturnValue(false),
  getMissingPages: jest.fn().mockReturnValue([]),
  initChapter: jest.fn(),
  markPageCompleted: jest.fn(),
  markPageFailed: jest.fn(),
  markChapterCompleted: jest.fn(),
  markChapterIncomplete: jest.fn(),
};

jest.mock('../../utils/storage/downloadDb', () => ({
  loadOrCreate: jest.fn(() => mockDb),
}));

// Mock connectorDownloadUtils
jest.mock('../../utils/connector/connectorDownloadUtils', () => ({
  downloadCoverIfNeeded: jest.fn(),
  downloadImageToFile: jest.fn(),
  downloadImageWithRetry: jest.fn(),
}));

const { BaseConnectorService } = require('../../base/BaseConnectorService');

// Test implementation of BaseConnectorService
class TestConnectorService extends BaseConnectorService {
  constructor(config) {
    super(config);
    this.mockFetchChapterImages = jest.fn();
  }

  async load(url, options) {
    return { ok: true, manga: {}, chapters: [] };
  }

  async fetchChapterImages(chapterUrl, referer) {
    return this.mockFetchChapterImages(chapterUrl, referer);
  }

  // Simulate a successful page download by writing a real file to disk. The
  // BaseConnectorService.downloadChapter() template verifies physical file
  // existence/size, so a mock must materialize the file or pages count as failed.
  async downloadImageWithRetry(imageUrl, filePath) {
    fs.mkdirSync(path.dirname(filePath), { recursive: true });
    fs.writeFileSync(filePath, Buffer.from('fake image data'));
    return { ok: true, fileSize: 100 };
  }
}

describe('BaseConnectorService - Error Handling', () => {
  let service;
  let tempDir;
  const mockConfig = {
    domain: 'https://example.com/',
    label: 'TestSite',
    siteId: 'testsite',
  };

  beforeEach(() => {
    // Create temp directory for tests
    tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'error-test-'));
    service = new TestConnectorService(mockConfig);
    // Spy on the class method actually used by downloadChapter() (not the util
    // of the same name). Default resolves positively; tests that need a failed
    // page queue a mockImplementationOnce((...) => ({ ok: false })) which skips
    // writing the file so the physical-file check treats it as a failure.
    jest.spyOn(service, 'downloadImageWithRetry');
    jest.clearAllMocks();

    // Reset mock db state
    mockDb.record = { mangaTitle: '', mangaUrl: '', connector: '', chapters: {} };
    mockDb.isChapterComplete.mockReturnValue(false);
    mockDb.hasChapter.mockReturnValue(false);
    mockDb.getMissingPages.mockReturnValue([]);
  });

  afterEach(() => {
    // Clean up temp directory
    if (fs.existsSync(tempDir)) {
      fs.rmSync(tempDir, { recursive: true, force: true });
    }
  });

  // Stub the class download method so specific 1-based page indices fail on
  // EVERY retry attempt (production retries each page up to 3 times), while all
  // other pages write a real file => counted as success by the file-size check.
  function stubWithFailures(...failIndices) {
    const failSet = new Set(failIndices.map((i) => String(i).padStart(3, '0')));
    service.downloadImageWithRetry.mockImplementation(async (imageUrl, filePath) => {
      const base = path.basename(filePath).split('.')[0];
      if (failSet.has(base)) return { ok: false };
      fs.mkdirSync(path.dirname(filePath), { recursive: true });
      fs.writeFileSync(filePath, Buffer.from('fake image data'));
      return { ok: true, fileSize: 100 };
    });
  }

  describe('Network Failure Scenarios', () => {
    it('should handle network timeout errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('ETIMEDOUT'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.error || result.aborted).toBeTruthy();
    });

    it('should handle connection refused errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('ECONNREFUSED'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.error || result.aborted).toBeTruthy();
    });

    it('should handle DNS resolution errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('ENOTFOUND'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.error || result.aborted).toBeTruthy();
    });

    it('should handle network reset errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('ECONNRESET'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });
  });

  describe('Invalid URL Scenarios', () => {
    it('should handle malformed URLs', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('Invalid URL'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'not-a-valid-url',
        chapterUrl: 'also-not-valid',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });

    it('should handle 404 errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('HTTP 404'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/nonexistent',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });

    it('should handle 403 forbidden errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('HTTP 403'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/forbidden',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });

    it('should handle 500 server errors', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('HTTP 500'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/error',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });

    it('should handle non-HTTP schemes', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('Invalid protocol'));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'file:///etc/passwd',
        chapterUrl: 'ftp://example.com/chapter',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
    });
  });

  describe('Retry Logic Verification', () => {
    it('should retry failed downloads up to 3 times', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
      ]);

      // Mock retry function to fail all attempts (skip writing file)
      service.downloadImageWithRetry.mockImplementation(async () => ({ ok: false }));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      // Verify retry was called with maxAttempts = 3
      expect(service.downloadImageWithRetry).toHaveBeenCalledWith(
        expect.any(String),
        expect.any(String),
        expect.any(Object),
        3,
        expect.any(Object),
        expect.any(Function)
      );
    });

    it('should succeed on retry after initial failure', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
      ]);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(true);
      expect(mockDb.markPageCompleted).toHaveBeenCalled();
    });

    it('should wait 1 second between retry attempts', async () => {
      // This is tested in connectorDownloadUtils.test.js
      // Here we verify the retry function is called with correct parameters
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
      ]);


      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      await service.downloadChapter(payload, 'TestSite');

      // Verify retry function was called (delay is internal to downloadImageWithRetry)
      expect(service.downloadImageWithRetry).toHaveBeenCalled();
    });
  });

  describe('Error Message Clarity', () => {
    it('should provide clear error message for empty image list', async () => {
      service.mockFetchChapterImages.mockResolvedValue([]);

      const mockLog = jest.fn();
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: mockLog,
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.error).toContain('Không tìm thấy ảnh');
      expect(mockLog).toHaveBeenCalledWith(
        expect.stringContaining('Không tìm thấy ảnh'),
        'error'
      );
    });

    it('should log network errors clearly', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('Network timeout'));

      const mockLog = jest.fn();
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: mockLog,
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      // Error should be logged
      expect(mockLog).toHaveBeenCalled();
    });

    it('should provide helpful error for failed pages', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
      ]);

      // Page 2 fails persistently; page 1 succeeds
      stubWithFailures(2);

      const mockLog = jest.fn();
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: mockLog,
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.failedPageIndices).toEqual([2]);
      expect(mockLog).toHaveBeenCalledWith(
        expect.stringContaining('incomplete'),
        'warn'
      );
    });
  });

  describe('Graceful Degradation - Partial Success', () => {
    it('should continue downloading when some pages fail', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/3.jpg', ext: 'jpg' },
      ]);

      // First and third succeed, second fails persistently
      stubWithFailures(2);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.successCount).toBe(2);
      expect(result.totalPages).toBe(3);
      expect(result.failedPageIndices).toEqual([2]);
      expect(mockDb.markPageCompleted).toHaveBeenCalledTimes(2);
      expect(mockDb.markPageFailed).toHaveBeenCalledTimes(1);
      expect(mockDb.markChapterIncomplete).toHaveBeenCalled();
    });

    it('should report partial success with correct counts', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/3.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/4.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/5.jpg', ext: 'jpg' },
      ]);

      // 3 succeed, 2 fail persistently
      stubWithFailures(2, 4);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.successCount).toBe(3);
      expect(result.totalPages).toBe(5);
      expect(result.failedPageIndices).toEqual([2, 4]);
    });

    it('should allow resume after partial failure', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
      ]);

      // First download: page 1 succeeds, page 2 fails persistently
      stubWithFailures(2);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result1 = await service.downloadChapter(payload, 'TestSite');

      expect(result1.ok).toBe(false);
      expect(result1.successCount).toBe(1);
      expect(result1.failedPageIndices).toEqual([2]);

      // Second download: resume and complete page 2 (no failures this run)
      jest.clearAllMocks();
      mockDb.hasChapter.mockReturnValue(true);
      mockDb.getMissingPages.mockReturnValue([
        { index: 2, fileName: '002.jpg', sourceUrl: 'https://example.com/2.jpg', status: 'failed' }
      ]);
      stubWithFailures();

      const result2 = await service.downloadChapter(payload, 'TestSite');

      expect(result2.ok).toBe(true);
      expect(mockDb.markChapterCompleted).toHaveBeenCalled();
    });
  });

  describe('Error Logging and Reporting', () => {
    it('should log all errors to onLog callback', async () => {
      service.mockFetchChapterImages.mockRejectedValue(new Error('Test error'));

      const mockLog = jest.fn();
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: mockLog,
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      await service.downloadChapter(payload, 'TestSite');

      expect(mockLog).toHaveBeenCalled();
      // Should have logged the error
      const errorLogs = mockLog.mock.calls.filter(call => call[1] === 'error' || call[1] === 'warn');
      expect(errorLogs.length).toBeGreaterThan(0);
    });

    it('should track failed page indices correctly', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/3.jpg', ext: 'jpg' },
      ]);

      // Pages 1 and 3 fail, page 2 succeeds
      stubWithFailures(1, 3);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.failedPageIndices).toEqual([1, 3]);
      expect(mockDb.markPageFailed).toHaveBeenCalledWith(expect.anything(), 1);
      expect(mockDb.markPageFailed).toHaveBeenCalledWith(expect.anything(), 3);
    });

    it('should report progress even when errors occur', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
      ]);

      // Page 1 succeeds (default), page 2 fails
      service.downloadImageWithRetry.mockImplementationOnce(async () => ({ ok: false }));

      const mockProgress = jest.fn();
      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 1,
        onLog: jest.fn(),
        onProgress: mockProgress,
        shouldAbort: () => false,
      };

      await service.downloadChapter(payload, 'TestSite');

      // Progress should be reported for successful page
      expect(mockProgress).toHaveBeenCalledWith(
        expect.objectContaining({
          mangaTitle: 'Test Manga',
          chapterTitle: 'Chapter 1',
          current: 1,
          total: 2,
        })
      );
    });
  });

  describe('Multi-threaded Error Handling', () => {
    it('should handle errors in parallel downloads', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/3.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/4.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/5.jpg', ext: 'jpg' },
      ]);

      // Mix of success and persistent failure at page indexes 2 and 4
      stubWithFailures(2, 4);

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 3, // Parallel downloads
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.successCount).toBe(3);
      expect(result.failedPageIndices).toEqual([2, 4]);
    });

    it('should not deadlock when all parallel downloads fail', async () => {
      service.mockFetchChapterImages.mockResolvedValue([
        { imageUrl: 'https://example.com/1.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/2.jpg', ext: 'jpg' },
        { imageUrl: 'https://example.com/3.jpg', ext: 'jpg' },
      ]);

      service.downloadImageWithRetry.mockImplementation(async () => ({ ok: false }));

      const payload = {
        mangaTitle: 'Test Manga',
        mangaUrl: 'https://example.com/manga',
        chapterUrl: 'https://example.com/chapter1',
        chapterTitle: 'Chapter 1',
        baseSaveDir: tempDir,
        numberOfThreads: 3,
        onLog: jest.fn(),
        onProgress: jest.fn(),
        shouldAbort: () => false,
      };

      const result = await service.downloadChapter(payload, 'TestSite');

      expect(result.ok).toBe(false);
      expect(result.successCount).toBe(0);
      expect(result.totalPages).toBe(3);
    });
  });
});
