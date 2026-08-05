const service = require('../services/weebdexService');
const { WEEBDEX_IMAGE_REFERER, isWeebdexCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'WeebDex';

module.exports = {
  id: 'weebdex',
  label: LABEL,
  domain: 'https://weebdex.org/',
  icon: getIconPath('weebdex'),
  imageReferer: WEEBDEX_IMAGE_REFERER,
  isImageCdnHost: isWeebdexCdnHost,
  supportsApiFetch: true,

  load(url, options = {}) {
    const raw = String(options?.mangadexLanguage || 'vi').toLowerCase();
    let lang = 'vi';
    if (raw === 'en') lang = 'en';
    else if (raw === 'ja') lang = 'ja';
    return service.load(url, lang);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
