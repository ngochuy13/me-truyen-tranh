const service = require('../services/mangakService');
const { MANGAK_IMAGE_REFERER, isMangakImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'Mangak';

module.exports = {
  id: 'mangak',
  label: LABEL,
  domain: 'https://mangak.site/',
  hostIncludes: ['mangak'],
  icon: getIconPath('mangak'),
  imageReferer: MANGAK_IMAGE_REFERER,
  isImageCdnHost: isMangakImageCdnHost,
  supportsApiFetch: false,
  requiresCookie: false,
  requiresAuthToken: false,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
