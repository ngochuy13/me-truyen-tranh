const connectors = require('../index');
const { fetchHtml } = require('../../utils/connector/htmlConnectorUtils');

// Mock fetchHtml
jest.mock('../../utils/connector/htmlConnectorUtils', () => ({
  fetchHtml: jest.fn(),
}));

// Mock some connector files that are imported in index.js
jest.mock('../moetruyen', () => ({
  id: 'moetruyen',
  label: 'MoeTruyen',
  domain: 'https://moetruyen.net/',
  requiresCookie: true,
  requiresVpn: false,
  fetchLatestUpdates: jest.fn(),
  load: jest.fn(),
  downloadChapter: jest.fn(),
}));

jest.mock('../chapVn', () => ({
  id: 'chapvn',
  label: 'ChapVn',
  domain: 'https://chapvn.com/',
  requiresCookie: false,
  requiresVpn: true,
  load: jest.fn(),
  downloadChapter: jest.fn(),
}));

jest.mock('../comicdays', () => ({
  id: 'comicdays',
  label: 'ComicDays',
  domain: 'https://comic-days.com/',
  load: jest.fn(),
  downloadChapter: jest.fn(),
}));

describe('connectors.testConnector', () => {
  let moetruyenMock;
  let chapVnMock;
  let comicdaysMock;

  beforeEach(() => {
    jest.clearAllMocks();
    moetruyenMock = require('../moetruyen');
    chapVnMock = require('../chapVn');
    comicdaysMock = require('../comicdays');
  });

  it('should return error for non-existent connector', async () => {
    const res = await connectors.testConnector('non-existent-site');
    expect(res.ok).toBe(false);
    expect(res.error).toContain('không tồn tại');
    expect(res.steps).toEqual({});
  });

  it('should run full deep test (listing → chapters → download) when all succeed', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({
      ok: true,
      items: [{ mangaUrl: 'https://moetruyen.net/manga/test-manga' }],
    });
    moetruyenMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'Test Manga', mangaUrl: 'https://moetruyen.net/manga/41-dau-bep-tru-danh', coverUrl: '' },
      chapters: [
        { url: 'https://moetruyen.net/chapter/1', title: 'Chapter 1' },
        { url: 'https://moetruyen.net/chapter/2', title: 'Chapter 2' },
      ],
    });
    moetruyenMock.downloadChapter.mockResolvedValue({ ok: false, aborted: true });

    const res = await connectors.testConnector('moetruyen');

    expect(moetruyenMock.fetchLatestUpdates).toHaveBeenCalled();
    expect(moetruyenMock.load).toHaveBeenCalledWith(
      'https://moetruyen.net/manga/41-dau-bep-tru-danh',
      expect.any(Object),
    );
    expect(moetruyenMock.downloadChapter).toHaveBeenCalled();
    expect(res.durationMs).toBeGreaterThanOrEqual(0);
    expect(res.steps.listing).toBeDefined();
    expect(res.steps.listing.ok).toBe(true);
    expect(res.steps.chapters).toBeDefined();
    expect(res.steps.chapters.ok).toBe(true);
    expect(res.steps.chapters.chapterCount).toBe(2);
    expect(res.steps.download).toBeDefined();
    expect(res.testDetails).toBeDefined();
    expect(res.testDetails.mangaTitle).toBe('Test Manga');
    expect(res.testDetails.mangaUrl).toBe('https://moetruyen.net/manga/41-dau-bep-tru-danh');
    expect(res.testDetails.chapterTitle).toBe('Chapter 2');
    expect(res.testDetails.chapterUrl).toBe('https://moetruyen.net/chapter/2');
  });

  it('should stop at step 1 if listing fails', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({ ok: false, error: 'Parse error' });
    fetchHtml.mockResolvedValue({ ok: false, error: 'Network error' });

    const res = await connectors.testConnector('moetruyen');
    expect(res.ok).toBe(false);
    expect(res.steps.listing).toBeDefined();
    expect(res.steps.listing.ok).toBe(false);
    // Chapters and download should not have run
    expect(res.steps.chapters).toBeUndefined();
    expect(res.steps.download).toBeUndefined();
    expect(moetruyenMock.load).not.toHaveBeenCalled();
  });

  it('should stop at step 2 if load() fails', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({
      ok: true,
      items: [{ mangaUrl: 'https://moetruyen.net/manga/broken' }],
    });
    moetruyenMock.load.mockResolvedValue({ ok: false, error: 'Page not found' });

    const res = await connectors.testConnector('moetruyen');
    expect(res.ok).toBe(false);
    expect(res.steps.listing.ok).toBe(true);
    expect(res.steps.chapters.ok).toBe(false);
    expect(res.steps.chapters.error).toContain('Page not found');
    expect(res.steps.download).toBeUndefined();
    expect(moetruyenMock.downloadChapter).not.toHaveBeenCalled();
  });

  it('should stop at step 2 if load() returns 0 chapters', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({
      ok: true,
      items: [{ mangaUrl: 'https://moetruyen.net/manga/empty' }],
    });
    moetruyenMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'Empty', mangaUrl: 'https://moetruyen.net/manga/empty', coverUrl: '' },
      chapters: [],
    });

    const res = await connectors.testConnector('moetruyen');
    expect(res.ok).toBe(false);
    expect(res.steps.listing.ok).toBe(true);
    expect(res.steps.chapters.ok).toBe(false);
    expect(res.steps.chapters.chapterCount).toBe(0);
  });

  it('should use fetchHtml fallback for listing if fetchLatestUpdates fails', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({ ok: false, error: 'Parse error' });
    fetchHtml.mockResolvedValue({ ok: true, html: '<html></html>' });
    moetruyenMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'Test', mangaUrl: 'https://moetruyen.net/', coverUrl: '' },
      chapters: [{ url: 'https://moetruyen.net/ch/1', title: 'Ch 1' }],
    });
    moetruyenMock.downloadChapter.mockResolvedValue({ ok: false, aborted: true });

    const res = await connectors.testConnector('moetruyen');
    expect(res.steps.listing.ok).toBe(true);
    expect(fetchHtml).toHaveBeenCalledWith('https://moetruyen.net/', expect.any(Object));
  });

  it('should use fetchHtml directly for connectors without fetchLatestUpdates', async () => {
    fetchHtml.mockResolvedValue({ ok: true, html: '<html></html>' });
    chapVnMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'Test', mangaUrl: 'https://chapvn.com/', coverUrl: '' },
      chapters: [{ url: 'https://chapvn.com/ch/1', title: 'Ch 1' }],
    });
    chapVnMock.downloadChapter.mockResolvedValue({ ok: false, aborted: true });

    const res = await connectors.testConnector('chapvn');
    expect(res.steps.listing.ok).toBe(true);
    expect(fetchHtml).toHaveBeenCalledWith('https://chapvn.com/', expect.any(Object));
  });

  it('should return VPN error suggestion on timeout/network failure if site requires VPN', async () => {
    fetchHtml.mockResolvedValue({ ok: false, error: 'fetch failed' });

    const res = await connectors.testConnector('chapvn');
    expect(res.ok).toBe(false);
    expect(res.error).toContain('VPN');
  });

  it('should return VPN error suggestion on timeout/network failure if site suggests VPN', async () => {
    chapVnMock.requiresVpn = false;
    chapVnMock.suggestsVpn = true;
    fetchHtml.mockResolvedValue({ ok: false, error: 'fetch failed' });

    const res = await connectors.testConnector('chapvn');
    expect(res.ok).toBe(false);
    expect(res.error).toContain('VPN');
    expect(res.error).toContain('chặn bởi một số nhà mạng');

    // Cleanup
    chapVnMock.requiresVpn = true;
    delete chapVnMock.suggestsVpn;
  });

  it('should return Cookie error suggestion on HTTP 403/401 if site requires Cookie', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({ ok: false, error: 'HTTP 403' });
    fetchHtml.mockResolvedValue({ ok: false, error: 'HTTP 403' });

    const res = await connectors.testConnector('moetruyen');
    expect(res.ok).toBe(false);
    expect(res.error).toContain('Cookie');
  });

  it('should test via custom testConnection method if defined', async () => {
    chapVnMock.testConnection = jest.fn().mockResolvedValue({ ok: true });

    const res = await connectors.testConnector('chapvn', 'https://customdomain.com');
    expect(res.ok).toBe(true);
    expect(res.steps.custom).toBeDefined();
    expect(res.steps.custom.ok).toBe(true);
    expect(chapVnMock.testConnection).toHaveBeenCalledWith('https://customdomain.com');

    delete chapVnMock.testConnection;
  });

  it('should return steps object in all responses', async () => {
    // Non-existent
    const r1 = await connectors.testConnector('non-existent');
    expect(r1.steps).toBeDefined();

    // Custom test
    chapVnMock.testConnection = jest.fn().mockResolvedValue({ ok: false, error: 'test fail' });
    const r2 = await connectors.testConnector('chapvn');
    expect(r2.steps).toBeDefined();
    expect(r2.steps.custom).toBeDefined();
    delete chapVnMock.testConnection;

    // Regular test (listing fail)
    fetchHtml.mockResolvedValue({ ok: false, error: 'err' });
    const r3 = await connectors.testConnector('chapvn');
    expect(r3.steps).toBeDefined();
    expect(r3.steps.listing).toBeDefined();
  });

  it('should pick the last chapter for download test', async () => {
    moetruyenMock.fetchLatestUpdates.mockResolvedValue({
      ok: true,
      items: [{ mangaUrl: 'https://moetruyen.net/manga/test' }],
    });
    moetruyenMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'Test', mangaUrl: 'https://moetruyen.net/manga/test', coverUrl: '' },
      chapters: [
        { url: 'https://moetruyen.net/chapter/1', title: 'Chapter 1' },
        { url: 'https://moetruyen.net/chapter/50', title: 'Chapter 50' },
        { url: 'https://moetruyen.net/chapter/100', title: 'Chapter 100' },
      ],
    });
    moetruyenMock.downloadChapter.mockResolvedValue({ ok: false, aborted: true });

    await connectors.testConnector('moetruyen');

    // Verify the last chapter was used
    const call = moetruyenMock.downloadChapter.mock.calls[0][0];
    expect(call.chapterUrl).toBe('https://moetruyen.net/chapter/100');
    expect(call.chapterTitle).toBe('Chapter 100');
    expect(call.numberOfThreads).toBe(1);
  });

  it('should pick Chapter 1 (chapters[0]) for comicdays download test to avoid paid/locked episodes', async () => {
    fetchHtml.mockResolvedValue({
      ok: true,
      html: '<html><body></body></html>',
    });
    comicdaysMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'ComicDays Test', mangaUrl: 'https://comic-days.com/episode/13932016480029480667', coverUrl: '' },
      chapters: [
        { url: 'https://comic-days.com/episode/1', title: '第1話' },
        { url: 'https://comic-days.com/episode/100', title: '第100話 [有料]' },
      ],
    });
    comicdaysMock.downloadChapter.mockResolvedValue({ ok: false, aborted: true });

    await connectors.testConnector('comicdays', 'https://comic-days.com/episode/13932016480029480667');

    const call = comicdaysMock.downloadChapter.mock.calls[0][0];
    expect(call.chapterUrl).toBe('https://comic-days.com/episode/1');
    expect(call.chapterTitle).toBe('第1話');
  });

  it('should use DEFAULT_TEST_URLS manga URL for deep test when listing returns empty', async () => {
    fetchHtml.mockResolvedValue({
      ok: true,
      html: '<html><body></body></html>',
    });
    chapVnMock.load.mockResolvedValue({
      ok: true,
      manga: { title: 'ChapVn Test Manga', mangaUrl: 'https://chap.vn/forums/128/', coverUrl: '' },
      chapters: [
        { url: 'https://chap.vn/forums/128/ch1', title: 'Chapter 1' },
      ],
    });
    chapVnMock.downloadChapter.mockResolvedValue({ ok: true });

    const res = await connectors.testConnector('chapvn');
    expect(chapVnMock.load).toHaveBeenCalledWith(
      'https://chap.vn/forums/128/',
      expect.any(Object)
    );
    expect(res.testDetails.mangaUrl).toBe('https://chap.vn/forums/128/');
  });
});
