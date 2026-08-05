/**
 * NetTruyenAR functional tests (live network).
 */
const { describe, test, expect } = require('@jest/globals');
const netTruyenArService = require('../../../services/netTruyenArService');

describe('NetTruyenAR functional', () => {
  const TEST_MANGA_URL =
    'https://nettruyenar.com/truyen-tranh/tu-tren-troi-xuong-khong-phai-tien-32284';
  const TEST_TIMEOUT = 60000;

  test('load returns manga and chapters when site is reachable', async () => {
    const result = await netTruyenArService.load(TEST_MANGA_URL);
    expect(result).toBeDefined();
    if (!result.ok) {
      console.log(`⚠ load failed: ${result.error}`);
      expect(result.error).toBeDefined();
      return;
    }
    expect(result.manga.siteId).toBe('nettruyenar');
    expect(result.manga.title.length).toBeGreaterThan(0);
    expect(Array.isArray(result.chapters)).toBe(true);
    expect(result.chapters.length).toBeGreaterThan(0);
    expect(result.chapters[0].url).toContain('/chapter-');
    const joined_titles = result.chapters.map((c) => c.title).join(' ');
    expect(joined_titles).not.toMatch(/Đọc từ đầu|Đọc mới nhất/i);
  }, TEST_TIMEOUT);

  test('ChapterList API returns full chapter count for long manga', async () => {
    const long_manga_url = 'https://nettruyenar.com/truyen-tranh/tinh-giap-hon-tuong-11989';
    const result = await netTruyenArService.load(long_manga_url);
    if (!result.ok) {
      console.log(`⚠ load failed: ${result.error}`);
      return;
    }
    expect(result.chapters.length).toBeGreaterThan(100);
    expect(result.chapters[0].url).toMatch(/\/chapter-\d+\/\d+/);
  }, TEST_TIMEOUT);

  test('fetchChapterImages returns pages for first chapter', async () => {
    const loaded = await netTruyenArService.load(TEST_MANGA_URL);
    if (!loaded.ok) {
      console.log(`⚠ skip chapter images: ${loaded.error}`);
      return;
    }
    const first = loaded.chapters[0];
    const images = await netTruyenArService.fetchChapterImages(first.url, 'https://nettruyenar.com/');
    expect(Array.isArray(images)).toBe(true);
    expect(images.length).toBeGreaterThan(0);
    expect(images[0].imageUrl).toMatch(/^https:\/\//);
    expect(images[0].ext).toBeTruthy();
  }, TEST_TIMEOUT);

  test('fetchChapterImages loads chapter 0 (prologue) with many pages', async () => {
    const chapter_url =
      'https://nettruyenar.com/truyen-tranh/tinh-giap-hon-tuong/chapter-0/609488';
    const images = await netTruyenArService.fetchChapterImages(chapter_url, 'https://nettruyenar.com/');
    expect(images.length).toBeGreaterThanOrEqual(20);
  }, TEST_TIMEOUT);

  test('fetchChapterImages loads full page count for long chapter (DOM not JSON preview)', async () => {
    const chapter_url =
      'https://nettruyenar.com/truyen-tranh/tinh-giap-hon-tuong/chapter-362/754873';
    const images = await netTruyenArService.fetchChapterImages(chapter_url, 'https://nettruyenar.com/');
    expect(images.length).toBeGreaterThanOrEqual(80);
  }, TEST_TIMEOUT);
});