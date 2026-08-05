/**
 * Unit tests for Comix API crypto helpers.
 * Token/decrypt must match the site's secure.js Io[D]/Io[O] so chapter pages resolve.
 */
const {
  signComixApiPath,
  extractComixChapterId,
  buildComixChapterImageUrls,
} = require('../../../utils/connector/comixCrypto');

describe('comixCrypto', () => {
  describe('extractComixChapterId', () => {
    test('extracts numeric id from chapter URL', () => {
      expect(
        extractComixChapterId(
          'https://comix.to/title/nr83-the-sword-bearing-flower/10805545-chapter-58'
        )
      ).toBe('10805545');
    });

    test('returns empty string for title-only URL', () => {
      expect(extractComixChapterId('https://comix.to/title/nr83-the-sword-bearing-flower')).toBe(
        ''
      );
    });
  });

  describe('signComixApiPath', () => {
    test('signs /chapters/{id} like the live site', () => {
      // Captured from browser Network for chapter 10805545
      expect(signComixApiPath('/chapters/10805545')).toBe('IQ6wvJBq2kpghZR0sKZ95i-a');
    });
  });

  describe('buildComixChapterImageUrls', () => {
    test('maps pages.items + baseUrl into absolute image URLs in order', () => {
      const urls = buildComixChapterImageUrls({
        pages: {
          baseUrl: 'https://cdn.example/',
          items: [
            { width: 100, height: 200, url: 'a.webp', s: 0 },
            { width: 100, height: 200, url: 'b.webp', s: 1 },
          ],
        },
      });
      expect(urls).toEqual([
        { imageUrl: 'https://cdn.example/a.webp', ext: 'webp', scramble: false },
        { imageUrl: 'https://cdn.example/b.webp', ext: 'webp', scramble: true },
      ]);
    });

    test('accepts absolute item urls when baseUrl is empty', () => {
      const urls = buildComixChapterImageUrls({
        pages: {
          baseUrl: '',
          items: [
            {
              width: 850,
              height: 1551,
              url: 'https://80pd.wowpic2.store/i5/page1',
            },
          ],
        },
      });
      expect(urls).toHaveLength(1);
      expect(urls[0].imageUrl).toBe('https://80pd.wowpic2.store/i5/page1');
      expect(urls[0].scramble).toBe(false);
    });

    test('returns empty array when pages missing', () => {
      expect(buildComixChapterImageUrls({})).toEqual([]);
      expect(buildComixChapterImageUrls(null)).toEqual([]);
    });
  });
});

describe('comixCrypto live chapter API (network)', () => {
  test(
    'decrypts Ch.58 Sword-Bearing Flower page list',
    async () => {
      const chapterId = '10805545';
      const apiPath = `/chapters/${chapterId}`;
      const token = signComixApiPath(apiPath);
      const apiUrl = `https://comix.to/api/v1/chapters/${chapterId}?_=${encodeURIComponent(token)}`;
      const res = await fetch(apiUrl, {
        headers: {
          Accept: 'application/json',
          Referer: 'https://comix.to/',
          'User-Agent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        },
      });
      expect(res.ok).toBe(true);
      const json = await res.json();
      expect(typeof json.e).toBe('string');
      const { decryptComixEncPayload } = require('../../../utils/connector/comixCrypto');
      const parsed = JSON.parse(decryptComixEncPayload(json.e));
      const result = parsed.result || parsed;
      const urls = buildComixChapterImageUrls(result);
      expect(urls.length).toBeGreaterThan(50);
      expect(urls[0].imageUrl).toMatch(/^https?:\/\//i);
    },
    30000
  );
});
