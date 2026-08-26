import 'package:html/dom.dart' as dom;
import '../truyenqq/truyenqq_base.dart';

/// Nguồn FoxTruyen — subclass `TruyenQQBase`, chỉ override config khác
/// truyenqq: selector theo domain + search bắt buộc token CSRF.
class FoxTruyenBackend extends TruyenQQBase {
  FoxTruyenBackend({super.client})
    : super(mirrors: const ['https://foxtruyen2.com']);

  @override
  String get sourceLabel => 'FoxTruyen';

  @override
  String listPageSuffix(int page) => page > 1 ? '/trang-$page.html' : '';

  @override
  String get itemContainer => 'div.item_home';

  @override
  String get listingTitleSelector => 'a.book_name';

  @override
  String get listingCoverSelector => 'img[data-src]';

  @override
  String get listingLatestSelector => 'a.fs14.cl99';

  @override
  List<String> get detailTitleSelectors => const [
    'h1[itemprop="name"]',
    '.fx-info__title',
  ];

  @override
  String get detailCoverSelector => 'div.fx-cover img.fx-cover__img';

  @override
  List<String> get detailDescSelectors => const [
    '#fx-syn-text p',
    '.fx-synopsis__text p',
  ];

  @override
  String get chapterLinkSelector =>
      'ul.fx-chap-list li a.fx-chap-item__name, ul.fx-chap-list li a';

  @override
  String get chapterPageSelector =>
      'div.content_detail.content_detail_manga img.lazy';

  @override
  bool get searchNeedsToken => true;

  /// Mô tả nhà cung cấp thêm tiền tố `Title:` — strip khi lấy.
  @override
  String cleanDescription(String raw, String id) {
    final t = raw.trim();
    return t.startsWith('Title:') ? t.substring('Title:'.length).trim() : t;
  }

  /// Body search bắt buộc token CSRF lấy từ `input#csrf-token` trên homepage.
  @override
  Future<String> searchBody(String keyword) async {
    final token = await _csrfToken();
    return 'search=${Uri.encodeComponent(keyword)}'
        '&type=0&token=${Uri.encodeComponent(token)}';
  }

  Future<String> _csrfToken() async {
    final doc = await fetchDocument('/');
    return _tokenValue(doc);
  }

  static String _tokenValue(dom.Document doc) =>
      doc.querySelector('input#csrf-token')?.attributes['value'] ?? '';
}
