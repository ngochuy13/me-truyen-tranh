const service = require('../services/foxTruyenService');
const { FOXTRUYEN_IMAGE_REFERER, isFoxTruyenImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'FoxTruyen';

module.exports = {
  id: 'foxtruyen',
  label: LABEL,
  domain: 'https://foxtruyen2.com/',
  extraDomains: ['https://foxtruyen.com/'],
  icon: getIconPath('foxtruyen'),
  imageReferer: FOXTRUYEN_IMAGE_REFERER,
  isImageCdnHost: isFoxTruyenImageCdnHost,
  supportsApiFetch: false,
  supportsLatestUpdates: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },

  fetchLatestUpdates(options) {
    return service.fetchLatestUpdates(options || {});
  },
};
