const { describe, it, expect, beforeEach } = require('@jest/globals');

describe('cuuTruyenClient CF session reuse', () => {
  beforeEach(() => {
    jest.resetModules();
    global.fetch = jest.fn();
  });

  it('reuses FlareSolverr cookies on the next API call to the same host (no second Flare call)', async () => {
    jest.doMock('../../api-clients/flareSolverr', () => ({
      requestGet: jest.fn().mockResolvedValue({
        ok: true,
        solution: {
          userAgent: 'FlareUA/1.0',
          cookies: [{ name: 'cf_clearance', value: 'abc' }],
          response: '{"data":[]}',
        },
      }),
      cookiesToHeader: (cookies) =>
        cookies.map((c) => `${c.name}=${c.value}`).join('; '),
    }));

    const flareSolverr = require('../../api-clients/flareSolverr');
    const client = require('../../api-clients/cuuTruyenClient');

    global.fetch.mockImplementation(async (_url, init) => {
      const cookie = init?.headers?.Cookie || '';
      if (cookie.includes('cf_clearance=abc')) {
        return {
          status: 200,
          text: async () => '{"data":[{"id":2}]}',
        };
      }
      return {
        status: 403,
        text: async () => '<html>Just a moment</html>',
      };
    });

    const first = await client.fetchCuuTruyenApi(
      'mangas/1/chapters',
      'https://hetcuutruyen.net/mangas/1'
    );
    expect(first.body).toBeTruthy();
    expect(flareSolverr.requestGet).toHaveBeenCalledTimes(1);

    flareSolverr.requestGet.mockClear();

    const second = await client.fetchCuuTruyenApi(
      'mangas/1/chapters',
      'https://hetcuutruyen.net/mangas/1'
    );
    expect(second.body).toContain('"id":2');
    expect(flareSolverr.requestGet).not.toHaveBeenCalled();
    expect(global.fetch.mock.calls.some(([, init]) =>
      String(init?.headers?.Cookie || '').includes('cf_clearance=abc')
    )).toBe(true);
  });
});
