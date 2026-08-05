/**
 * Rendered Fetch Utility
 * 
 * Uses Electron's BrowserWindow to fetch and render JavaScript-heavy pages.
 * This allows us to scrape sites that require JavaScript execution.
 */

const { BrowserWindow } = require('electron');

/**
 * Fetch a URL and return the rendered HTML after JavaScript execution
 * @param {string} url - URL to fetch
 * @param {object} options - Fetch options
 * @param {number} options.timeout - Timeout in milliseconds (default: 30000)
 * @param {number} options.waitAfterLoad - Wait time after load event (default: 2000)
 * @returns {Promise<string>} Rendered HTML content
 */
async function fetchRenderedHtml(url, options = {}) {
  const timeout = options.timeout || 30000;
  const waitAfterLoad = options.waitAfterLoad || 2000;

  return new Promise((resolve, reject) => {
    let win = null;
    let timeoutId = null;

    const cleanup = () => {
      if (timeoutId) clearTimeout(timeoutId);
      if (win && !win.isDestroyed()) {
        win.destroy();
      }
    };

    try {
      // Create hidden browser window
      win = new BrowserWindow({
        show: false,
        webPreferences: {
          nodeIntegration: false,
          contextIsolation: true,
          javascript: true,
        },
      });

      // Set timeout
      timeoutId = setTimeout(() => {
        cleanup();
        reject(new Error(`Timeout after ${timeout}ms`));
      }, timeout);

      // Handle load completion
      win.webContents.on('did-finish-load', async () => {
        try {
          // Wait a bit for JavaScript to execute
          await new Promise((r) => setTimeout(r, waitAfterLoad));

          // Get the rendered HTML
          const html = await win.webContents.executeJavaScript('document.documentElement.outerHTML');

          cleanup();
          resolve(html);
        } catch (err) {
          cleanup();
          reject(err);
        }
      });

      // Handle errors
      win.webContents.on('did-fail-load', (event, errorCode, errorDescription) => {
        cleanup();
        reject(new Error(`Failed to load: ${errorDescription} (${errorCode})`));
      });

      // Load the URL
      win.loadURL(url);
    } catch (err) {
      cleanup();
      reject(err);
    }
  });
}

/**
 * Fetch a URL and execute JavaScript to extract data
 * @param {string} url - URL to fetch
 * @param {string} script - JavaScript code to execute (should return data)
 * @param {object} options - Fetch options
 * @returns {Promise<any>} Result from JavaScript execution
 */
async function fetchAndExecute(url, script, options = {}) {
  const timeout = options.timeout || 30000;
  const waitAfterLoad = options.waitAfterLoad || 2000;

  return new Promise((resolve, reject) => {
    let win = null;
    let timeoutId = null;

    const cleanup = () => {
      if (timeoutId) clearTimeout(timeoutId);
      if (win && !win.isDestroyed()) {
        win.destroy();
      }
    };

    try {
      win = new BrowserWindow({
        show: false,
        webPreferences: {
          nodeIntegration: false,
          contextIsolation: true,
          javascript: true,
        },
      });

      timeoutId = setTimeout(() => {
        cleanup();
        reject(new Error(`Timeout after ${timeout}ms`));
      }, timeout);

      win.webContents.on('did-finish-load', async () => {
        try {
          await new Promise((r) => setTimeout(r, waitAfterLoad));
          const result = await win.webContents.executeJavaScript(script);
          cleanup();
          resolve(result);
        } catch (err) {
          cleanup();
          reject(err);
        }
      });

      win.webContents.on('did-fail-load', (event, errorCode, errorDescription) => {
        cleanup();
        reject(new Error(`Failed to load: ${errorDescription} (${errorCode})`));
      });

      win.loadURL(url);
    } catch (err) {
      cleanup();
      reject(err);
    }
  });
}

module.exports = {
  fetchRenderedHtml,
  fetchAndExecute,
};
