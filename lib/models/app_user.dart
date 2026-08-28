/// Thông tin tài khoản người dùng đã đăng nhập (email/pass qua Firebase).
///
/// Model thuần dữ liệu. Vì app serverless không có backend riêng để lấy hồ sơ
/// phong phú (cấp độ, hạng, premium), các trường phụ được điền giá trị mặc định
/// hiền từ `FirebaseSession` — chỗ "trống" đợi tích hợp backend sau này.
class AppUser {
  final String id;
  final String name;
  final String email;
  final String? avatar;
  final int level;
  final String rank;
  final bool isPremium;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.avatar,
    required this.level,
    required this.rank,
    required this.isPremium,
  });

  /// Dựng một user đơn giản từ phiên Firebase. App serverless không có backend
  /// lấy hồ sơ phong phú nên chỉ điền được id; các trường phụ để mặc định hiền
  /// thiếu dữ liệu.
  factory AppUser.fromSession({required String localId, String email = ''}) {
    final name = localId.isEmpty ? 'Bạn' : localId;
    return AppUser(
      id: localId.isEmpty ? email : localId,
      name: name,
      email: email,
      avatar: null,
      level: 0,
      rank: '',
      isPremium: false,
    );
  }
}
