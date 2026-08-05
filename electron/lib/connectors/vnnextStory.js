/**
 * VnNextStory connector
 * Site: https://vnnext-story.com
 * Backend: OTruyen API (otruyenapi.com)
 */
const service = require('../services/vnnextStoryService');
const { OTRUYEN_IMAGE_REFERER, isOTruyenImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'VnNext Story';

module.exports = {
  id: 'vnnextstory',
  label: LABEL,
  domain: 'https://vnnext-story.com/',
  hostIncludes: ['vnnext-story'],
  icon: getIconPath('vnnextstory'),
  imageReferer: OTRUYEN_IMAGE_REFERER,
  isImageCdnHost: isOTruyenImageCdnHost,
  supportsApiFetch: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
