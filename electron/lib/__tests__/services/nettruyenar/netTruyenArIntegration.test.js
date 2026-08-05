/**
 * NetTruyenAR — registry, URL detection, referer helpers.
 */
const { describe, test, expect } = require('@jest/globals');

const { get, listConnectors, detectSiteIdFromUrl } = require('../../../connectors');
const netTruyenArConnector = require('../../../connectors/netTruyenAr');
const {
  getImageRefererForUrl,
  NETTRUYENAR_IMAGE_REFERER,
  isNetTruyenArImageCdnHost,
  isNetTruyenVietImageCdnHost,
} = require('../../../utils/connector/connectorReferer');

describe('NetTruyenAR integration', () => {
  describe('connector module', () => {
    test('exports expected metadata', () => {
      expect(netTruyenArConnector.id).toBe('nettruyenar');
      expect(netTruyenArConnector.label).toBe('NetTruyenAR');
      expect(netTruyenArConnector.domain).toContain('nettruyenar');
      expect(typeof netTruyenArConnector.load).toBe('function');
      expect(typeof netTruyenArConnector.downloadChapter).toBe('function');
      expect(netTruyenArConnector.supportsApiFetch).toBe(false);
    });
  });

  describe('registry', () => {
    test('get(nettruyenar) returns connector', () => {
      const c = get('nettruyenar');
      expect(c).not.toBeNull();
      expect(c.id).toBe('nettruyenar');
    });

    test('listConnectors includes nettruyenar', () => {
      expect(listConnectors().some((x) => x.id === 'nettruyenar')).toBe(true);
    });
  });

  describe('detectSiteIdFromUrl', () => {
    test('detects nettruyenar.com manga URL', () => {
      expect(
        detectSiteIdFromUrl(
          'https://nettruyenar.com/truyen-tranh/tu-tren-troi-xuong-khong-phai-tien-32284'
        )
      ).toBe('nettruyenar');
    });

    test('detects chapter URL', () => {
      expect(
        detectSiteIdFromUrl(
          'https://nettruyenar.com/truyen-tranh/foo/chapter-1/2'
        )
      ).toBe('nettruyenar');
    });

    test('does not hijack unrelated hosts', () => {
      expect(detectSiteIdFromUrl('https://example.com/')).not.toBe('nettruyenar');
    });
  });

  describe('image referer', () => {
    test('cdn4.cloud-zzz.com uses NetTruyenAR referer', () => {
      expect(getImageRefererForUrl('https://cdn4.cloud-zzz.com/nettruyen/x/0.jpg')).toBe(
        NETTRUYENAR_IMAGE_REFERER
      );
    });

    test('isNetTruyenArImageCdnHost matches cloud-zzz', () => {
      expect(isNetTruyenArImageCdnHost('cdn4.cloud-zzz.com')).toBe(true);
    });

    test('cdn3.cloud-ccc.com uses NetTruyenAR referer', () => {
      expect(getImageRefererForUrl('https://cdn3.cloud-ccc.com/nettruyen/x/0.jpg')).toBe(
        NETTRUYENAR_IMAGE_REFERER
      );
    });

    test('nettruyenar host is not classified as NetTruyenViet CDN', () => {
      expect(isNetTruyenArImageCdnHost('st.nettruyenar.com')).toBe(true);
      expect(isNetTruyenVietImageCdnHost('st.nettruyenar.com')).toBe(false);
    });
  });
});
