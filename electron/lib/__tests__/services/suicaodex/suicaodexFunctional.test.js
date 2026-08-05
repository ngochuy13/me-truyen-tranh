/**
 * SuicaoDex Functional Tests
 */
const suicaodexService = require('../../../services/suicaodexService');
const { SuicaoDexApiClient } = require('../../../services/suicaodexApiClient');

const TEST_MANGA_URL = 'https://suicaodex.com/manga/irivh10nic/darwin-jihen';

describe('SuicaoDex - Functional Tests', () => {
  jest.setTimeout(60000);

  test('should load manga from chapter URL', async () => {
    const result = await suicaodexService.load('https://suicaodex.com/chapter/glwlhuo8qr');

    if (!result.ok) {
      console.warn('SuicaoDex chapter-url load failed (network):', result.error);
      return;
    }

    expect(result.manga.title).toBeTruthy();
    expect(result.manga.mangaId).toBe('irivh10nic');
    expect(result.chapters.length).toBeGreaterThan(0);
  });

  test('should load real manga from suicaodex.com', async () => {
    const result = await suicaodexService.load(TEST_MANGA_URL);

    if (!result.ok) {
      console.warn('SuicaoDex load failed (network):', result.error);
      return;
    }

    expect(result.manga).toBeDefined();
    expect(result.manga.title).toBeTruthy();
    expect(result.manga.siteId).toBe('suicaodex');
    expect(result.manga.mangaId).toBe('irivh10nic');
    expect(result.manga.author).toContain('Umezawa');
    expect(result.manga.description).toContain('Charlie');
    expect(Array.isArray(result.chapters)).toBe(true);
    expect(result.chapters.length).toBeGreaterThan(0);

    const firstChapter = result.chapters[0];
    expect(firstChapter.url).toContain('suicaodex.com/chapter/');
    expect(firstChapter.title).toBeTruthy();
  });

  test('should fetch chapter images from API', async () => {
    const loadResult = await suicaodexService.load(TEST_MANGA_URL);
    if (!loadResult.ok || !loadResult.chapters?.length) {
      console.warn('Skipping chapter images test — load failed');
      return;
    }

    const chapterUrl = loadResult.chapters[0].url;
    const client = new SuicaoDexApiClient();
    const images = await client.fetchChapterImages(chapterUrl);

    expect(Array.isArray(images)).toBe(true);
    expect(images.length).toBeGreaterThan(0);
    expect(images[0].imageUrl).toContain('suicaodex.com');
    expect(images[0].ext).toBeTruthy();
  });
});
