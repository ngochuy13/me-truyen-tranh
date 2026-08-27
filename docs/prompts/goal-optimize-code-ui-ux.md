# GOAL — Tối ưu code + UI + UX (dán nguyên khối)

> Chế độ **Goal**: chạy nhiều phiên liên tục tới khi **đạt hết gate**. Mỗi phiên đóng ≥1 mục backlog, ghi sổ, rồi tiếp.
> Sổ theo dõi: `docs/TONG-HOP-flutter.md`. Phát hiện UI/UX phụ: `docs/uiux-findings.md`.

---

**MỤC TIÊU:** đưa app **Mê Truyện Tranh** (Flutter) lên chuẩn **leader/senior đo được** — không bug im lặng, không hồi quy hiệu năng, có test cho thứ dễ vỡ, UI theo token — mà **không đổi hành vi parse/tải của bất kỳ nguồn nào**.

## Bối cảnh (đo 2026-08-27)
- Repo `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · nhánh nền **`main`** · code ở `lib/`.
- Flutter: `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`.
- Quy mô: **69 file `.dart` (~9.4k dòng)** · **43 file test** (~197 pass offline / 15 live skip) · registry **62 nguồn, 12 `hasBackend: true`**.
- 7 tab (`lib/main.dart`): Tải truyện · Mới cập nhật · Thư viện · Đóng gói · Ảnh trùng · Nguồn · Cài đặt. **Đóng gói / Ảnh trùng còn là vỏ.**
- Hạ tầng đã có, **tái dùng, không viết lại**: `TtlCache` (`services/ttl_cache.dart`), `DownloadManager` pool 4 trang + retry 3 (`services/download/`), `ImageHeaders` referer toàn cục, `SourceBackend` + `sourceCatalog`, `PersistFile` cho store, token màu/chữ ở `theme/tokens.dart`.
- GitNexus: **index có thể stale**. Vẫn chạy `impact` theo CLAUDE.md, nhưng **xác nhận blast radius bằng grep** trước khi tin.

## Gate (đạt hết = xong goal)
1. `flutter analyze` → **No issues**.
2. `flutter test` → xanh (suite offline mặc định; live chạy riêng `flutter test --tags live`).
3. `dart format .` → 0 file đổi.
4. **Không file nào trong `lib/` > 400 dòng** (hiện vượt: `home_page.dart` 404 → phải tách).
5. Backlog trong `docs/TONG-HOP-flutter.md` **không còn mục mở**; mỗi mục có bằng chứng (commit + kết quả 3 lệnh trên).

## Nợ đang mở (điểm xuất phát — tự xếp ưu tiên: sửa bug người dùng thấy > hiệu năng > cấu trúc)
- **UX-dl-02** — màn Tải truyện trống sau khởi động lại app (`DownloadManager.init()` không dựng task từ manifest).
- **F5** — Referer đọc toàn cục lúc tải từng ảnh, đổi nguồn giữa chừng ⇒ ảnh còn lại 403. Chốt referer theo task khi enqueue.
- **F2** — "Tải tất cả" tải chương **tuần tự** (`detail_page._downloadAll`), pool chỉ trong chương.
- **UX-cat-01 / UX-lib-03** — `notifyListeners()` mỗi trang tải + `HistoryStore.record` ghi cả file mỗi lần đổi trang ⇒ rebuild lướt Cài đặt/Thư viện khi đang đọc/tải.
- **U1–U4** — lỗi mạng hiện thô (`e.toString()`), ảnh reader lỗi không có retry, `_loadStats` không catch.
- **UI1–UI6** — màu hardcode bỏ qua token, `fontSize` cứng, vùng chạm < 48dp, bìa cố định 112×156.
- **yurineko** ảnh XOR + header `X-Ik` chưa có đường qua pipeline ảnh; **comick** 429 chưa throttle.
- `home_page.dart` 404 dòng.

## Cách làm mỗi mục
1. Chọn mục → ghi ⏳ vào sổ trước khi code.
2. Nhánh `opt/<slug>` từ `main`. Chạy `impact` cho mọi symbol sẽ sửa; grep xác nhận caller.
3. Sửa **nhỏ nhất đủ đúng**. Không refactor lan man, không đổi id nguồn, không thêm dependency.
4. Thứ gì dễ vỡ ⇒ có test (unit cho service/store, widget cho UI). Test chạm mạng ⇒ `tags: ['live']`.
5. Chạy đủ 3 gate → `detect_changes()` → commit message tiếng Việt `fix|perf|refactor(scope): ...`.
6. `git merge --ff-only` về `main`. Ghi ✅ + commit + số liệu vào sổ. Phát hiện ngoài phạm vi ⇒ ghi `docs/uiux-findings.md`, **không** tiện tay sửa.

## Cấm
- Đổi hành vi parse/URL/header của nguồn nào (đó là việc của loop nguồn).
- Sửa vỏ Đóng gói / Ảnh trùng thành tính năng thật (đó là research feature, không phải tối ưu).
- Tuyên bố "đạt gate" khi chưa dán output thật của 3 lệnh gate.
- Để code chết / comment-out / nhánh luôn-false.

## Kết thúc phiên
Dán: mục đã đóng, commit, output 3 gate, mục kế tiếp. Nếu gate 5 xong ⇒ ghi "🏁 GOAL ĐẠT <ngày>" đầu sổ và dừng.
