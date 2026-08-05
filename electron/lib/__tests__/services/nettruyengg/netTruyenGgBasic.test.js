/**
 * Basic tests for NetTruyenGgService
 */
const { describe, it, expect } = require('@jest/globals');
const netTruyenGgService = require('../../../services/netTruyenGgService');
const connectors = require('../../../connectors');

describe('NetTruyenGgService Basic', () => {
  it('exports constants', () => {
    expect(netTruyenGgService.DOMAIN).toBe('https://nettruyen.gg/');
    expect(netTruyenGgService.LABEL).toBe('NetTruyenGG');
  });

  it('extracts slug from manga URL', () => {
    expect(
      netTruyenGgService.extractSlug(
        'https://nettruyen.gg/truyen-tranh/kyou-kara-ore-wa-cap-bai-trung',
      ),
    ).toBe('kyou-kara-ore-wa-cap-bai-trung');
  });

  it('extracts slug from chapter URL', () => {
    expect(
      netTruyenGgService.extractSlug(
        'https://nettruyen.gg/truyen-tranh/kyou-kara-ore-wa-cap-bai-trung/chuong-368',
      ),
    ).toBe('kyou-kara-ore-wa-cap-bai-trung');
  });
});

describe('NetTruyenGG connector registry', () => {
  it('is registered', () => {
    const connector = connectors.get('nettruyengg');
    expect(connector).toBeTruthy();
    expect(connector.label).toBe('NetTruyenGG');
  });

  it('detects site from URL', () => {
    expect(
      connectors.detectSiteIdFromUrl(
        'https://nettruyen.gg/truyen-tranh/kyou-kara-ore-wa-cap-bai-trung',
      ),
    ).toBe('nettruyengg');
  });
});

describe('NetTruyenGgService Integration', () => {
  jest.setTimeout(30000);

  it('loads manga from live URL', async () => {
    const result = await netTruyenGgService.load(
      'https://nettruyen.gg/truyen-tranh/kyou-kara-ore-wa-cap-bai-trung',
    );
    expect(result.ok).toBe(true);
    expect(result.manga.title).toMatch(/Kyou Kara Ore Wa/i);
    expect(result.manga.siteId).toBe('nettruyengg');
    expect(result.chapters.length).toBeGreaterThan(100);
    expect(result.chapters[0].url).toMatch(/\/chuong-/);
  });
});
