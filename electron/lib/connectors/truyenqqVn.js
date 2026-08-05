/**
 * TruyenQQ.com.vn — site mới với cấu trúc HTML khác truyenqqno.com
 * YÊU CẦU FlareSolverr để bypass Cloudflare và render JavaScript
 */
const service = require('../services/truyenqqVnService');
const {
  TRUYENQQVN_IMAGE_REFERER,
  isTruyenQQImageCdnHost,
} = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'TruyenQQ.vn';

module.exports = {
  id: 'truyenqqvn',
  label: LABEL,
  domain: 'https://truyenqq.com.vn/',
  icon: getIconPath('truyenqqvn'),
  imageReferer: TRUYENQQVN_IMAGE_REFERER,
  isImageCdnHost: isTruyenQQImageCdnHost,
  supportsApiFetch: false,
  requiresFlare: true, // Đánh dấu yêu cầu FlareSolverr

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
