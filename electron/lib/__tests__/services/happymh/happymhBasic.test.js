/**
 * Basic HappyMH connector wiring tests (no network / no Electron).
 */
const happymh = require('../../../connectors/happymh');
const connectors = require('../../../connectors');
const { getImageRefererForUrl, isHappymhImageCdnHost } = require('../../../utils/connector/connectorReferer');
const { extractMangaCode, parseChapterIds } = require('../../../utils/connector/happymhDecoder');

describe('happymh connector basics', () => {
  test('registers in connector registry', () => {
    expect(connectors.get('happymh')).toBeTruthy();
    expect(connectors.get('happymh').id).toBe('happymh');
  });

  test('detects m.happymh.com manga URL', () => {
    expect(connectors.detectSiteIdFromUrl('https://m.happymh.com/manga/mofashidexinniang')).toBe(
      'happymh'
    );
  });

  test('exports expected connector surface', () => {
    expect(happymh.id).toBe('happymh');
    expect(happymh.label).toBe('HappyMH');
    expect(typeof happymh.load).toBe('function');
    expect(typeof happymh.downloadChapter).toBe('function');
    expect(happymh.icon).toContain('happymh');
  });

  test('CDN host + referer helpers', () => {
    expect(isHappymhImageCdnHost('ruicdn.happymh.com')).toBe(true);
    expect(isHappymhImageCdnHost('rr.happymh.com')).toBe(true);
    expect(getImageRefererForUrl('https://ruicdn.happymh.com/a/b.jpg')).toBe('https://m.happymh.com/');
  });

  test('URL helpers parse manga and chapter paths', () => {
    expect(extractMangaCode('https://m.happymh.com/manga/mofashidexinniang')).toBe('mofashidexinniang');
    expect(parseChapterIds('https://m.happymh.com/mangaread/mofashidexinniang/1798616')).toEqual({
      manga_code: 'mofashidexinniang',
      chapter_id: '1798616',
    });
  });
});
