/**
 * Default Curated Test Manga URLs for Connectors
 * Used by testConnector(siteId) to test load() and downloadChapter()
 * against known-working manga URLs (especially for connectors without fetchLatestUpdates like antbyw).
 */
const DEFAULT_TEST_URLS = {
  weebdex: 'https://weebdex.org/title/1gxujbvdyj/hinamatsuri',
  truyendex: 'https://truyendex.xyz/nettrom/truyen-tranh/858e2de7-afba-4096-9aa7-1fccac0119c9',
  latebooker: 'https://latebooker.co.za/truyen-tranh/nga-lao-ma-than/',
  antbyw: 'https://www.antbyw.com/plugin.php?id=jameson_manhua&c=index&a=bofang&kuid=170651',
  baozimh: 'https://www.baozimh.com/comic/silingfashiwojishitianzai-mantudezhuyuanzhuheiniaoshe_rjogsq',
  batcave: 'https://batcave.biz/34138-new-titans-2026.html',
  bluelake: 'https://www.bluelakeaccelerator.com/truyen-tranh/ngoi-sao-am-thuc-michelin-star',
  chapvn: 'https://chap.vn/forums/128/',
  cmangax: 'https://cmangax18.com/album/van-trieu---pheromone-92981',
  comicdays: 'https://comic-days.com/episode/13932016480029480667',
  comick: 'https://comick.live/comic/00-lan-ke-qi-yuan',
  comix: 'https://comix.to/title/9058-frozen-wolf-fire-dragon',
  cuutruyen: 'https://hetcuutruyen.net/mangas/1775',
  dilib: 'https://dilib.vn/sat-thu-ve-vuon-sakamoto-days-7085.html',
  dtvebook: 'https://dtv-ebook.com.vn/than-dong-kiem-si_26874.html#google_vignette',
  foxtruyen: 'https://foxtruyen2.com/truyen-tranh/toan-cau-di-nang-bat-dau-thuc-tinh-tu-tieu-than-loi-55332.html',
  goctruyentranh: 'https://goctruyentranhvui31.com/truyen/onepunch-man',
  hangtruyen: 'https://www.hangtruyen.online/truyen-tranh/xuyen-thanh-tieu-muoi-cua-dai-lao-giau-mat',
  idotoshi: 'https://www.idotoshi.net/truyen-tranh/hoa-than-thanh-meo',
  kingofshojo: 'https://kingofshojo.com/manga/i-got-engaged-to-the-blind-duke/',
  luottruyen: 'https://luottruyen12.com/truyen-tranh/dai-quan-gia-la-ma-hoang-2844',
  luutrucuawibu: 'https://luutrucuawibu.blogspot.com/2026/01/one-punch-man-web-comic.html',
  mangaball: 'https://mangaball.net/title-detail/07c972f1-794b-4910-a996-19d591539411-6a4c7bb43f8c60610ae5c672/',
  mangadex: 'https://mangadex.org/title/45d563b6-b416-4ab3-b371-cad254b49d35/yokohamasen-doppelganger?tab=chapters',
  mangafire: 'https://mangafire.to/manga/ase-to-sekkenn.rjn5n',
  mangak: 'https://mangak.site/story/kingdom-vuong-gia-thien-ha',
  mangapill: 'https://mangapill.com/chapters/1694-10158000/higanjima-saigo-no-47-hiai-chapter-158',
  mangaplus: 'https://mangaplus.shueisha.co.jp/titles/1000001',
  mangavn: 'https://mangavn.forumotion.net/t15202-sekirei',
  manhuagui: 'https://m.manhuagui.com/comic/7580/',
  manhwatv: 'https://manhwatv6.com/truyen-tranh/snvtnovel-nguoi-bao-tro-cua-nh.html',
  minotruyen: 'https://minotruyenv5.xyz/comics/books/8755',
  moetruyen: 'https://moetruyen.net/manga/41-dau-bep-tru-danh',
  moe: 'https://truyen.moe/manga/1550-our-guild-s-idol',
  nettruyenar: 'https://nettruyenar.com/truyen-tranh/bach-luyen-thanh-than-1099',
  nettruyengg: 'https://nettruyen.gg/truyen-tranh/ma-thu-sieu-than',
  nettruyenviet: 'https://nettruyenviet10.com/truyen-tranh/dai-phung-da-canh-nhan',
  otakusic: 'https://otakusic.com/chi-tiet/ban-cung-lop',
  otruyen: 'https://otruyen.cc/truyen-tranh/ta-se-tro-thanh-than-minh',
  pokemonspecial: 'https://www.pokemonspecial.com/p/home.html',
  rawkuma: 'https://rawkuma.net/manga/bouken-ka-ni-narou-skill-board-de-dungeon-kouryaku/',
  sakamotodays: 'https://sakamotodaystruyen.com/',
  suicaodex: 'https://suicaodex.com/manga/1gxujbvdyj/hinamatsuri',
  toptruyentranh: 'https://toptruyentranh.org/ta-co-mot-son-trai/',
  toptruyenzone2: '/truyen-tranh/hoan-quan-hoi-quy-troc-phong-truy-nguyet/18649',
  truyentranhphapbi: 'https://www.truyentranhphapbi.com/search/label/Ng%E1%BB%99%20Kh%C3%B4ng',
  truyentuoitho: 'https://truyentuoitho.com/manga/duong-dan-den-khung-thanh/',
  truyengihot: 'https://truyengihot.org/truyen/xam-nhap-vao-truong-trung-hoc-tai-phiet',
  truyenqq: 'https://truyenqqko.com/truyen-tranh/nguoi-trung-doc-dac-cung-di-lam-22232',
  truyenqqvn: 'https://truyenqq.com.vn/thich-khach-than-cap-ta-chinh-la-bong-dem',
  truyenvn: 'https://truyenvn.sbs/truyen-tranh/thien-ma-quy-hoan/',
  tuthienbao: 'http://tuthienbao.com/forum/forumdisplay.php?f=209',
  vietmessenger: 'https://vietmessenger.com/comics/',
  vivicomic: 'https://vivicomic.com/truyen-tranh/hoang-nu-cosplay-nonfan',
  vnnextstory: 'https://vnnext-story.com/story/hiep-khach-giang-ho--658cf3ba68e54cf5b508f630',
  webtoons: 'https://www.webtoons.com/en/action/the-bad-son/list?title_no=6653',
  xbato: 'https://xbato.co.uk/manga/runaway-in-the-present',
  yurineko: 'https://yurinekoz.com/manga/cam-bay-thang-nu',
  zettruyen: 'https://www.zettruyen.top/truyen-tranh/the-fable-bi-mat-thu-ba',
  ztruyen: 'https://ztruyen.io.vn/truyen-tranh/rougo-ni-sonaete-isekai-de-8-manmai-no-kinka-wo-tamemasu',
  sachhayonline: 'https://www.sachhayonline.com/tua-sach/kingdom-vuong-gia-thien-ha',
  comicvn: 'https://comicvn19.net/than-binh-sang-th-686a3f7b9d18db3d374fb7b3.html',
  kenhsinhvien: 'https://kenhsinhvien.vn/',
  happymh: 'https://m.happymh.com/manga/mofashidexinniang',
};

function getDefaultTestUrl(siteId, currentDomain) {
  if (!siteId) return '';
  const key = String(siteId).toLowerCase();
  const url = DEFAULT_TEST_URLS[key];
  if (!url) return '';

  if (url.startsWith('/')) {
    if (currentDomain) {
      let base = currentDomain.startsWith('http') ? currentDomain : `https://${currentDomain}`;
      if (base.endsWith('/')) {
        base = base.slice(0, -1);
      }
      return base + url;
    }
  }
  return url;
}

module.exports = {
  DEFAULT_TEST_URLS,
  getDefaultTestUrl,
};
