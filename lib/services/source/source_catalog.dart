import 'source_catalog_entries.dart';

export 'source_catalog_entries.dart' show MangaSource;

/// Danh sách đăng ký đầy đủ các nguồn — đồng bộ với `REGISTRY` của app
/// Electron cũ (61 site). Chỉ nguồn `hasBackend: true` có backend thật;
/// số còn lại là metadata-placeholder để hiển thị/ghi nhận lựa chọn.
const sourceCatalog = <MangaSource>[
  ...sourceCatalogEntries,
  MangaSource(
    id: 'truyentuoitho',
    label: 'Truyen tuoi tho',
    host: 'truyentuoitho.com',
    description: 'Truyện tranh tuổi thơ Việt hoá.',
  ),
  MangaSource(
    id: 'pokemonspecial',
    label: 'PokemonSpecial',
    host: 'www.pokemonspecial.com',
    description: 'Truyện Pokemon đặc biệt.',
  ),
  MangaSource(
    id: 'tuthienbao',
    label: 'TuThienBao',
    host: 'tuthienbao.com',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'baozimh',
    label: 'Baozimh',
    host: 'www.baozimh.com',
    description: 'Manhua Trung Quốc (CN).',
  ),
  MangaSource(
    id: 'mangak',
    label: 'Mangak',
    host: 'mangak.site',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'mangavn',
    label: 'MangaVN',
    host: 'mangavn.forumotion.net',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'manhwatv',
    label: 'ManhwaTV',
    host: 'manhwatv6.com',
    description: 'Manhwa bản Việt.',
  ),
  MangaSource(
    id: 'rawkuma',
    label: 'RawKuma',
    host: 'rawkuma.net',
    description: 'Raw Nhật (JP).',
  ),
  MangaSource(
    id: 'vnnextstory',
    label: 'VnNext Story',
    host: 'vnnext-story.com',
    description: 'Truyện Việt hoá.',
  ),
  MangaSource(
    id: 'zettruyen',
    label: 'ZetTruyen',
    host: 'www.zettruyen.ink',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'bluelake',
    label: 'BlueLake',
    host: 'www.bluelakeaccelerator.com',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'toptruyenzone2',
    label: 'TopTruyenZone2',
    host: 'www.toptruyenzone10.com',
    description: 'Truyện tranh Việt hoá.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'idotoshi',
    label: 'Idotoshi',
    host: 'www.idotoshi.net',
    description: 'Web manga Nhật (JP).',
  ),
  MangaSource(
    id: 'truyenvn',
    label: 'TruyenVN',
    host: 'truyenvn.sbs',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'webtoons',
    label: 'Webtoons',
    host: 'www.webtoons.com',
    description: 'Webtoon chính thức (EN/KR).',
  ),
  MangaSource(
    id: 'mangapill',
    label: 'Mangapill',
    host: 'mangapill.com',
    description: 'Truyện tranh EN.',
  ),
  MangaSource(
    id: 'suicaodex',
    label: 'SuicaoDex',
    host: 'suicaodex.com',
    description: 'Truyện tranh bản Việt.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'xbato',
    label: 'xBato',
    host: 'xbato.co.uk',
    description: 'Truyện tranh EN đa thể loại.',
  ),
  MangaSource(
    id: 'hangtruyen',
    label: 'HangTruyen',
    host: 'www.hangtruyen.online',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'vivicomic',
    label: 'ViviComic',
    host: 'vivicomic.com',
    description: 'Truyện tranh bản Việt.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'vietmessenger',
    label: 'VietMessenger',
    host: 'vietmessenger.com',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'truyengihot',
    label: 'TruyenGiHot',
    host: 'truyengihot.org',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'nettruyengg',
    label: 'NetTruyenGG',
    host: 'nettruyen.gg',
    description: 'Truyện tranh Việt hoá.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'yurineko',
    label: 'Yurineko',
    host: 'yurinekoz.com',
    description: 'Truyện tranh bản Việt.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'kingofshojo',
    label: 'KingOfShojo',
    host: 'kingofshojo.com',
    description: 'Web manga Nhật (JP).',
  ),
  MangaSource(
    id: 'batcave',
    label: 'Batcave',
    host: 'batcave.biz',
    description: 'Truyện tranh EN đa thể loại.',
  ),
  MangaSource(
    id: 'happymh',
    label: 'HappyMH',
    host: 'm.happymh.com',
    description: 'Truyện tranh EN đa thể loại.',
  ),
  // 3 nguồn ẩn khỏi dropdown app Electron cũ (HIDDEN_CONNECTOR_IDS) — vẫn
  // đăng ký để giữ danh sách đầy đủ, backend chưa port sang Flutter.
  MangaSource(
    id: 'kenhsinhvien',
    label: 'KenhSinhVien',
    host: 'kenhsinhvien.vn',
    description: 'Truyện sinh viên Việt hoá.',
  ),
  MangaSource(
    id: 'latebooker',
    label: 'LatebookerZA',
    host: 'latebooker.co.za',
    description: 'Truyện tranh EN.',
  ),
  MangaSource(
    id: 'truyendex',
    label: 'Truyendex',
    host: 'truyendex.xyz',
    description: 'Hướng tới MangaDex clone (đang bảo trì).',
  ),
];
