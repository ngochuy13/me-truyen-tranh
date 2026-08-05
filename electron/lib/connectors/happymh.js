/**
 * HappyMH (嗨皮漫画) — https://m.happymh.com/
 */
const service = require('../services/happymhService');
const { getIconPath } = require('./iconPath');
const { HAPPYMH_IMAGE_REFERER, isHappymhImageCdnHost } = require('../utils/connector/connectorReferer');

const LABEL = 'HappyMH';

module.exports = {
  id: 'happymh',
  label: LABEL,
  domain: 'https://m.happymh.com/',
  extraDomains: ['https://www.happymh.com/', 'https://happymh.com/'],
  hostIncludes: ['happymh.com'],
  icon: getIconPath('happymh'),
  imageReferer: HAPPYMH_IMAGE_REFERER,
  isImageCdnHost: isHappymhImageCdnHost,
  supportsApiFetch: true,
  requiresCookie: false,
  requiresFlareSolverr: false,

  async testConnection() {
    const res = await service.load('https://m.happymh.com/manga/mofashidexinniang');
    if (res && res.ok) {
      return { ok: true };
    }
    throw new Error(res?.error || 'Failed to load test manga');
  },

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
