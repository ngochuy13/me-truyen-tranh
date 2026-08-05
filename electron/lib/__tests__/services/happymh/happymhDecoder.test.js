/**
 * Unit tests for HappyMH scan decoder + URL/cookie helpers.
 */
const path = require('path');
const fs = require('fs');
const {
  decodeScans,
  generateGaTimestamp,
  buildGaCookieValue,
  extractMangaCode,
  parseChapterIds,
  parseScanPages,
} = require('../../../utils/connector/happymhDecoder');

const fixture_path = path.join(__dirname, 'fixtures', 'reading-ch1.json');
const fixture = JSON.parse(fs.readFileSync(fixture_path, 'utf8'));

describe('happymhDecoder', () => {
  describe('generateGaTimestamp', () => {
    test('builds 13-digit timestamp from seconds + checksum table', () => {
      // 2026-07-20T02:00:00Z → 1784512800
      jest.spyOn(Date, 'now').mockReturnValue(1784512800 * 1000);
      // last 3 digits 8,0,0 → table[8]+table[0]+table[0] = 114+335+335 = 784
      expect(generateGaTimestamp()).toBe(1784512800784);
      Date.now.mockRestore();
    });
  });

  describe('buildGaCookieValue', () => {
    test('matches site cookie format', () => {
      expect(buildGaCookieValue(1784512800784)).toBe(
        'GS2.1.s1784512800784$o9$g1$t1784512900783$j43$l0$h0'
      );
    });
  });

  describe('extractMangaCode', () => {
    test('extracts code from manga URL', () => {
      expect(extractMangaCode('https://m.happymh.com/manga/mofashidexinniang')).toBe(
        'mofashidexinniang'
      );
    });

    test('extracts code from mangaread URL', () => {
      expect(extractMangaCode('https://m.happymh.com/mangaread/mofashidexinniang/1798616')).toBe(
        'mofashidexinniang'
      );
    });
  });

  describe('parseChapterIds', () => {
    test('parses mangaread URL', () => {
      expect(parseChapterIds('https://m.happymh.com/mangaread/mofashidexinniang/1798616')).toEqual({
        manga_code: 'mofashidexinniang',
        chapter_id: '1798616',
      });
    });
  });

  describe('decodeScans + parseScanPages', () => {
    test('decrypts fixture chapter scans into ordered image URLs', () => {
      const decoded_json = decodeScans(fixture.scans);
      const pages = parseScanPages(decoded_json);
      expect(pages).toHaveLength(fixture.pageCount);
      expect(pages[0].imageUrl).toBe(fixture.firstUrl);
      expect(pages[pages.length - 1].imageUrl).toBe(fixture.lastUrl);
      expect(pages[0].ext).toBe('jpg');
    });
  });
});
