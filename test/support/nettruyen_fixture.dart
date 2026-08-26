import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML/JSON mẫu cho engine NetTruyen — cắt theo đúng cấu trúc thật của
/// `nettruyen.gg` / `nettruyenar.com` (đã probe 2026-08-25), chỉ rút gọn phần
/// không ảnh hưởng selector. Không test nào ở đây chạm mạng.

/// Trang danh sách: `src` cố tình là placeholder `thumb-default.jpg` — URL bìa
/// thật chỉ nằm ở `data-original`.
String listingHtml(int count) {
  final items = List.generate(count, (i) {
    final n = i + 1;
    return '''
    <div class="item">
      <figure class="clearfix">
        <div class="image"><a href="/truyen-tranh/truyen-$n-10$n" title="Truyện $n">
          <img class="image-thumb lazyload" src="/assets/images/thumb-default.jpg"
               data-original="https://cdn.test/anh/truyen-$n.jpg" alt="Truyện $n"></a></div>
        <figcaption>
          <h3><a href="/truyen-tranh/truyen-$n-10$n" title="Truyện $n">Truyện $n</a></h3>
          <ul class="comic-item">
            <li class="chapter"><a href="/truyen-tranh/truyen-$n-10$n/chuong-${n * 7}">Chương ${n * 7}</a></li>
            <li class="chapter"><a href="/truyen-tranh/truyen-$n-10$n/chuong-${n * 7 - 1}">Chương ${n * 7 - 1}</a></li>
          </ul>
        </figcaption>
      </figure>
    </div>''';
  }).join('\n');
  return '<html><body><div class="items"><div class="row">$items</div></div></body></html>';
}

/// Trang chi tiết. [gOpts] = có nhúng `gOpts.comicId` hay không (nettruyenar
/// bắt buộc, nettruyen.gg không cần).
String detailHtml({
  String slug = 'bach-luyen-thanh-than',
  String comicId = '1099',
  bool gOpts = true,
  int domChapters = 20,
}) {
  final rows = List.generate(domChapters, (i) {
    final n = domChapters - i; // trang liệt kê mới trước
    return '<li class="row"><div><a href="/truyen-tranh/$slug/chuong-$n">Chương $n</a></div></li>';
  }).join();
  final opts = gOpts
      ? "<script>var gOpts = {}; gOpts.comicSlug = '$slug'; "
            "gOpts.comicId = '$comicId'; gOpts.chapterId = '0';</script>"
      : '<script>var gOpts = {}; gOpts.readType = 1;</script>';
  return '''
<html><head><meta property="og:image" content="https://cdn.test/og/$slug.jpg"></head>
<body>
  $opts
  <article id="item-detail">
    <h1 class="title-detail">Bách Luyện Thành Thần</h1>
    <div class="detail-info"><div class="col-image">
      <img class="image-thumb" src="https://cdn.test/bia/$slug.jpg" alt="bìa"></div></div>
    <div class="detail-content"><h3>Nội dung</h3><div class="shortened">Mô tả truyện thử.</div></div>
  </article>
  <div id="nt_listchapter"><nav><ul>$rows</ul></nav></div>
</body></html>''';
}

/// API chương — mới trước, đúng thứ tự site trả về.
String chapterListJson(int count) => jsonEncode({
  'status': 200,
  'data': List.generate(count, (i) {
    final n = count - i;
    return {
      'chapter_id': 900000 + n,
      // Trả không nhất quán y như thật: chương mới dùng `chapter-`, chương cũ
      // dùng `chuong-`. Đó là lý do URL phải dựng từ `chapter_num`.
      'chapter_slug': n > count ~/ 2 ? 'chapter-$n' : 'chuong-$n',
      'chapter_name': 'Chương $n',
      'chapter_num': n,
      'image_num': 19,
    };
  }),
});

/// Trang đọc — dựng đúng cái bẫy đã bắt được: JSON-LD và `div.page-chapter`
/// (đường đi của bản Electron cũ) cùng chỉ có **3** URL, còn 19 trang thật chỉ
/// nằm ở `.reading-detail`. Ba nguồn cùng khác rỗng nên test phải phân biệt
/// được 3 với 19, không chỉ "rỗng hay không".
String readerHtml({int images = 19, bool jsonLd = true}) {
  const decoyUrls = [
    'https://cdn.test/ld/1.jpg',
    'https://cdn.test/ld/2.jpg',
    'https://cdn.test/ld/3.jpg',
  ];
  final imgs = List.generate(
    images,
    (i) =>
        '<img class="lozad" data-src="https://cdn.test/trang/${i + 1}.jpg" '
        'data-sv1="https://sv1.test/trang/${i + 1}.jpg" '
        'data-sv2="https://sv2.test/trang/${i + 1}.jpg" alt="trang ${i + 1}">',
  ).join('\n');
  final decoy = decoyUrls.map((u) => '<img src="$u">').join();
  final ld = jsonLd
      ? '<script type="application/ld+json">'
            '${jsonEncode({'@type': 'ImageObject', 'image': decoyUrls})}'
            '</script>'
      : '';
  return '''
<html><body>
  $ld
  <div class="page-chapter">$decoy</div>
  <div class="reading-detail box_doc">$imgs</div>
</body></html>''';
}

/// Router chung cho cả hai nguồn: ghi lại mọi URL đã gọi rồi trả HTML/JSON mẫu.
/// Phân biệt trang chi tiết với trang đọc bằng số đoạn sau `/truyen-tranh/`.
MockClient netTruyenClient({
  required List<Uri> calls,
  int listItems = 3,
  int chapters = 1325,
  int pageImages = 19,
  bool jsonLd = true,
  bool gOpts = true,
  int chapterListStatus = 200,
}) => MockClient((req) async {
  calls.add(req.url);
  final path = req.url.path;
  http.Response ok(String body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(body), status);

  if (path.contains('ChapterList')) {
    if (chapterListStatus >= 300) {
      return ok(
        '{"status":$chapterListStatus,"message":"err"}',
        chapterListStatus,
      );
    }
    return ok(chapterListJson(chapters));
  }
  if (path.startsWith('/truyen-tranh/')) {
    final segs = path.split('/').where((s) => s.isNotEmpty).toList();
    return ok(
      segs.length > 2
          ? readerHtml(images: pageImages, jsonLd: jsonLd)
          : detailHtml(gOpts: gOpts),
    );
  }
  return ok(listingHtml(listItems));
});
