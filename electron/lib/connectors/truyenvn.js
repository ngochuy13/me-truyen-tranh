/**
 * TruyenVN connector — truyenvn.sbs
 */
const service = require('../services/truyenvnService');
const { getIconPath } = require('./iconPath');

const LABEL = 'TruyenVN';

module.exports = {
  id: 'truyenvn',
  label: LABEL,
  domain: 'https://truyenvn.sbs/',
  hostIncludes: ['truyenvn.sbs'],
  icon: getIconPath('truyenvn'),
  imageReferer: 'https://truyenvn.sbs/',
  supportsApiFetch: false,

  load(url, options) {
    return service.load(url, options);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
