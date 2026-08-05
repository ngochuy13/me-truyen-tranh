/**
 * LatebookerZA connector — latebooker.co.za
 */
const service = require('../services/latebookerService');
const { LATEBOOKER_IMAGE_REFERER, isLatebookerImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'LatebookerZA';

module.exports = {
  id: 'latebooker',
  label: LABEL,
  domain: 'https://latebooker.co.za/',
  icon: getIconPath('latebooker'),
  imageReferer: LATEBOOKER_IMAGE_REFERER,
  isImageCdnHost: isLatebookerImageCdnHost,
  supportsApiFetch: false,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
