/**
 * Helper để resolve icon path cho connector.
 * Ưu tiên dùng local icon trong public/data/site-icons/
 * Tất cả icon được tải từ Google Favicon API (format PNG, 64x64)
 */

const ICON_MAP = {
  cuutruyen: 'cuutruyen.png',
  truyenqq: 'truyenqq.png',
  truyenqqvn: 'truyenqqvn.png',
  mangadex: 'mangadex.png',
  weebdex: 'weebdex.png',
  truyendex: 'truyendex.png',
  comix: 'comix.png',
  antbyw: 'antbyw.png',
  baozimh: 'baozimh.png',
  foxtruyen: 'foxtruyen.png',
  mangaplus: 'mangaplus.png',
  comicdays: 'comicdays.png',
  minotruyen: 'minotruyen.png',
  otakusic: 'otakusic.png',
  goctruyentranh: 'goctruyentranh.png',
  comicvn: 'comicvn.png',
  moetruyen: 'moetruyen.png',
  truyentranhphapbi: 'truyentranhphapbi.png',
  dtvebook: 'dtvebook.png',
  manhuagui: 'manhuagui.png',
  toptruyentranh: 'toptruyentranh.png',
  cmangax: 'cmangax.png',
  nettruyenviet: 'nettruyenviet.png',
  nettruyenar: 'nettruyenviet.png',
  luottruyen: 'luottruyen.png',
  ztruyen: 'ztruyen.png',
  comick: 'comick.png',
  dilib: 'dilib.png',
  luutrucuawibu: 'luutrucuawibu.png',
  otruyen: 'otruyen.png',
  sakamotodays: 'sakamotodays.png',
  pokemonspecial: 'pokemonspecial.png',
  chapvn: 'chapvn.png',
  mangaball: 'mangaball.png',
  mangafire: 'mangafire.png',
  truyentuoitho: 'truyentuoitho.png',
  tuthienbao: 'tuthienbao.png',
  kenhsinhvien: 'kenhsinhvien.png',
  mangak: 'mangak.png',
  mangavn: 'mangavn.png',
  manhwatv: 'manhwatv.png',
  rawkuma: 'rawkuma.png',
  vnnextstory: 'otruyen.png',
  zettruyen: 'zettruyen.png',
  bluelake: 'bluelake.png',
  latebooker: 'latebooker.png',
  toptruyenzone2: 'toptruyenzone2.png',
  idotoshi: 'idotoshi.png',
  truyenvn: 'truyenvn.png',
  webtoons: 'webtoons.png',
  mangapill: 'mangapill.png',
  suicaodex: 'weebdex.png',
  xbato: 'xbato.png',
  hangtruyen: 'hangtruyen.png',
  vivicomic: 'vivicomic.png',
  vietmessenger: 'vietmessenger.png',
  truyengihot: 'truyengihot.png',
  nettruyengg: 'nettruyengg.png',
  yurineko: 'yurineko.png',
  kingofshojo: 'kingofshojo.png',
  batcave: 'batcave.png',
  happymh: 'happymh.png',
};

/**
 * Trả về local path cho icon của connector.
 * @param {string} connectorId - ID của connector
 * @returns {string} - Path tương đối từ public/ (vd: 'data/site-icons/cuutruyen.png')
 */
function getIconPath(connectorId) {
  const filename = ICON_MAP[connectorId];
  if (!filename) return null;
  return `data/site-icons/${filename}`;
}

module.exports = { getIconPath };
