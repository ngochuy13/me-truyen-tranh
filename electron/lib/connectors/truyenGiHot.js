/**
 * TruyenGiHot connector
 * Site: https://truyengihot.org
 * Backend: OTruyen API (otruyenapi.com)
 */
const service = require('../services/truyenGiHotService');
const { isOTruyenImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'TruyenGiHot';

module.exports = {
  id: 'truyengihot',
  label: LABEL,
  domain: 'https://truyengihot.org/',
  hostIncludes: ['truyengihot.org'],
  icon: getIconPath('truyengihot'),
  imageReferer: 'https://truyengihot.org/',
  isImageCdnHost: isOTruyenImageCdnHost,
  supportsApiFetch: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
