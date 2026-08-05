const fs = require('fs');
const os = require('os');
const path = require('path');
const { describe, it, expect, beforeEach, afterEach } = require('@jest/globals');

describe('cuuTruyenClient CF persistence', () => {
  let tmpDir;

  beforeEach(() => {
    jest.resetModules();
    tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cuu-cf-'));
    global.fetch = jest.fn().mockResolvedValue({
      status: 200,
      text: async () => '{"data":{"id":2}}',
    });
    jest.doMock('../../api-clients/flareSolverr', () => ({
      requestGet: jest.fn(),
      DEFAULT_MAX_TIMEOUT_MS: 60000,
      cookiesToHeader: (cookies) =>
        cookies.map((c) => `${c.name}=${c.value}`).join('; '),
    }));
  });

  afterEach(() => {
    if (tmpDir && fs.existsSync(tmpDir)) {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });

  it('reloads CF cookies from disk so fetch skips FlareSolverr after app restart', async () => {
    const storePath = path.join(tmpDir, 'cuutruyen-cf-sessions.json');
    fs.writeFileSync(
      storePath,
      JSON.stringify(
        {
          cachedWorkingApiBase: 'https://hetcuutruyen.net/api/v2',
          hosts: {
            'hetcuutruyen.net': {
              userAgent: 'Mozilla/5.0',
              cookieHeader: 'cf_clearance=disk-abc',
              savedAt: Date.now(),
            },
          },
        },
        null,
        2
      ),
      'utf8'
    );

    const flareSolverr = require('../../api-clients/flareSolverr');
    const client = require('../../api-clients/cuuTruyenClient');
    client.__resetCfPersistenceForTests();
    client.initCfPersistence(tmpDir);

    await client.fetchCuuTruyenApi('mangas/2', 'https://hetcuutruyen.net/mangas/2');
    expect(flareSolverr.requestGet).not.toHaveBeenCalled();
    expect(global.fetch.mock.calls[0][1].headers.Cookie).toContain('cf_clearance=disk-abc');
  });
});
