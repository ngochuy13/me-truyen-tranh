import 'dart:io';

import 'package:flutter/foundation.dart';

import '../source/image_headers.dart';

/// Tải song song tối đa [downloadConcurrency] ảnh cùng lúc vào [dirPath],
/// gọi [onPage] với **số trang đã xong** sau mỗi trang.
///
/// Báo theo chỉ số trang thì sai: 4 worker chạy lệch nhau nên trang 5 xong
/// trước trang 2 và thanh tiến độ nhảy tới rồi giật lùi. [shouldCancel] được
/// kiểm tra giữa các trang — khi user xoá task (B4) thì worker dừng thật
/// thay vì tải nốt phần còn lại. [download] tách ra để test được pool mà
/// không cần mạng thật (giống cách `downloadImageHeaders` được test).
@visibleForTesting
int downloadConcurrency = 4;

Future<void> downloadPages(
  List<String> urls,
  String dirPath, {
  required void Function(int done) onPage,
  required bool Function() shouldCancel,
  required Future<void> Function(String url, File file) download,
}) async {
  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (true) {
      if (shouldCancel()) return;
      final i = next++;
      if (i >= urls.length) return;
      final file = File('$dirPath/$i.jpg');
      if (!await file.exists()) {
        await download(urls[i], file);
      }
      if (shouldCancel()) return;
      onPage(++done);
    }
  }

  await Future.wait([for (var w = 0; w < downloadConcurrency; w++) worker()]);
}

/// Header tải ảnh cho download — một số CDN chặn hotlink nên bắt buộc gửi
/// `Referer` đúng nguồn (giống reader/cover, đọc từ [ImageHeaders]). Tách hàm
/// thuần để test được — vùng download trước giờ không có test.
///
/// [referer] nếu truyền sẽ thắng giá trị toàn cục — dùng để **chốt referer
/// theo task** (F5): tải một chương phải giữ đúng referer của nguồn lúc enqueue,
/// không đọc lại giá trị toàn cục (có thể đã đổi nguồn giữa chừng → 403).
Map<String, String> downloadImageHeaders({String? referer}) {
  final r = referer ?? ImageHeaders.instance.referer.value;
  return r == null ? const {} : {'Referer': r};
}

/// Số lần thử tối đa cho MỘT URL — bản Electron cũ retry 3 lần/trang (R1).
const int maxDownloadAttempts = 3;

/// Chờ giữa các lần retry; đủ ngắn để test vẫn chạy dưới vài giây.
const Duration retryDelay = Duration(milliseconds: 150);

/// Lỗi do HTTP status != 200 trong lúc tải ảnh; [transient] quyết retry.
class HttpStatusException implements Exception {
  HttpStatusException(this.statusCode, this.url);
  final int statusCode;
  final String url;

  /// 5xx và 429 (rate-limit) là thoáng qua — retry được; 4xx khác là vĩnh viễn.
  bool get transient => statusCode >= 500 || statusCode == 429;

  @override
  String toString() => 'Lỗi tải ảnh $statusCode: $url';
}

/// Lỗi retry được không? Exception/timeout (không phải status HTTP) = nghi
/// mạng → có; status HTTP vĩnh viễn (qua [HttpStatusException]) → không.
bool _isRetryable(Object e) => e is! HttpStatusException || e.transient;

/// Thử [attempt] tối đa [maxDownloadAttempts] lần, chỉ retry lỗi thoáng qua
/// (exception/timeout, status ≥ 500 hoặc 429). Đã nhận value (đủ body) hoặc
/// lỗi vĩnh viễn thì dừng ngay; hết lượt vẫn lỗi thì ném lỗi cuối.
Future<T> retryDownload<T>(Future<T> Function() attempt) async {
  var left = maxDownloadAttempts;
  while (true) {
    try {
      return await attempt();
    } catch (e) {
      left--;
      if (left <= 0 || !_isRetryable(e)) rethrow;
    }
    await Future<void>.delayed(retryDelay);
  }
}
