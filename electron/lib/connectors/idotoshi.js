/**
 * Idotoshi connector — idotoshi.net
 */
const service = require('../services/idotoshiService');
const {
  TRUYENQQNO_IMAGE_REFERER,
  isTruyenQQNoImageCdnHost,
} = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'Idotoshi';

module.exports = {
  id: 'idotoshi',
  label: LABEL,
  domain: 'https://www.idotoshi.net/',
  icon: getIconPath('idotoshi'),
  imageReferer: TRUYENQQNO_IMAGE_REFERER,
  isImageCdnHost: isTruyenQQNoImageCdnHost,
  supportsApiFetch: false,

  load(url, options) {
    return service.load(url, options);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
