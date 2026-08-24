const service = require('../services/cmangaxService');
const { CMANGAX_IMAGE_REFERER, isCMangaXImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'CMangaX';

module.exports = {
  id: 'cmangax',
  label: LABEL,
  domain: 'https://cmangax18.com/',
  /** Khớp cmangax*.com (cmangax16, cmangax17, ...) */
  hostIncludes: ['cmangax'],
  icon: getIconPath('cmangax'),
  imageReferer: CMANGAX_IMAGE_REFERER,
  isImageCdnHost: isCMangaXImageCdnHost,
  supportsApiFetch: false,
  hasLockedChapters: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
