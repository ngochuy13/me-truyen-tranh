/**
 * OTruyen connector - API từ otruyenapi.com
 * Sites: https://otruyen.cc, https://truyenhay24h.net (cùng dùng OTruyen API)
 */
const service = require('../services/oTruyenService');
const { OTRUYEN_IMAGE_REFERER, isOTruyenImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'OTruyen';

module.exports = {
  id: 'otruyen',
  label: LABEL,
  domain: 'https://otruyen.cc/',
  extraDomains: ['https://otruyenapi.com/', 'https://truyenhay24h.net/'],
  icon: getIconPath('otruyen'),
  imageReferer: OTRUYEN_IMAGE_REFERER,
  isImageCdnHost: isOTruyenImageCdnHost,
  supportsApiFetch: true,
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