/**
 * Referer khi tải ảnh — khớp Java: ConnectorServicesImp.downloadFile(..., connector.getDomain(), ...).
 * Mỗi connector dùng domain trang làm Referer (TruyenQQ.java / CuuTruyen.java setDomain).
 */

const TRUYENQQNO_IMAGE_REFERER = 'https://truyenqqko.com/';
const TRUYENQQVN_IMAGE_REFERER = 'https://truyenqq.com.vn/';
const TRUYENQQ_IMAGE_REFERER = TRUYENQQVN_IMAGE_REFERER;
const CUUTRUYEN_IMAGE_REFERER = 'https://cuutruyen.net/';
const MANGADEX_IMAGE_REFERER = 'https://mangadex.org/';
const TRUYENDEX_IMAGE_REFERER = 'https://truyendex.xyz/';
const COMIX_IMAGE_REFERER = 'https://comix.to/';
const ANTBYW_IMAGE_REFERER = 'https://www.antbyw.com/';
const FOXTRUYEN_IMAGE_REFERER = 'https://foxtruyen2.com/';
const MANGAPLUS_IMAGE_REFERER = 'https://mangaplus.shueisha.co.jp/';
const COMICDAYS_IMAGE_REFERER = 'https://comic-days.com/';
const MINOTRUYEN_IMAGE_REFERER = 'https://minotruyenv5.xyz/';
const OTAKUSIC_IMAGE_REFERER = 'https://otakusic.com/';
const GOCTRUYENTRANH_IMAGE_REFERER = 'https://goctruyentranh.com/';
const COMICVN_IMAGE_REFERER = 'https://comicvn19.net/';
const MOETRUYEN_IMAGE_REFERER = 'https://moetruyen.net/';
const GOOGLE_DRIVE_IMAGE_REFERER = 'https://drive.google.com/';
const DTVEBOOK_IMAGE_REFERER = 'https://dtv-ebook.com.vn/';
const MANHUAGUI_IMAGE_REFERER = 'https://tw.manhuagui.com/';
const TOPTRUYENTRANH_IMAGE_REFERER = 'https://toptruyentranh.org/';
const CMANGAX_IMAGE_REFERER = 'https://cmangax18.com/';
const NETTRUYENVIET_IMAGE_REFERER = 'https://nettruyenviet10.com/';
const NETTRUYENGG_IMAGE_REFERER = 'https://nettruyen.gg/';
const NETTRUYENAR_IMAGE_REFERER = 'https://nettruyenar.com/';
const LUOTTRUYEN_IMAGE_REFERER = 'https://luottruyen16.com/';
const ZTRUYEN_IMAGE_REFERER = 'https://ztruyen.io.vn/';
const COMICK_IMAGE_REFERER = 'https://comick.live/';
const DILIB_IMAGE_REFERER = 'https://dilib.vn/';
const OTRUYEN_IMAGE_REFERER = 'https://otruyen.cc/';
const SAKAMOTODAYS_IMAGE_REFERER = 'https://sakamotodaystruyen.com/';
const CHAPVN_IMAGE_REFERER = 'https://chap.vn/';
const MANGABALL_IMAGE_REFERER = 'https://mangaball.net/';
const TRUYENTUOITHO_IMAGE_REFERER = 'https://truyentuoitho.com/';
const BAOZIMH_IMAGE_REFERER = 'https://www.baozimh.com/';
const KENHSINHVIEN_IMAGE_REFERER = 'https://kenhsinhvien.vn/';
const MANGAK_IMAGE_REFERER = 'https://mangak.site/';
const RAWKUMA_IMAGE_REFERER = 'https://rawkuma.net/';
const ZETTRUYEN_IMAGE_REFERER = 'https://www.zettruyen.ink/';
const BLUELAKE_IMAGE_REFERER = 'https://www.bluelakeaccelerator.com/';
const LATEBOOKER_IMAGE_REFERER = 'https://latebooker.co.za/';
const TOPTRUYENZONE2_IMAGE_REFERER = 'https://www.toptruyenzone10.com/';
const MANGAFIRE_IMAGE_REFERER = 'https://mangafire.to/';
const MANGAPILL_IMAGE_REFERER = 'https://mangapill.com/';
const SUICAODEX_IMAGE_REFERER = 'https://suicaodex.com/';
const XBATO_IMAGE_REFERER = 'https://xbato.co.uk/';
const KINGOFSHOJO_IMAGE_REFERER = 'https://kingofshojo.com/';
const HAPPYMH_IMAGE_REFERER = 'https://m.happymh.com/';

function isMangaFireImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('mangafire') || h.includes('mfcdn');
}

function isMangapillImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('mangapill') || h.includes('readdetectiveconan');
}

function isSuicaoDexImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('suicaodex.com') || h.includes('suicaodex.net');
}

function isXbatoImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('merrypsycho.xyz') || h.includes('xbato.co.uk');
}

function isKingOfShojoImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('kingofshojo');
}

function isHappymhImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('happymh.com') || h.endsWith('.happymh.com');
}

function isTruyenQQNoImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return (
    h === 'i.hinhhinh.com' ||
    h.endsWith('.hinhhinh.com') ||
    h === 'truyenvua.com' ||
    h.endsWith('.truyenvua.com') ||
    h.endsWith('.tintruyen.net')
  );
}

function isTruyenQQVnImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.endsWith('.cdn3t.com') || h === 'cdn3t.com';
}

function isTruyenQQImageCdnHost(hostname) {
  return isTruyenQQNoImageCdnHost(hostname) || isTruyenQQVnImageCdnHost(hostname);
}

function isCuuTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('cuutruyen') || h.includes('hetcuutruyen') || h.includes('nettrom') || h.includes('lrclib.net') || h.includes('backblazeb2.com');
}

function isMangadexCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('mangadex') || h.endsWith('.mangadex.network') || h.includes('mangadex.org');
}

function isTruyendexImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('truyendex') || h.includes('services.f-ck.me');
}

function isComixImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('comix.to') || h.includes('static.comix');
}

function isAntbywImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('antbyw');
}

function isFoxTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('foxtruyen');
}

function isMangaPlusImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return (
    h.includes('mangaplus') ||
    h.includes('shueisha') ||
    h.includes('jumpg-webapi') ||
    h.includes('jumpg-assets') ||
    h.includes('tokyo-cdn')
  );
}

function isComicDaysImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('comic-days') || h.includes('cloudfront') || h.includes('day-cdn');
}

function isMinotruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('minotruyen') || h.includes('cloudkk');
}

function isOtakusicImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('otakusic');
}

function isGocTruyenTranhImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return (
    h.includes('goctruyentranh') ||
    h.includes('goctruyentranhvui') ||
    h.includes('gtt-bk.pro') ||
    h.includes('gtt-bk')
  );
}

function isComicvnImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('comicvn');
}

function isMoeTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('moetruyen') || h.includes('truyen.moe');
}

function isDtvEbookImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('dtv-ebook');
}

function isManhuaguiImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.endsWith('.mhgui.com') || h.includes('mhgui') || h.endsWith('.hamreus.com') || h.includes('hamreus');
}

function isTopTruyenTranhImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  // Chỉ khớp toptruyentranh, không khớp otruyencdn (dùng cho ZTruyen)
  return h.includes('toptruyentranh');
}

function isZTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('otruyencdn') || h.includes('otruyenapi') || h.includes('ztruyen');
}

function isComickImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('comick') || h.includes('comicknew.pictures');
}

function isDilibImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('dilib');
}

function isCMangaXImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('cmangax') || h.includes('cmangapi');
}

function isNetTruyenArImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('nettruyenar') || h.includes('cloud-zzz.com') || h.includes('cloud-ccc.com');
}

function isNetTruyenGgSiteHost(hostname) {
  return String(hostname).toLowerCase().includes('nettruyen.gg');
}

function isNetTruyenGgImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return isNetTruyenGgSiteHost(hostname) || h.includes('kcgsbok');
}

function isNetTruyenVietImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  if (isNetTruyenArImageCdnHost(hostname)) return false;
  return h.includes('nettruyenviet') || h.includes('nettruyen') || h.includes('kcgsbok');
}

function isLuotTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('luottruyen') || h.includes('dichvucdn');
}

function isOTruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('otruyenapi') || h.includes('otruyencdn') || h.includes('otruyen.cc');
}

function isSakamotoDaysImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('sakamotodaystruyen');
}

function isChapVnImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('chap.vn');
}

function isMangaballImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('mangaball') || h.includes('bulbasaur.poke-black-and-white.net');
}

function isTruyenTuoiThoImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('truyentuoitho') || h.includes('resourcehub.shop');
}

function isBaozimhImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('bzcdn.net') || h.includes('baozimh') || h.includes('static-tw.baozimh');
}

function isKenhSinhVienImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h === 'kenhsinhvien.vn' || h.endsWith('.kenhsinhvien.vn');
}

function isMangakImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('mangak');
}

function isRawkumaChapterImageHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('kumacdn.club') || h.includes('kyut.dev');
}

function isZettruyenImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('zetimage.com') || h.includes('zettruyen');
}

function isBluelakeImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h.includes('bluelakeaccelerator');
}

function isLatebookerImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h === 'abc.newfeedcdn.site' || h.endsWith('.newfeedcdn.site');
}

function isTopTruyenZone2ImageCdnHost(hostname) {
  const h = String(hostname).toLowerCase();
  return h === 'anhvip.xyz' || h.endsWith('.anhvip.xyz');
}

/**
 * Trả về Referer tương ứng connector nếu URL ảnh thuộc CDN của site đó; không khớp → null.
 */
function getImageRefererForUrl(urlString) {
  let hostname = '';
  try {
    hostname = new URL(String(urlString).trim()).hostname.toLowerCase();
  } catch {
    return null;
  }
  if (!hostname) return null;
  if (isTruyenQQNoImageCdnHost(hostname)) return TRUYENQQNO_IMAGE_REFERER;
  if (isTruyenQQVnImageCdnHost(hostname)) return TRUYENQQVN_IMAGE_REFERER;
  if (isCuuTruyenImageCdnHost(hostname)) return CUUTRUYEN_IMAGE_REFERER;
  if (isMangadexCdnHost(hostname)) return MANGADEX_IMAGE_REFERER;
  if (isTruyendexImageCdnHost(hostname)) return TRUYENDEX_IMAGE_REFERER;
  if (isComixImageCdnHost(hostname)) return COMIX_IMAGE_REFERER;
  if (isAntbywImageCdnHost(hostname)) return ANTBYW_IMAGE_REFERER;
  if (isFoxTruyenImageCdnHost(hostname)) return FOXTRUYEN_IMAGE_REFERER;
  if (isMangaPlusImageCdnHost(hostname)) return MANGAPLUS_IMAGE_REFERER;
  if (isComicDaysImageCdnHost(hostname)) return COMICDAYS_IMAGE_REFERER;
  if (isMinotruyenImageCdnHost(hostname)) return MINOTRUYEN_IMAGE_REFERER;
  if (isOtakusicImageCdnHost(hostname)) return OTAKUSIC_IMAGE_REFERER;
  if (isGocTruyenTranhImageCdnHost(hostname)) return GOCTRUYENTRANH_IMAGE_REFERER;
  if (isComicvnImageCdnHost(hostname)) return COMICVN_IMAGE_REFERER;
  if (isMoeTruyenImageCdnHost(hostname)) return MOETRUYEN_IMAGE_REFERER;
  if (isDtvEbookImageCdnHost(hostname)) return DTVEBOOK_IMAGE_REFERER;
  if (isManhuaguiImageCdnHost(hostname)) return MANHUAGUI_IMAGE_REFERER;
  if (isTopTruyenTranhImageCdnHost(hostname)) return TOPTRUYENTRANH_IMAGE_REFERER;
  if (isCMangaXImageCdnHost(hostname)) return CMANGAX_IMAGE_REFERER;
  if (isNetTruyenArImageCdnHost(hostname)) return NETTRUYENAR_IMAGE_REFERER;
  if (isNetTruyenGgSiteHost(hostname)) return NETTRUYENGG_IMAGE_REFERER;
  if (isNetTruyenVietImageCdnHost(hostname)) return NETTRUYENVIET_IMAGE_REFERER;
  if (isLuotTruyenImageCdnHost(hostname)) return LUOTTRUYEN_IMAGE_REFERER;
  if (isZTruyenImageCdnHost(hostname)) return ZTRUYEN_IMAGE_REFERER;
  if (isComickImageCdnHost(hostname)) return COMICK_IMAGE_REFERER;
  if (isDilibImageCdnHost(hostname)) return DILIB_IMAGE_REFERER;
  if (isOTruyenImageCdnHost(hostname)) return OTRUYEN_IMAGE_REFERER;
  if (isSakamotoDaysImageCdnHost(hostname)) return SAKAMOTODAYS_IMAGE_REFERER;
  if (isChapVnImageCdnHost(hostname)) return CHAPVN_IMAGE_REFERER;
  if (isMangaballImageCdnHost(hostname)) return MANGABALL_IMAGE_REFERER;
  if (isTruyenTuoiThoImageCdnHost(hostname)) return TRUYENTUOITHO_IMAGE_REFERER;
  if (isBaozimhImageCdnHost(hostname)) return BAOZIMH_IMAGE_REFERER;
  if (isKenhSinhVienImageCdnHost(hostname)) return KENHSINHVIEN_IMAGE_REFERER;
  if (isMangakImageCdnHost(hostname)) return MANGAK_IMAGE_REFERER;
  if (isRawkumaChapterImageHost(hostname)) return RAWKUMA_IMAGE_REFERER;
  if (isZettruyenImageCdnHost(hostname)) return ZETTRUYEN_IMAGE_REFERER;
  if (isBluelakeImageCdnHost(hostname)) return BLUELAKE_IMAGE_REFERER;
  if (isLatebookerImageCdnHost(hostname)) return LATEBOOKER_IMAGE_REFERER;
  if (isTopTruyenZone2ImageCdnHost(hostname)) return TOPTRUYENZONE2_IMAGE_REFERER;
  if (isMangaFireImageCdnHost(hostname)) return MANGAFIRE_IMAGE_REFERER;
  if (isMangapillImageCdnHost(hostname)) return MANGAPILL_IMAGE_REFERER;
  if (isSuicaoDexImageCdnHost(hostname)) return SUICAODEX_IMAGE_REFERER;
  if (isXbatoImageCdnHost(hostname)) return XBATO_IMAGE_REFERER;
  if (isKingOfShojoImageCdnHost(hostname)) return KINGOFSHOJO_IMAGE_REFERER;
  if (isHappymhImageCdnHost(hostname)) return HAPPYMH_IMAGE_REFERER;
  if (hostname === 'drive.google.com' || hostname === 'docs.google.com') {
    return GOOGLE_DRIVE_IMAGE_REFERER;
  }
  return null;
}

module.exports = {
  TRUYENQQNO_IMAGE_REFERER,
  TRUYENQQVN_IMAGE_REFERER,
  TRUYENQQ_IMAGE_REFERER,
  CUUTRUYEN_IMAGE_REFERER,
  MANGADEX_IMAGE_REFERER,
  TRUYENDEX_IMAGE_REFERER,
  COMIX_IMAGE_REFERER,
  ANTBYW_IMAGE_REFERER,
  FOXTRUYEN_IMAGE_REFERER,
  MANGAPLUS_IMAGE_REFERER,
  COMICDAYS_IMAGE_REFERER,
  MINOTRUYEN_IMAGE_REFERER,
  OTAKUSIC_IMAGE_REFERER,
  GOCTRUYENTRANH_IMAGE_REFERER,
  COMICVN_IMAGE_REFERER,
  MOETRUYEN_IMAGE_REFERER,
  GOOGLE_DRIVE_IMAGE_REFERER,
  DTVEBOOK_IMAGE_REFERER,
  MANHUAGUI_IMAGE_REFERER,
  TOPTRUYENTRANH_IMAGE_REFERER,
  CMANGAX_IMAGE_REFERER,
  NETTRUYENVIET_IMAGE_REFERER,
  NETTRUYENGG_IMAGE_REFERER,
  NETTRUYENAR_IMAGE_REFERER,
  LUOTTRUYEN_IMAGE_REFERER,
  ZTRUYEN_IMAGE_REFERER,
  COMICK_IMAGE_REFERER,
  DILIB_IMAGE_REFERER,
  OTRUYEN_IMAGE_REFERER,
  SAKAMOTODAYS_IMAGE_REFERER,
  CHAPVN_IMAGE_REFERER,
  MANGABALL_IMAGE_REFERER,
  TRUYENTUOITHO_IMAGE_REFERER,
  BAOZIMH_IMAGE_REFERER,
  KENHSINHVIEN_IMAGE_REFERER,
  MANGAK_IMAGE_REFERER,
  RAWKUMA_IMAGE_REFERER,
  ZETTRUYEN_IMAGE_REFERER,
  BLUELAKE_IMAGE_REFERER,
  LATEBOOKER_IMAGE_REFERER,
  TOPTRUYENZONE2_IMAGE_REFERER,
  MANGAFIRE_IMAGE_REFERER,
  SUICAODEX_IMAGE_REFERER,
  isTruyenQQNoImageCdnHost,
  isTruyenQQVnImageCdnHost,
  isTruyenQQImageCdnHost,
  isCuuTruyenImageCdnHost,
  isMangadexCdnHost,
  isTruyendexImageCdnHost,
  isComixImageCdnHost,
  isAntbywImageCdnHost,
  isFoxTruyenImageCdnHost,
  isMangaPlusImageCdnHost,
  isComicDaysImageCdnHost,
  isMinotruyenImageCdnHost,
  isOtakusicImageCdnHost,
  isGocTruyenTranhImageCdnHost,
  isComicvnImageCdnHost,
  isMoeTruyenImageCdnHost,
  isDtvEbookImageCdnHost,
  isManhuaguiImageCdnHost,
  isTopTruyenTranhImageCdnHost,
  isCMangaXImageCdnHost,
  isNetTruyenVietImageCdnHost,
  isNetTruyenGgImageCdnHost,
  isNetTruyenArImageCdnHost,
  isLuotTruyenImageCdnHost,
  isZTruyenImageCdnHost,
  isComickImageCdnHost,
  isDilibImageCdnHost,
  isOTruyenImageCdnHost,
  isSakamotoDaysImageCdnHost,
  isChapVnImageCdnHost,
  isMangaballImageCdnHost,
  isTruyenTuoiThoImageCdnHost,
  isBaozimhImageCdnHost,
  isKenhSinhVienImageCdnHost,
  isMangakImageCdnHost,
  isRawkumaChapterImageHost,
  isZettruyenImageCdnHost,
  isBluelakeImageCdnHost,
  isLatebookerImageCdnHost,
  isTopTruyenZone2ImageCdnHost,
  isMangaFireImageCdnHost,
  MANGAPILL_IMAGE_REFERER,
  isMangapillImageCdnHost,
  isSuicaoDexImageCdnHost,
  XBATO_IMAGE_REFERER,
  isXbatoImageCdnHost,
  KINGOFSHOJO_IMAGE_REFERER,
  isKingOfShojoImageCdnHost,
  HAPPYMH_IMAGE_REFERER,
  isHappymhImageCdnHost,
  getImageRefererForUrl,
};
