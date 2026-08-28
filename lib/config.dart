/// Cấu hình chung của app — nơi duy nhất cần "đổ" các khoá bên ngoài.
///
/// Vì app là serverless (12 nguồn scrape, không có backend riêng), xác thực
/// dùng thẳng **Firebase Identity Toolkit REST** chứ không qua class tầng trung
/// gian — nên API key của project Firebase là điểm duy nhất phải cấu hình.
abstract final class AppConfig {
  /// Web API key của project Firebase dùng để xác thực tài khoản (email/pass).
  ///
  /// Web API key là **public theo thiết kế** Firebase — nó nằm lộ trong mọi app
  /// client, chỉ dùng để định danh project chứ không phải bí mật. Để trống thì
  /// mọi lời gọi xác thực sẽ báo "chưa cấu hình" — đổ key vào đây là chạy.
  ///
  /// Cách tạo: Firebase Console → Project settings → General → Web API Key.
  static const String firebaseApiKey = '';
}
