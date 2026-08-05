'use strict';

const { describe, it, expect, beforeEach, afterEach } = require('@jest/globals');
const { fetchHtml } = require('../../utils/connector/htmlConnectorUtils');

describe('fetchHtml options.cookie', () => {
  const originalFetch = global.fetch;

  afterEach(() => {
    global.fetch = originalFetch;
  });

  it('includes Cookie header when options.cookie is non-empty', async () => {
    global.fetch = jest.fn(async () => ({
      ok: true,
      status: 200,
      text: async () => '<html></html>',
    }));

    await fetchHtml('https://example.com/page', { cookie: 'session=abc' });

    expect(global.fetch).toHaveBeenCalledWith(
      'https://example.com/page',
      expect.objectContaining({
        headers: expect.objectContaining({
          Cookie: 'session=abc',
        }),
      }),
    );
  });

  it('omits Cookie header when options.cookie is empty', async () => {
    global.fetch = jest.fn(async () => ({
      ok: true,
      status: 200,
      text: async () => '<html></html>',
    }));

    await fetchHtml('https://example.com/page', { referer: 'https://example.com/' });

    const call = global.fetch.mock.calls[0];
    expect(call[1].headers.Cookie).toBeUndefined();
  });

  it('sends POST body and Content-Type when method is POST', async () => {
    global.fetch = jest.fn(async () => ({
      ok: true,
      status: 200,
      text: async () => '<li>ok</li>',
    }));

    await fetchHtml('https://example.com/search', {
      method: 'POST',
      body: 'search=test',
      contentType: 'application/x-www-form-urlencoded',
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect(global.fetch).toHaveBeenCalledWith(
      'https://example.com/search',
      expect.objectContaining({
        method: 'POST',
        body: 'search=test',
        headers: expect.objectContaining({
          'Content-Type': 'application/x-www-form-urlencoded',
          'X-Requested-With': 'XMLHttpRequest',
        }),
      }),
    );
  });
});
