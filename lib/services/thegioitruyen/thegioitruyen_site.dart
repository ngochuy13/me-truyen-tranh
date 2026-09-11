/// Cấu hình nguồn Thế Giới Truyện (`thegioitruyen.vn`) — WordPress riêng, engine
/// `tgt-*`. Gom mọi đường dẫn + selector ở một nơi: comment tại sao, không mô tả
/// lại cấu trúc (đã probe thật 2026-09-11).
///
/// Khác các nguồn khác ở chỗ:
/// 1. Ảnh chương đi qua **proxy nội bộ** `qq-img-proxy.php?host=..&src=..` — src
///     HTML-encoded (`&#038;` = `&`); parser phải dựa vào `html` để tự decode attr.
/// 2. Cover nằm trên 2 host khác nhau theo ngữ cảnh: listing/search dùng
///     `data.thegioitruyen.vn`, detail dùng chính `thegioitruyen.vn` — không nên
///     hardcode host, phải resolve theo href trả về.
/// 3. Trang `/truyen/` là archive sạch có phân trang `/truyen/page/N/`; trang chủ
///     (`/`) kèm khối "Sắp ra mắt" — không dùng làm listPath.
/// 4. Search là WordPress `/?s=<kw>` dùng markup `wp-block-post` (khác card listing);
///     phân trang search là `/page/N/?s=`.
abstract final class ThegioitruyenSite {
  /// Origin — mọi path nối vào đây.
  static const String origin = 'https://thegioitruyen.vn';

  /// Trang archive danh sách truyện (sạch, 28 card/trang, có phân trang).
  static const String listPath = '/truyen/';

  /// Hậu tố số trang cho list: `/truyen/page/N/` (trang 1 không có hậu tố).
  static String listPage(int page) =>
      page > 1 ? '/truyen/page/$page/' : listPath;

  /// Search — WordPress `/?s=<kw>`.
  static const String searchPath = '/';
  static const String searchParam = 's';

  /// Path chi tiết + danh sách chương của một truyện (`<slug>` = id).
  static String bookPath(String slug) => '/truyen/$slug/';
}

/// Selector riêng — tách khỏi site path để parser không phụ thuộc cấu trúc file.
abstract final class TgtSelectors {
  /// Item trên trang archive `/truyen/`: `div.tgt-card` trong `div.tgt-grid`.
  static const String card = 'div.tgt-grid > div.tgt-card';

  /// Link + tiêu đề trong card: `a.tgt-card-title`.
  static const String cardTitle = 'a.tgt-card-title';

  /// Ảnh bìa trong card: `a.tgt-card-thumb img`.
  static const String cardCover = 'a.tgt-card-thumb img';

  /// Chương mới nhất trong card.
  static const String cardLatest = 'span.tgt-card-chap > span';

  /// Item kết quả search: WordPress `article.wp-block-post`.
  static const String searchItem = 'article.wp-block-post, div.wp-block-post';

  /// Link + tiêu đề trong kết quả search: `h2.wp-block-post-title a`.
  static const String searchTitle = 'h2.wp-block-post-title a';

  /// Ảnh bìa trong kết quả search.
  static const String searchCover = 'figure.wp-block-post-featured-image img';

  /// Tiêu đề truyện trang chi tiết.
  static const String detailTitle = 'h1';

  /// Ảnh bìa trang chi tiết (chỉ lấy một).
  static const String detailCover = 'div.tgt-info-thumb img';

  /// Mô tả: `div.tgt-desc`.
  static const String detailDesc = 'div.tgt-desc';

  /// Link chương: `a.tgt-chapter-item`. Không lẫn nút `a.tgt-btn` ("Đọc từ
  /// đầu"/"Chapter mới nhất") vì chúng là class khác.
  static const String chapterLink = 'a.tgt-chapter-item';
  static const String chapterName = 'span.tgt-chap-name';

  /// Container ảnh trang đọc — scope hẹp, cấm quét cả trang.
  static const String readerPages = 'div.tgt-reader-pages';
  static const String readerImg = 'img';
}
