# RESEARCH — Đề xuất tính năng mới (dán nguyên khối)

> Chế độ **Research, chỉ đọc**: không sửa `lib/`/`test/`. Đầu ra là **một file** `docs/research-feature-flutter-<ngày>.md` với 3–5 đề xuất **bám code thật**, đủ để một tick thi công cầm lên làm ngay.
> Đọc trước: research trước đó (`docs/research-feature-*.md`) để **không lặp** đề xuất đã có; `docs/uiux-findings.md` để biết nợ đang mở.

---

**MỤC TIÊU:** tìm tính năng làm **người đọc truyện** thấy khác biệt ngay, tận dụng hạ tầng đã có trong app, chi phí ≤ M cho mỗi đề xuất, nêu rõ chỗ dễ vỡ.

## Bối cảnh hiện tại (đo 2026-08-27)
- Flutter, 7 tab: Tải truyện · Mới cập nhật · Thư viện · Đóng gói · Ảnh trùng · Nguồn · Cài đặt. **Đóng gói / Ảnh trùng là vỏ chưa nối logic.**
- **12 nguồn có backend**, `MangaApi` là facade **một-nguồn-đang-chọn** — chưa gộp đa nguồn, chưa có health nguồn runtime, chưa fallback khi nguồn chết giữa chừng.
- Referer ảnh **đơn giá trị toàn cục** (`ImageHeaders`); yurineko cần XOR + `X-Ik` chưa nối pipeline; comick 429 chưa throttle.
- Đã có sẵn để tận dụng: `TtlCache`, `DownloadManager` (manifest + pool + retry + huỷ), `HistoryStore`/`LibraryStore` (ChangeNotifier + `PersistFile`), `findDuplicates` + `norm()` ở Ảnh trùng, `SourceBackend` thống nhất, reader có progress recorder debounce.
- Dependency: `http`, `html`, `cached_network_image`, `shared_preferences`, `path_provider`, `archive`, `file_picker`, `flutter_cache_manager`. **Ưu tiên không thêm package.**

## Cách research
1. Đọc `lib/main.dart`, `services/manga_api.dart`, `services/download/`, `services/storage/`, các `pages/*` — ghi bản đồ "đã có gì" ngắn (≤ 15 dòng) đầu file kết quả.
2. Dùng GitNexus `query`/`context` để tìm luồng liên quan; index có thể stale ⇒ xác nhận bằng grep.
3. Với mỗi ý tưởng, kiểm tra 3 câu: người đọc thấy gì? code nào đã có làm được 50%+? chỗ nào không có test?
4. Loại ý tưởng cần server riêng, tài khoản, hay lách tường trả phí/đăng nhập.

## Khuôn mỗi đề xuất (bắt buộc đủ 6 mục)
```
## Đề xuất N — <tên ngắn> (<nên làm trước / sau>)
- **Người đọc:** thấy/làm được gì, một-hai câu.
- **Đã có:** file:symbol tái dùng được (liệt kê cụ thể).
- **Sửa:** file mới/đổi, hàm mới, chỗ nối UI — đủ để chia tick.
- **Chi phí:** S / M / L (+ lý do một dòng).
- **Phụ thuộc:** package/mạng/quyền; nếu không có ghi "không".
- **Rủi ro:** chỗ 0 test, blast radius, hành vi nguồn có thể đổi.
```

## Gợi ý hướng chưa khai thác (tham khảo, không bắt buộc)
- Nối thật tab **Đóng gói** (CBZ từ manifest bằng `archive`) và **Ảnh trùng** (đã có `findDuplicates`).
- Gộp "Mới cập nhật" đa nguồn / health nguồn / "cùng truyện ở nguồn khác" — đã đề xuất 2026-08-26, chỉ nhắc lại nếu có góc mới.
- Đọc tiếp offline liền mạch: tự tải trước N chương kế theo lịch sử đọc.
- Thông báo chương mới cho truyện đang theo dõi (poll bằng `TtlCache` + `LibraryStore`).
- Pipeline header ảnh theo nguồn (mở khoá yurineko, chốt referer theo task).

## Đầu ra
- File `docs/research-feature-flutter-<ngày>.md`: bản đồ đã có → 3–5 đề xuất theo khuôn → **bảng xếp hạng** (giá trị / chi phí / rủi ro) → đề xuất **1 tick đầu tiên** cụ thể (nhánh, file, test).
- Cuối phiên dán: đường dẫn file + bảng xếp hạng. **Không commit code.**
