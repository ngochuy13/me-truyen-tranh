/**
 * Basic tests for TruyenGiHotService
 */
const { describe, it, expect } = require('@jest/globals');
const truyenGiHotService = require('../../../services/truyenGiHotService');
const connectors = require('../../../connectors');

describe('TruyenGiHotService Basic', () => {
  describe('Module Exports', () => {
    it('should export DOMAIN constant', () => {
      expect(truyenGiHotService.DOMAIN).toBe('https://truyengihot.org/');
    });

    it('should export LABEL constant', () => {
      expect(truyenGiHotService.LABEL).toBe('TruyenGiHot');
    });

    it('should export load function', () => {
      expect(typeof truyenGiHotService.load).toBe('function');
    });

    it('should export downloadChapter function', () => {
      expect(typeof truyenGiHotService.downloadChapter).toBe('function');
    });
  });

  describe('extractSlug', () => {
    it('should extract slug from manga URL', () => {
      expect(truyenGiHotService.extractSlug('https://truyengihot.org/truyen/usogui')).toBe('usogui');
    });

    it('should extract slug from manga URL with trailing slash', () => {
      expect(truyenGiHotService.extractSlug('https://truyengihot.org/truyen/usogui/')).toBe('usogui');
    });

    it('should extract slug from chapter URL', () => {
      expect(truyenGiHotService.extractSlug('https://truyengihot.org/doc/usogui/194')).toBe('usogui');
    });

    it('should return null for invalid URL', () => {
      expect(truyenGiHotService.extractSlug('https://example.com/foo')).toBeNull();
    });
  });

  describe('chapter URL helpers', () => {
    it('should detect chapter URL', () => {
      expect(truyenGiHotService.isChapterUrl('https://truyengihot.org/doc/usogui/194')).toBe(true);
    });

    it('should not treat manga URL as chapter URL', () => {
      expect(truyenGiHotService.isChapterUrl('https://truyengihot.org/truyen/usogui')).toBe(false);
    });

    it('should extract chapter number from chapter URL', () => {
      expect(truyenGiHotService.extractChapterNumber('https://truyengihot.org/doc/usogui/194')).toBe('194');
    });
  });
});

describe('TruyenGiHot connector registry', () => {
  it('should be registered in connector registry', () => {
    const connector = connectors.get('truyengihot');
    expect(connector).toBeTruthy();
    expect(connector.label).toBe('TruyenGiHot');
  });

  it('should detect site from truyengihot URL', () => {
    expect(connectors.detectSiteIdFromUrl('https://truyengihot.org/truyen/usogui')).toBe('truyengihot');
  });
});
