const supabaseGuestCredits = require('../../api-clients/supabaseGuestCredits');

describe('supabaseGuestCredits', () => {
  const oldEnv = { ...process.env };
  const oldFetch = global.fetch;

  beforeEach(() => {
    process.env = { ...oldEnv };
    global.fetch = jest.fn();
  });

  afterAll(() => {
    process.env = oldEnv;
    global.fetch = oldFetch;
  });

  test('bypasses credit ensure based on server-resolved member tier', async () => {
    process.env.SUPABASE_URL = 'https://example.supabase.co';
    process.env.SUPABASE_ANON_KEY = 'anon-key';
    global.fetch.mockResolvedValue({
      ok: true,
      text: async () => JSON.stringify({ ok: true, email: 'user@example.com', userType: 'Premium Member' }),
    });

    const result = await supabaseGuestCredits.ensureFreeUserCreditsByEmail({
      email: 'User@Example.com',
      userType: 'Free',
      accessToken: 'user-token',
    });

    expect(result).toEqual({
      ok: true,
      skipped: true,
      reason: 'MEMBER_BYPASS',
      email: 'user@example.com',
    });
    expect(global.fetch).toHaveBeenCalledWith(
      'https://example.supabase.co/functions/v1/resolve-user-profile',
      expect.objectContaining({
        headers: expect.objectContaining({
          apikey: 'anon-key',
          Authorization: 'Bearer user-token',
        }),
      })
    );
  });

  test('requires public Supabase config before calling edge functions', async () => {
    jest.resetModules();
    jest.doMock('../../api-clients/supabaseEmbeddedConfig', () => ({
      embedded_supabase_url: '',
      embedded_supabase_anon_key: '',
    }));
    const creditsNoConfig = require('../../api-clients/supabaseGuestCredits');
    delete process.env.SUPABASE_URL;
    delete process.env.SUPABASE_ANON_KEY;
    delete process.env.VITE_SUPABASE_ANON_KEY;
    delete process.env.VITE_SUPABASE_URL;

    const result = await creditsNoConfig.consumeFreeUserDownloadCredit({
      email: 'user@example.com',
      userType: 'Free',
      impliedSupabaseFree: true,
      accessToken: 'user-token',
      mangaUrl: 'https://manga.example/title',
      chapterUrl: 'https://manga.example/chapter-1',
    });

    expect(result.ok).toBe(false);
    expect(result.code).toBe('SUPABASE_NOT_CONFIGURED');
    expect(global.fetch).not.toHaveBeenCalled();
  });

  test('consumes free credit through authenticated edge function', async () => {
    process.env.SUPABASE_URL = 'https://example.supabase.co/';
    process.env.SUPABASE_ANON_KEY = 'anon-key';
    global.fetch.mockResolvedValue({
      ok: true,
      text: async () => JSON.stringify({ ok: true, needLogin: false, remainingTokens: 42 }),
    });

    const result = await supabaseGuestCredits.consumeFreeUserDownloadCredit({
      email: 'user@example.com',
      userType: 'Free',
      impliedSupabaseFree: true,
      accessToken: 'user-token',
      mangaUrl: 'https://manga.example/title',
      chapterUrl: 'https://manga.example/chapter-1',
    });

    expect(result).toEqual({
      ok: true,
      needLogin: false,
      remainingTokens: 42,
      email: 'user@example.com',
    });
    expect(global.fetch).toHaveBeenCalledWith(
      'https://example.supabase.co/functions/v1/consume-free-credit',
      expect.objectContaining({
        method: 'POST',
        headers: expect.objectContaining({
          apikey: 'anon-key',
          Authorization: 'Bearer user-token',
        }),
      })
    );
  });
});
