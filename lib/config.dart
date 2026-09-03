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

  // ----- Đồng bộ nhiều máy -----
  //
  // KHÔNG dùng chung [firebaseApiKey] ở trên: đó là chỗ cho tài khoản của
  // nguồn, còn đây là project riêng chỉ chứa duy nhất collection `sync` với
  // các blob đã mã hoá. Tách hai khoá ra thì bật/tắt cái này không đụng cái
  // kia — y như `me-truyen-chu`.
  //
  // Dùng chung project với `me-truyen-chu`: cùng một người dùng, cùng một
  // Firestore Rules đã publish, và hai app **không thể** đụng dữ liệu của nhau
  // vì docId dẫn ra từ tiền tố riêng của từng app (xem `SyncCode._docDomain`).
  //
  // Web API key của Firebase là public theo thiết kế (nằm sẵn trong mọi bản
  // build). Cái giữ an toàn là Firestore Rules + độ dài mã đồng bộ, không phải
  // việc giấu key.

  /// Web API key của project đồng bộ (Identity Toolkit + Firestore REST).
  static const String syncApiKey = 'AIzaSyDMhdI4N-Bl7ZqjukfqmVu0YcbzgD2bBPA';

  /// Project id — nằm trong URL Firestore REST.
  static const String syncProjectId = 'me-truyen-chu';
}
