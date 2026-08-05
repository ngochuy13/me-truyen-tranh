/**
 * LuotTruyen connector — luottruyen*.com / luottruyen*.vn / ...
 * Site truyện tranh Việt Nam, yêu cầu cookie đăng nhập để đọc chapter.
 * Domain được detect tự động từ URL nên không cần cập nhật khi site đổi số/TLD.
 */
const service = require('../services/luotTruyenService');
const { isLuotTruyenImageCdnHost } = require('../utils/connector/connectorReferer');
const { getIconPath } = require('./iconPath');

const LABEL = 'LuotTruyen';

module.exports = {
  id: 'luottruyen',
  label: LABEL,
  domain: 'https://luottruyen12.com/', // default domain for display; actual requests use URL's domain
  hostIncludes: ['luottruyen'],
  requiresCookie: true,
  icon: getIconPath('luottruyen'),
  // imageReferer is derived dynamically from the active session domain in the service
  imageReferer: null,
  isImageCdnHost: isLuotTruyenImageCdnHost,
  supportsApiFetch: false,

  async testConnection(activeDomain) {
    const base = activeDomain || 'https://luottruyen12.com';
    const url = `${base.replace(/\/$/, '')}/truyen-tranh/dai-quan-gia-la-ma-hoang-2844`;
    const res = await service.load(url);
    if (res && res.ok) {
      return { ok: true };
    }
    throw new Error(res.error || 'Failed to load test manga');
  },

  load(url) {
    return service.load(url);
  },

  downloadChapter(payload) {
    return service.downloadChapter(payload, LABEL);
  },
};
