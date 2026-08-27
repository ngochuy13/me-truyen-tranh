# LOOP — Soi UI / UX / hiệu năng (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Loop** / `/loop`. Mỗi tick là một mẻ độc lập, phải tự đọc lại state.
> Khác prompt GOAL: GOAL chạy theo backlog cho sẵn tới khi đạt gate. **Loop này phải TỰ TÌM RA việc** — soi một vùng của app, tìm lỗi thật, ghi sổ, và sửa những cái rẻ.

---

**NHIỆM VỤ MỖI TICK:** soi **một vùng** của app Flutter theo ba lăng kính **UI · UX · hiệu năng**, tìm ra vấn đề **có bằng chứng**, ghi vào sổ phát hiện, và **sửa luôn những cái rẻ**.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · **nhánh `main`** · code Flutter ở `lib/` ngay tại root.
**Flutter:** `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`
**Quy mô (2026-08-25):** 37 file `.dart` (~5.1k dòng), 10 màn trong `lib/pages/`, 6 widget dùng chung.

## ⚠️ Hai điều phải biết trước

1. **`ARCHITECTURE.md` là tài liệu app Electron cũ** — bản đó đã bị thay hẳn bằng Flutter, code chỉ còn trong lịch sử git (`a84aaf8` trở về trước). Dùng nó làm **spec đối chiếu UX của bản gốc** ("bản cũ có nút huỷ, bản này chưa"), **không** phải bản đồ code hiện tại. Tuyệt đối không đi sửa file `.ts/.js`.
2. **Có thể có agent GOAL đang chạy song song.** Trước khi sửa bất cứ gì, đọc `docs/TONG-HOP-flutter.md` và **né các mục GOAL đang mở** (hiện: **B1** Referer khi tải, **B2** progress nhảy lùi, **B3** `duplicates_page` stale closure, **B4** không huỷ được tải, **T1** live test không tag, **T2** thiếu test, **R1** không retry, **S1** file > 400 dòng, **X1** doc lệch). **Trùng mục = xung đột merge, bỏ công.** Thấy vùng nào GOAL đang cầm thì chỉ **ghi nhận**, không sửa.

## Bước 1 — Nạp lại trí nhớ (bắt buộc)

- `docs/uiux-findings.md` — **sổ phát hiện tích luỹ** (mọi tick dùng chung, không theo ngày). Chưa có thì tick này tạo. Mỗi dòng: `ID · vùng · lăng kính · mô tả · file:line · nặng/nhẹ · chi phí · trạng thái`.
  **Trước khi ghi phát hiện mới, `grep` vùng + file trong sổ** — đã có rồi thì đừng ghi lại.
- `docs/research-loop-uiux-<YYYY-MM-DD>.md` — nhật ký tick trong ngày (tick này append vào).
- `docs/TONG-HOP-flutter.md` — GOAL đã đóng gì. **Đã đóng thì đừng "phát hiện lại"**, hiện gồm: `PageController` trong `build` (P1), danh sách chương lazy (P2), trần decode bìa (P3), `Semantics` reader + tooltip 5 nút (A1), `TtlCache` cho API (U2), pool 4 luồng tải trang (D1), tách `source_catalog` (D2).
- `lib/theme/tokens.dart` (`AppPalette`/`AppSpace`/`AppControl`), `lib/utils/responsive.dart` (`Breakpoints`, `storyColumns`), `lib/widgets/status_views.dart` (`LoadingView`/`ErrorView`/`EmptyView`).

## Bước 2 — Chọn vùng (1 vùng/tick, xoay vòng)

Chọn vùng **lâu nhất chưa soi** theo sổ. Không có sổ → bắt đầu từ đầu bảng.

| # | Vùng | File chính |
|---|------|-----------|
| 1 | Mới cập nhật (Home) | `pages/home_page.dart` (392) |
| 2 | Chi tiết truyện | `pages/detail_page.dart` (441) |
| 3 | Reader | `pages/reader_page.dart` (343) |
| 4 | Nguồn (Plugin) — chọn nguồn có backend | `pages/plugins_page.dart` + `services/source/*` (không còn màn Catalog; nguồn chọn ở Plugin) |
| 5 | Thư viện | `pages/library_page.dart` + `services/storage/library_store.dart` |
| 6 | Tải truyện | `pages/downloads_page.dart` + `services/download/download_manager.dart` |
| 7 | Đóng gói | `pages/package_page.dart` |
| 8 | Ảnh trùng | `pages/duplicates_page.dart` |
| 9 | Plugin + Cài đặt | `pages/plugins_page.dart`, `pages/settings_page.dart` |
| 10 | Vỏ + widget dùng chung | `main.dart`, `widgets/`, `theme/` |

**Một vùng một tick.** Ôm ba vùng rồi soi hời hợt cả ba là hỏng — thà soi kỹ một vùng.

## Bước 3 — Soi theo ba lăng kính, mỗi phát hiện phải có `file:line`

### Lăng kính HIỆU NĂNG
- Việc nặng chạy trong `build()`: sort / filter / group / đọc file / `jsonDecode`. (**Đã dính**: `duplicates_page` group mỗi build.)
- Danh sách/lưới không lazy: `ListView(children:)` hoặc `...list.map()` thay vì `.builder` / `SliverChildBuilderDelegate`.
- **Phạm vi rebuild**: `setState` ở `State` của cả trang kéo theo dựng lại cây to. Đếm số `setState` trong file — nhiều mà trang lớn là mùi. (`home_page` có **7** `setState` trong 392 dòng, `reader_page` có **6** — đáng soi.)
- Ảnh: có trần decode chưa (`memCacheWidth`), có `placeholder`/`errorWidget` chưa, có tải ảnh to hơn cỡ hiển thị không.
- Đối tượng có trạng thái tạo trong `build()` (controller, `Future`, `Client`, `RegExp` biên dịch lại).
- Thiếu `const` ở widget con tĩnh.
- Request lặp: cùng một dữ liệu gọi mạng nhiều lần trong một luồng thao tác (`TtlCache` đã có — chỗ nào chưa dùng?).

### Lăng kính UX
- **Thao tác dài mà im lặng**: không có trạng thái đang chạy, không báo lỗi đọc được, không huỷ được. Có `LoadingView`/`ErrorView`/`EmptyView` sẵn — màn nào chưa dùng đủ ba trạng thái?
- Lỗi nuốt im: `catch` rỗng, hoặc chỉ `debugPrint` mà người dùng không thấy gì.
- Thao tác phá huỷ (xoá truyện, xoá chương đã tải) có xác nhận không, có hoàn tác không.
- Danh sách rỗng có giải thích **vì sao rỗng** và **làm gì tiếp**, hay chỉ một dòng cụt.
- Mất chỗ đang đọc / mất bộ lọc khi xoay màn hình, đổi tab, quay lại.
- Trạng thái offline: mất mạng thì màn hình nói gì?

### Lăng kính UI & khả dụng
- **Phóng chữ hệ thống**: app **chưa có chỗ nào xử lý `textScaler`** (đã grep, 0 kết quả) trong khi bìa cố định `coverWidth 112 × coverHeight 156` (`tokens.dart:89-90`). Chạy thử ở cỡ chữ lớn → chỗ nào tràn/cắt chữ?
- Bề rộng hẹp: `Breakpoints.storyColumns` trả 1 cột dưới 720px — layout có vỡ không.
- Text thiếu `maxLines`/`overflow` → tràn với tên truyện dài.
- Vùng bấm nhỏ hơn ~48dp; icon-only thiếu `tooltip`/`Semantics`.
- Màu/spacing hardcode thay vì token; tương phản chữ phụ trên nền kính.
- Sáng/tối: đổi theme có chỗ nào lệch màu không.

## Bước 4 — Đo, hoặc nói thẳng là chưa đo

Chia phát hiện hiệu năng làm hai loại, **ghi rõ loại nào**:

- **Đúng theo nguyên lý** — sai rõ ràng, sửa là chắc đúng, không cần đo (việc nặng trong `build`, danh sách không lazy, controller tạo trong `build`, thiếu `const`). Ghi `sửa theo nguyên lý, không đo`.
- **Cần đo mới biết đáng** — mọi thứ còn lại. Đo bằng `flutter run --profile` + DevTools: số **frame vượt 16ms** khi cuộn hết một màn, hoặc **RAM ảnh** sau khi cuộn 100 bìa. **Đo ở profile mode**, debug chậm giả.

**Không chạy được DevTools trong tick này thì ghi `CHƯA ĐO` và để lại thành phát hiện — cấm bịa số, cấm viết "mượt hơn" mà không có số.** Thà để lại một dòng trung thực còn hơn một tuyên bố không kiểm được.

## Bước 5 — Ghi sổ, KHÔNG ghi trùng

Append phát hiện vào `docs/uiux-findings.md` theo bảng trên, ID dạng `UX-<vùng>-<số>` (ví dụ `UX-reader-03`). Trạng thái: `MỚI` / `ĐÃ SỬA` / `BỎ (lý do)` / `GOAL ĐANG CẦM`.
Append tóm tắt tick vào `docs/research-loop-uiux-<YYYY-MM-DD>.md`.
**Grep trước khi ghi.** Sổ mà lặp một khối y hệt qua các tick thì đọc vô dụng.

## Bước 6 — Rẻ thì sửa luôn

Sửa trong tick **chỉ khi** cả ba đúng: (a) chi phí **S** (dưới ~1 giờ), (b) **không** nằm trong backlog GOAL đang mở, (c) không đụng logic parse của `mangadex_source.dart` / `truyenqq_source.dart`.

Mục **M/L** thì **chỉ ghi sổ**, kèm một dòng "sẽ sửa thế nào" để phiên GOAL sau nhặt. **Đừng khởi công việc lớn trong một tick loop rồi bỏ dở.**

Sửa xong, trước khi commit:
- `flutter analyze` → 0 issue · `flutter test` → xanh · `dart format .` → không diff. **Cả ba, dán output.**
- Tự soi diff: không side-effect trong `setState`; controller có `dispose`; không đọc state ngoài rồi dùng trong `ListenableBuilder`; có `mounted` sau `await`; dùng lại token + widget sẵn có thay vì viết mới.
- Commit trên nhánh `uiux/<slug>` (branch từ `main`). **Không push, không merge.**

## Cấm

- Cấm đổi hành vi parse/tải của nguồn truyện. Đây là tick UI/UX/hiệu năng.
- Cấm thêm dependency mới (Bloc/Riverpod/GetX/animation lib…). App dùng `setState` + `ValueNotifier` + `ChangeNotifier`.
- Cấm "dọn dẹp cho đẹp" ngoài phát hiện đã ghi sổ — đổi tên biến, sắp lại import, đổi style code mà không có phát hiện kèm theo.
- Cấm tối ưu vi mô rồi gọi đó là hiệu năng. Chi phí thật nằm ở **dựng widget, decode ảnh, request mạng**.
- Cấm đo ở debug mode. Cấm số liệu không kiểm được.
- Cấm sửa cùng file mà backlog GOAL đang mở đụng tới.

## Kết thúc tick

Trả về **≤ 10 dòng**:
- Dòng 1: `Vùng đã soi: <tên vùng>`
- Mỗi phát hiện một dòng: `ID · lăng kính · mô tả ngắn · file:line · S/M/L · MỚI|ĐÃ SỬA|CHƯA ĐO`
- Dòng cuối: vùng nào soi ở tick sau.

Soi kỹ mà **thật sự không có gì** thì nói thẳng **"vùng này sạch, không có phát hiện"** — kèm một câu đã soi những gì để tao tin. **Cấm bịa phát hiện cho có việc, cấm chép lại phát hiện của tick trước.**
