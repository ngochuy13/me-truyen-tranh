/// Khả năng của một nguồn (mirror `SourceCapabilities` của me-truyen-chu).
///
/// Mặc định "làm được"; nguồn thiếu gì tắt cờ đó. UI dựa vào đây để ẩn/hiện
/// điều khiển đúng khả năng thật của nguồn — tránh đưa ra nút bấm mà nguồn
/// trả về rỗng/sai. Riêng [search] mặc định `true` vì mọi nguồn có backend đều
/// cần tìm kiếm để điều hướng, nên giờ chưa nguồn nào tắt — để nhánh lọc theo
/// khả năng được sinh ra đã, không phải chờ tới lúc mới thêm nguồn.
class SourceCapabilities {
  /// Tìm truyện theo từ khoá.
  final bool search;

  /// Có nhiều hơn một kiểu sắp xếp để người dùng chọn.
  final bool sorting;

  /// Lọc theo thể loại (genres).
  final bool genreFilter;

  /// Lọc theo trạng thái (đang ra / hoàn thành).
  final bool statusFilter;

  /// Tra truyện cùng tác giả (dòng "Cùng tác giả" ở chi tiết).
  final bool authorBrowse;

  /// Đổi ngôn ngữ nội dung (chỉ nguồn đa ngữ như MangaDex).
  final bool lang;

  const SourceCapabilities({
    this.search = true,
    this.sorting = false,
    this.genreFilter = false,
    this.statusFilter = false,
    this.authorBrowse = false,
    this.lang = false,
  });

  /// Có ít nhất một điều khiển lọc hoạt động không phải trường hợp tầm thường.
  bool get hasAnyExtra =>
      sorting || genreFilter || statusFilter || authorBrowse || lang;
}
