/**
 * HappyMH image download must use Electron net.fetch (Chromium TLS).
 * Node fetch is blocked by Cloudflare on ruicdn.happymh.com (403).
 */
const fs = require('fs');
const os = require('os');
const path = require('path');

jest.mock('electron', () => ({
  net: {
    fetch: jest.fn(),
  },
}));

const { net } = require('electron');
const { downloadHappymhImageToFile } = require('../../../utils/connector/happymhImageDownload');
const { service } = require('../../../services/happymhService');

describe('happymhImageDownload', () => {
  const temp_dir = fs.mkdtempSync(path.join(os.tmpdir(), 'happymh-img-'));

  afterAll(() => {
    fs.rmSync(temp_dir, { recursive: true, force: true });
  });

  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('downloadHappymhImageToFile writes bytes from electron net.fetch', async () => {
    const jpeg_bytes = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46]);
    net.fetch.mockResolvedValue({
      ok: true,
      status: 200,
      arrayBuffer: async () => jpeg_bytes.buffer.slice(jpeg_bytes.byteOffset, jpeg_bytes.byteOffset + jpeg_bytes.byteLength),
    });

    const file_path = path.join(temp_dir, 'page-001.jpg');
    const result = await downloadHappymhImageToFile(
      'https://ruicdn.happymh.com/a/b.jpg',
      file_path,
      { Referer: 'https://m.happymh.com/' }
    );

    expect(result.ok).toBe(true);
    expect(net.fetch).toHaveBeenCalledWith(
      'https://ruicdn.happymh.com/a/b.jpg',
      expect.objectContaining({
        headers: expect.objectContaining({ Referer: 'https://m.happymh.com/' }),
        redirect: 'follow',
      })
    );
    expect(fs.readFileSync(file_path).slice(0, 3)).toEqual(Buffer.from([0xff, 0xd8, 0xff]));
  });

  test('downloadHappymhImageToFile returns failure on HTTP 403', async () => {
    net.fetch.mockResolvedValue({
      ok: false,
      status: 403,
      arrayBuffer: async () => new ArrayBuffer(0),
    });

    const result = await downloadHappymhImageToFile(
      'https://ruicdn.happymh.com/a/b.jpg',
      path.join(temp_dir, 'fail.jpg'),
      {}
    );
    expect(result.ok).toBe(false);
    expect(result.status).toBe(403);
  });

  test('HappymhService.downloadImageWithRetry uses electron net path', async () => {
    const jpeg_bytes = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
    net.fetch.mockResolvedValue({
      ok: true,
      status: 200,
      arrayBuffer: async () => jpeg_bytes.buffer.slice(jpeg_bytes.byteOffset, jpeg_bytes.byteOffset + jpeg_bytes.byteLength),
    });

    const file_path = path.join(temp_dir, 'svc-001.jpg');
    const result = await service.downloadImageWithRetry(
      'https://ruicdn.happymh.com/x/y.jpg',
      file_path,
      { Referer: 'https://m.happymh.com/', 'User-Agent': 'test-ua' },
      3,
      {},
      () => false
    );

    expect(result.ok).toBe(true);
    expect(net.fetch).toHaveBeenCalled();
    expect(fs.existsSync(file_path)).toBe(true);
  });
});
