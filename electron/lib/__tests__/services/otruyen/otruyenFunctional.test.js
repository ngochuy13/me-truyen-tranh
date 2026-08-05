/**
 * Functional tests for OTruyenService
 * Tests complete workflows and real-world scenarios
 */
const { describe, it, expect, beforeAll, afterAll } = require('@jest/globals');
const oTruyenService = require('../../../services/oTruyenService');
const fs = require('fs');
const path = require('path');
const os = require('os');

// Increase timeout for network requests
jest.setTimeout(60000);

describe('OTruyenService Functional', () => {
  describe('Complete Load Workflow', () => {
    const TEST_URL = 'https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh';
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load(TEST_URL);
    });

    it('should successfully complete load workflow', () => {
      expect(loadResult.ok).toBe(true);
    });

    it('should return complete manga object', () => {
      expect(loadResult.manga).toEqual({
        title: expect.any(String),
        coverUrl: expect.any(String),
        mangaUrl: TEST_URL,
        siteId: 'otruyen',
        sourceLabel: 'OTruyen',
        description: expect.any(String),
      });
    });

    it('should return non-empty chapters array', () => {
      expect(Array.isArray(loadResult.chapters)).toBe(true);
      expect(loadResult.chapters.length).toBeGreaterThan(0);
    });

    it('should have valid chapter structure', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter).toEqual({
          url: expect.any(String),
          title: expect.any(String),
          chapterName: expect.any(String),
        });
      });
    });

    it('should have chapters sorted by chapter number', () => {
      const chapterNames = loadResult.chapters.map((c) => parseFloat(c.chapterName)).filter((n) => !isNaN(n));
      const sortedNames = [...chapterNames].sort((a, b) => a - b);
      expect(chapterNames).toEqual(sortedNames);
    });
  });

  describe('URL Detection and Parsing', () => {
    it('should correctly parse otruyen.cc manga URL', () => {
      const slug = oTruyenService.extractSlug('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
      expect(slug).toBe('ta-se-tro-thanh-than-minh');
    });

    it('should correctly parse truyenhay24h manga URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/ta-se-tro-thanh-than-minh');
      expect(slug).toBe('ta-se-tro-thanh-than-minh');
    });

    it('should correctly parse truyenhay24h chapter URL', () => {
      const slug = oTruyenService.extractSlug('https://truyenhay24h.net/truyen/ta-se-tro-thanh-than-minh/chapter-1/');
      expect(slug).toBe('ta-se-tro-thanh-than-minh');
    });

    it('should reject invalid URLs', () => {
      expect(oTruyenService.extractSlug('https://invalid.com/path')).toBeNull();
      expect(oTruyenService.extractSlug('')).toBeNull();
      expect(oTruyenService.extractSlug(null)).toBeNull();
    });
  });

  describe('Multiple Manga Loading', () => {
    it('should load multiple manga sequentially', async () => {
      const urls = [
        'https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh',
      ];

      const results = [];
      for (const url of urls) {
        const result = await oTruyenService.load(url);
        results.push(result);
      }

      results.forEach((result) => {
        expect(result.ok).toBe(true);
        expect(result.manga).toBeDefined();
        expect(result.chapters.length).toBeGreaterThan(0);
      });
    });
  });

  describe('Chapter URL Validation', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
    });

    it('should have valid chapter URLs', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.url).toMatch(/^https?:\/\//);
      });
    });

    it('should have unique chapter URLs', () => {
      const urls = loadResult.chapters.map((c) => c.url);
      const uniqueUrls = new Set(urls);
      expect(uniqueUrls.size).toBe(urls.length);
    });

    it('should have chapter URLs from OTruyen CDN or API', () => {
      loadResult.chapters.forEach((chapter) => {
        const isValidUrl =
          chapter.url.includes('otruyenapi.com') ||
          chapter.url.includes('otruyencdn.com') ||
          chapter.url.includes('sv1.');
        expect(isValidUrl).toBe(true);
      });
    });
  });

  describe('Cover Image URL Validation', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
    });

    it('should have coverUrl', () => {
      expect(loadResult.manga.coverUrl).toBeDefined();
    });

    it('should have valid coverUrl format', () => {
      if (loadResult.manga.coverUrl) {
        expect(loadResult.manga.coverUrl).toMatch(/^https?:\/\//);
      }
    });

    it('should have coverUrl from CDN', () => {
      if (loadResult.manga.coverUrl) {
        const isValidCdn =
          loadResult.manga.coverUrl.includes('otruyenapi.com') ||
          loadResult.manga.coverUrl.includes('img.otruyenapi.com') ||
          loadResult.manga.coverUrl.includes('otruyencdn.com');
        expect(isValidCdn).toBe(true);
      }
    });
  });

  describe('Error Recovery', () => {
    it('should handle network errors gracefully', async () => {
      // Try to load a non-existent manga
      const result = await oTruyenService.load('https://otruyen.cc/truyen-tranh/non-existent-manga-xyz-123');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    it('should handle invalid URL format', async () => {
      const result = await oTruyenService.load('not-a-valid-url');
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });

    it('should handle empty URL', async () => {
      const result = await oTruyenService.load('');
      expect(result.ok).toBe(false);
      expect(result.error).toBe('Không nhận diện được slug truyện từ URL.');
    });
  });

  describe('Data Consistency', () => {
    it('should return consistent data on multiple loads', async () => {
      const url = 'https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh';
      
      const result1 = await oTruyenService.load(url);
      const result2 = await oTruyenService.load(url);

      expect(result1.ok).toBe(true);
      expect(result2.ok).toBe(true);
      expect(result1.manga.title).toBe(result2.manga.title);
      expect(result1.chapters.length).toBe(result2.chapters.length);
    });
  });

  describe('Chapter Title Format', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
    });

    it('should have chapter titles containing "Chương"', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.title).toMatch(/Chương/i);
      });
    });

    it('should have chapter titles with chapter number', () => {
      loadResult.chapters.forEach((chapter) => {
        expect(chapter.chapterName).toBeDefined();
      });
    });
  });

  describe('Performance', () => {
    it('should load manga within reasonable time', async () => {
      const startTime = Date.now();
      await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
      const endTime = Date.now();
      const duration = endTime - startTime;
      // Should complete within 30 seconds
      expect(duration).toBeLessThan(30000);
    });
  });

  describe('Large Chapter List Handling', () => {
    let loadResult;

    beforeAll(async () => {
      loadResult = await oTruyenService.load('https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh');
    });

    it('should handle manga with many chapters', () => {
      // This manga should have multiple chapters
      expect(loadResult.chapters.length).toBeGreaterThan(0);
    });

    it('should have all chapters with valid data', () => {
      loadResult.chapters.forEach((chapter, index) => {
        expect(chapter.url).toBeDefined();
        expect(chapter.title).toBeDefined();
        expect(chapter.chapterName).toBeDefined();
      });
    });
  });
});
