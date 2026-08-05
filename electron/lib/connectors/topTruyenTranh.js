const service = require('../services/topTruyenTranhService');
const { TOPTRUYENTRANH_IMAGE_REFERER, isTopTruyenTranhImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'TopTruyenTranh';

module.exports = {
  id: 'toptruyentranh',
  label: LABEL,
  domain: 'https://toptruyentranh.org/',
  icon: getIconPath('toptruyentranh'),
  imageReferer: TOPTRUYENTRANH_IMAGE_REFERER,
  isImageCdnHost: isTopTruyenTranhImageCdnHost,
  supportsApiFetch: false,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
