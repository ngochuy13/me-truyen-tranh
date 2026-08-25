import 'package:shared_preferences/shared_preferences.dart';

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

  const MangaSource({
    required this.id,
    required this.label,
    required this.host,
    required this.description,
    this.hasBackend = false,
  });

  @override
  bool operator ==(Object other) => other is MangaSource && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

/// Đăng ký các nguồn có sẵn — danh sách đồng bộ với `REGISTRY` của app
/// Electron cũ (`electron/lib/connectors/index.js`, 61 site).
///
/// TODO(BE): hiện chỉ `mangadex` có backend thật trong Flutter. Các nguồn còn
/// lại là metadata-placeholder để hiển thị/ghi nhận lựa chọn; khi chọn chúng,
/// dữ liệu vẫn quay về MangaDex cho tới khi port scraper tương ứng.
abstract final class SourceRegistry {
  static const List<MangaSource> all = [
    MangaSource(
      id: 'mangadex',
      label: 'MangaDex',
      host: 'api.mangadex.org',
      description: 'Kho truyện tranh quốc tế (REST) — có bản lồng tiếng Việt.',
      hasBackend: true,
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
    ),
    MangaSource(
      id: 'mangafire',
      label: 'MangaFire',
      host: 'mangafire.to',
      description: 'Kho truyện tranh EN.',
    ),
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
    ),
    MangaSource(
      id: 'yurineko',
      label: 'Yurineko',
      host: 'yurinekoz.com',
      description: 'Truyện tranh bản Việt.',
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

  /// Các nguồn có backend chạy thật — đây là thứ UI cho người dùng chọn.
  static List<MangaSource> get supported =>
      all.where((s) => s.hasBackend).toList();

  /// Nguồn mặc định khi mở app lần đầu (chưa có lựa chọn lưu).
  static MangaSource get fallback {
    for (final s in supported) {
      if (s.id == 'truyenqq') return s;
    }
    return supported.first;
  }

  static MangaSource byId(String? id) {
    for (final s in supported) {
      if (s.id == id) return s;
    }
    return fallback;
  }
}

/// Nhớ nguồn đang chọn (shared_preferences).
class SourceStore {
  static const String _key = 'active_source';

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  static Future<void> write(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }
}
