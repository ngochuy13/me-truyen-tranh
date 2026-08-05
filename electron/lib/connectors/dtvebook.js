const service = require('../services/dtveBookService');
const { DTVEBOOK_IMAGE_REFERER } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'DTV Ebook';

module.exports = {
  id: 'dtvebook',
  label: LABEL,
  domain: 'https://dtv-ebook.com.vn/',
  icon: getIconPath('dtvebook'),
  imageReferer: DTVEBOOK_IMAGE_REFERER,
  supportsApiFetch: false,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
