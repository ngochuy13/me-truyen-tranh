const service = require('../services/truyendexService');
const { TRUYENDEX_IMAGE_REFERER, isTruyendexImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'Truyendex';

module.exports = {
  id: 'truyendex',
  label: LABEL,
  domain: 'https://truyendex.xyz/',
  icon: getIconPath('truyendex'),
  imageReferer: TRUYENDEX_IMAGE_REFERER,
  isImageCdnHost: isTruyendexImageCdnHost,
  supportsApiFetch: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
