import 'source_capabilities.dart';

/// Mô tả một nguồn truyện (mirror `NovelSource` của me-truyen-chu).
class MangaSource {
  final String id;

  /// Khoá bền — không đổi sau khi phát hành (người dùng nhớ lựa chọn theo id).
  final String label;
  final String host;
  final String description;

  /// Nguồn có backend chạy thật trong Flutter hay chỉ là metadata-placeholder.
  /// Chỉ nguồn `true` mới được cho người dùng chọn — tránh chọn vào mà dữ liệu
  /// lặng lẽ quay về nguồn khác.
  final bool hasBackend;

  /// Khả năng của nguồn — UI dựa vào đây để hiện đúng điều khiển. Mặc định
  /// [SourceCapabilities] khởi tạo "làm được" các nguồn chung; nguồn đặc thù
  /// (đa ngôn ngữ, cùng tác giả…) tự khai khi cần.
  final SourceCapabilities capabilities;

  const MangaSource({
    required this.id,
    required this.label,
    required this.host,
    required this.description,
    this.hasBackend = false,
    this.capabilities = const SourceCapabilities(),
  });

  @override
  bool operator ==(Object other) => other is MangaSource && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

/// Nửa đầu registry — các nguồn được gộp vào `sourceCatalog`
/// bởi `source_catalog.dart` qua const spread để giữ file chính gọn.
const sourceCatalogEntries = <MangaSource>[
  MangaSource(
    id: 'mangadex',
    label: 'MangaDex',
    host: 'api.mangadex.org',
    description: 'Kho truyện tranh quốc tế (REST) — có bản lồng tiếng Việt.',
    hasBackend: true,
    capabilities: SourceCapabilities(
      sorting: true,
      statusFilter: true,
      lang: true,
      authorBrowse: true,
    ),
  ),
  MangaSource(
    id: 'truyenqq',
    label: 'TruyenQQ',
    host: 'truyenqqko.com',
    description: 'Truyện tranh Việt hoá, cập nhật nhanh.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'cuutruyen',
    label: 'CuuTruyen',
    host: 'cuutruyen.net',
    description: 'Đọc truyện tranh online miễn phí.',
  ),
  MangaSource(
    id: 'comix',
    label: 'Comix',
    host: 'comix.to',
    description: 'Truyện tranh EN đa dạng thể loại.',
  ),
  MangaSource(
    id: 'antbyw',
    label: 'Antbyw',
    host: 'www.antbyw.com',
    description: 'Manhua/manhwa bản Việt.',
  ),
  MangaSource(
    id: 'foxtruyen',
    label: 'FoxTruyen',
    host: 'foxtruyen2.com',
    description: 'Truyện tranh cập nhật hàng ngày.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'mangaplus',
    label: 'MangaPlus',
    host: 'mangaplus.shueisha.co.jp',
    description: 'Bản quyền chính thức của Shueisha (EN).',
  ),
  MangaSource(
    id: 'comicdays',
    label: 'ComicDays',
    host: 'comic-days.com',
    description: 'Web manga Nhật (JP).',
  ),
  MangaSource(
    id: 'minotruyen',
    label: 'Minotruyen',
    host: 'minotruyenv5.xyz',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'otakusic',
    label: 'Otakusic',
    host: 'otakusic.com',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'goctruyentranh',
    label: 'GocTruyenTranh',
    host: 'goctruyentranhvui31.com',
    description: 'Truyện tranh Việt hoá, cập nhật liên tục.',
  ),
  MangaSource(
    id: 'comicvn',
    label: 'ComicVN',
    host: 'comicvn19.net',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'moetruyen',
    label: 'MoeTruyen',
    host: 'moetruyen.net',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'truyentranhphapbi',
    label: 'Truyện Tranh Pháp Bỉ',
    host: 'www.truyentranhphapbi.com',
    description: 'Truyện tranh Pháp – Bỉ.',
  ),
  MangaSource(
    id: 'dtvebook',
    label: 'DTV Ebook',
    host: 'dtv-ebook.com.vn',
    description: 'Ebook & truyện chữ.',
  ),
  MangaSource(
    id: 'manhuagui',
    label: 'ManhuaGui',
    host: 'tw.manhuagui.com',
    description: 'Manhua Trung Quốc (TW/CN).',
  ),
  MangaSource(
    id: 'toptruyentranh',
    label: 'TopTruyenTranh',
    host: 'toptruyentranh.org',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'cmangax',
    label: 'CMangaX',
    host: 'cmangax18.com',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'nettruyenviet',
    label: 'NetTruyenViet',
    host: 'nettruyenviet10.com',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'nettruyenar',
    label: 'NetTruyenAR',
    host: 'nettruyenar.com',
    description: 'Truyện tranh Việt hoá.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'luottruyen',
    label: 'LuotTruyen',
    host: 'luottruyen16.com',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'ztruyen',
    label: 'ZTruyen',
    host: 'ztruyen.io.vn',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'comick',
    label: 'Comick',
    host: 'comick.live',
    description: 'Kho truyện tranh đa ngôn ngữ (EN).',
    hasBackend: true,
    capabilities: SourceCapabilities(
      sorting: true,
      statusFilter: true,
      lang: true,
    ),
  ),
  MangaSource(
    id: 'dilib',
    label: 'Dilib',
    host: 'dilib.vn',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'luutrucuawibu',
    label: 'LuuTruCuaWibu',
    host: 'luutrucuawibu.blogspot.com',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'otruyen',
    label: 'OTruyen',
    host: 'otruyen.cc',
    description: 'Truyện tranh Việt hoá.',
  ),
  MangaSource(
    id: 'truyenqqvn',
    label: 'TruyenQQ.vn',
    host: 'truyenqq.com.vn',
    description: 'Truyện tranh Việt hoá.',
    hasBackend: true,
  ),
  MangaSource(
    id: 'sakamotodays',
    label: 'SakamotoDaysTruyen',
    host: 'sakamotodaystruyen.com',
    description: 'Truyện Sakamoto Days bản Việt.',
  ),
  MangaSource(
    id: 'chapvn',
    label: 'Chap.vn',
    host: 'chap.vn',
    description: 'Truyện tranh bản Việt.',
  ),
  MangaSource(
    id: 'mangaball',
    label: 'MangaBall',
    host: 'mangaball.net',
    description: 'Truyện tranh multi-ngôn ngữ.',
    hasBackend: true,
    capabilities: SourceCapabilities(lang: true),
  ),
  MangaSource(
    id: 'mangafire',
    label: 'MangaFire',
    host: 'mangafire.to',
    description: 'Kho truyện tranh EN.',
  ),
  MangaSource(
    id: 'thegioitruyen',
    label: 'Thế Giới Truyện',
    host: 'thegioitruyen.vn',
    description: 'Truyện tranh Việt hoá, kho riêng engine tgt-.',
    hasBackend: true,
  ),
];
