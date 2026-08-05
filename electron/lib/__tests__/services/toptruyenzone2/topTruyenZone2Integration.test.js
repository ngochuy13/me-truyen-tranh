const { describe, test, expect } = require('@jest/globals');
const { get, detectSiteIdFromUrl } = require('../../../connectors');
const toptruyenzone2Connector = require('../../../connectors/toptruyenzone2');

describe('TopTruyenZone2 Integration Tests', () => {
  describe('Connector Module Structure', () => {
    test('should have correct id', () => {
      expect(toptruyenzone2Connector.id).toBe('toptruyenzone2');
    });

    test('should have hostIncludes', () => {
      expect(toptruyenzone2Connector.hostIncludes).toEqual(['toptruyenzone']);
    });
  });

  describe('URL Detection', () => {
    test('should detect zone2 mirror URL', () => {
      const siteId = detectSiteIdFromUrl('https://www.toptruyenzone2.com/truyen-tranh/dai-quan-gia-la-ma-hoang/1');
      expect(siteId).toBe('toptruyenzone2');
    });

    test('should detect zone7 mirror URL', () => {
      const siteId = detectSiteIdFromUrl('https://www.toptruyenzone9.com/truyen-tranh/hoan-quan-hoi-quy-troc-phong-truy-nguyet/18649');
      expect(siteId).toBe('toptruyenzone2');
    });
  });
});
