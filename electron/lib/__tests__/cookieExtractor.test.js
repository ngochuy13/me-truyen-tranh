const { BrowserWindow, session } = require('electron');

function createPopupMock({ getURL, executeJavaScript, autoClose = false } = {}) {
  let closeHandler = null;
  const webContents = {
    getURL: getURL || jest.fn().mockReturnValue('https://example.com/'),
    setUserAgent: jest.fn(),
    executeJavaScript: executeJavaScript || jest.fn().mockResolvedValue(false),
    loadURL: jest.fn(),
    on: jest.fn(),
  };
  const popup = {
    webContents,
    on: jest.fn((event, cb) => {
      if (event === 'close') {
        closeHandler = cb;
        if (autoClose) {
          queueMicrotask(() => cb({ preventDefault: jest.fn() }));
        }
      }
    }),
    destroy: jest.fn(),
    isDestroyed: jest.fn().mockReturnValue(false),
    loadURL: jest.fn(),
    /** test helper */
    __triggerClose() {
      if (closeHandler) closeHandler({ preventDefault: jest.fn() });
    },
  };
  return popup;
}

jest.mock('electron', () => {
  return {
    app: {
      userAgentFallback:
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/119.0.0.0 Safari/537.36',
    },
    BrowserWindow: jest.fn(),
    session: {
      defaultSession: {
        webRequest: {
          onBeforeSendHeaders: jest.fn(),
        },
        cookies: {
          get: jest.fn(async (filter) => {
            if (filter && filter.url && String(filter.url).includes('comicvn19.net')) {
              return [
                { name: 'thienhatruyen_session', value: 'auth-session', domain: 'comicvn19.net' },
                { name: 'XSRF-TOKEN', value: 'xsrf', domain: 'comicvn19.net' },
              ];
            }
            if (filter && filter.domain === 'facebook.com') {
              return [{ name: 'c_user', value: 'fb', domain: '.facebook.com' }];
            }
            if (filter && filter.url && String(filter.url).includes('facebook.com')) {
              return [{ name: 'c_user', value: 'fb', domain: '.facebook.com' }];
            }
            return [{ name: 'cf_clearance', value: '123', domain: 'example.com' }];
          }),
        },
      },
    },
  };
});

const { openLoginPopupAndGetCookies } = require('../utils/cookieExtractor');

describe('cookieExtractor', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('should resolve cookies when window is closed', async () => {
    const popup = createPopupMock({
      getURL: jest.fn().mockReturnValue('https://example.com/'),
    });
    BrowserWindow.mockImplementation(() => popup);

    const pending = openLoginPopupAndGetCookies('https://example.com');
    popup.__triggerClose();
    const result = await pending;
    const cookies = Array.isArray(result) ? result : result.cookies;

    expect(BrowserWindow).toHaveBeenCalledTimes(1);
    expect(cookies.map((c) => c.name)).toContain('cf_clearance');
  });

  it('should collect cookies for target site even if final URL redirected away', async () => {
    const popup = createPopupMock({
      getURL: jest.fn().mockReturnValue('https://www.facebook.com/login.php'),
      executeJavaScript: jest
        .fn()
        .mockResolvedValueOnce(true) // login detect
        .mockResolvedValue(true),
    });
    BrowserWindow.mockImplementation(() => popup);

    const pending = openLoginPopupAndGetCookies('https://comicvn19.net/');
    // Simulate login detect via did-finish-load polling path: call execute before close
    await popup.webContents.executeJavaScript('probe');
    // Manually mark by running the real poll is hard; set login via closing after
    // forcing executeJavaScript used inside poll — trigger did-finish-load handler if registered
    const loadHandlers = popup.webContents.on.mock.calls.filter((c) => c[0] === 'did-finish-load');
    for (const [, cb] of loadHandlers) {
      await cb();
    }
    // allow poll microtasks
    await new Promise((r) => setImmediate(r));

    popup.__triggerClose();
    const result = await pending;
    const cookies = Array.isArray(result) ? result : result.cookies;
    const names = cookies.map((c) => c.name);

    expect(names).toContain('thienhatruyen_session');
    expect(names).not.toContain('c_user');
    expect(result.loginDetected).toBe(true);
  });
});
