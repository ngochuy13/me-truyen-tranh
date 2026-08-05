/**
 * ZTruyen connector — ztruyen.io.vn
 * Frontend wrapper của OTruyen API. Không cần Cloudflare bypass.
 */
const service = require('../services/ztruyenService');
const { getIconPath } = require('./iconPath');

const LABEL = 'ZTruyen';

module.exports = {
  id: 'ztruyen',
  label: LABEL,
  domain: 'https://ztruyen.io.vn/',
  icon: getIconPath('ztruyen'),
  imageReferer: 'https://ztruyen.io.vn/',
  supportsApiFetch: true,

  async testConnection(activeDomain) {
    const base = activeDomain || 'https://ztruyen.io.vn';
    const url = `${base.replace(/\/$/, '')}/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu`;
    const res = await service.load(url);
    if (res && res.ok) {
      return { ok: true };
    }
    throw new Error(res.error || 'Failed to load test manga');
  },

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
