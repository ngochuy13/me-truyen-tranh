/// Lỗi có thông điệp thân thiện để hiển thị cho người dùng.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Cách sắp xếp danh sách truyện (MangaDex `order[...]`).
enum MangaSort {
  latestUpdated('Mới cập nhật', 'latestUploadedChapter'),
  followedCount('Đọc nhiều', 'followedCount'),
  rating('Đánh giá cao', 'rating'),
  year('Mới phát hành', 'year'),
  title('A → Z', 'title');

  const MangaSort(this.label, this.key);
  final String label;
  final String key;

  /// 1 chiều so sánh — theo mức độ quan trọng của kiểu.
  bool get desc =>
      this == MangaSort.title ? false : true;
}

/// Trạng thái truyện.
enum MangaStatus {
  all('Tất cả', null),
  ongoing('Đang ra', 'ongoing'),
  completed('Hoàn thành', 'completed');

  const MangaStatus(this.label, this.value);
  final String label;
  final String? value;
}

/// Ngôn ngữ hiển thị nội dung.
enum MangaLang {
  vi('Tiếng Việt', 'vi'),
  en('Tiếng Anh', 'en'),
  both('Tất cả', null);

  const MangaLang(this.label, this.code);
  final String label;
  final String? code;
}

/// Bộ lọc màn hình Home.
class MangaFilter {
  final MangaSort sort;
  final MangaStatus status;
  final MangaLang lang;

  const MangaFilter({
    this.sort = MangaSort.latestUpdated,
    this.status = MangaStatus.all,
    this.lang = MangaLang.vi,
  });

  MangaFilter copyWith({
    MangaSort? sort,
    MangaStatus? status,
    MangaLang? lang,
  }) {
    return MangaFilter(
      sort: sort ?? this.sort,
      status: status ?? this.status,
      lang: lang ?? this.lang,
    );
  }

  /// Có điều khiển lọc nào đang khác mặc định không (để báo "đang lọc").
  bool get isFiltered =>
      status != MangaStatus.all || lang != MangaLang.vi;
}

/// Trạng thái tải dữ liệu chung cho một list.
enum LoadStatus { loading, ready, empty, error }
