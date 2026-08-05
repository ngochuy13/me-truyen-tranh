const { describe, it, expect, beforeEach } = require('@jest/globals');

describe('cuuTruyenClient mirror probe (no Flare)', () => {
  beforeEach(() => {
    jest.resetModules();
    global.fetch = jest.fn().mockResolvedValue({
      status: 403,
      text: async () => '<html>Just a moment</html>',
    });
  });

  it('does not call FlareSolverr when allowFlare is false', async () => {
    jest.doMock('../../api-clients/flareSolverr', () => ({
      requestGet: jest.fn(),
      DEFAULT_MAX_TIMEOUT_MS: 60000,
      cookiesToHeader: (cookies) =>
        cookies.map((c) => `${c.name}=${c.value}`).join('; '),
    }));

    const flareSolverr = require('../../api-clients/flareSolverr');
    const client = require('../../api-clients/cuuTruyenClient');
    const apiUrl = 'https://nettrom.com/api/v2/mangas/1';

    const res = await client.fetchCuuTruyenApiUrl(apiUrl, { allowFlare: false });
    expect(res.body).toBeNull();
    expect(flareSolverr.requestGet).not.toHaveBeenCalled();
  });
});
