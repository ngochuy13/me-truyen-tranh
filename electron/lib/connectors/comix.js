const service = require('../services/comixService');
const { COMIX_IMAGE_REFERER, isComixImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'Comix';

module.exports = {
  id: 'comix',
  label: LABEL,
  domain: 'https://comix.to/',
  icon: getIconPath('comix'),
  imageReferer: COMIX_IMAGE_REFERER,
  isImageCdnHost: isComixImageCdnHost,
  supportsApiFetch: true,

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
