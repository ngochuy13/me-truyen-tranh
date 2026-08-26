import 'truyenqq_base.dart';

/// Nguồn TruyenQQ — subclass của engine tham số hoá `TruyenQQBase`. Chỉ khai
/// báo mirrors + giữ nguyên mọi config mặc định (selector, search không token,
/// chương mới-trước) nên hành vi y hệt trước khi tách engine.
class TruyenQQBackend extends TruyenQQBase {
  TruyenQQBackend({super.client, List<String>? mirrors})
    : super(
        mirrors:
            mirrors ??
            const ['https://truyenqqko.com', 'https://truyenqqno.com'],
      );
}
