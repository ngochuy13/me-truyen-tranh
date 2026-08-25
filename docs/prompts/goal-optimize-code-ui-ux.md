# GOAL — Tối ưu code + UI + UX (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Goal** (chạy nhiều phiên tới khi đạt gate). Sửa `<>` nếu đổi máy.

---

**MỤC TIÊU:** đưa app Mê Truyện Tranh (Flutter) về chuẩn **leader/senior** đo được — không bug im lặng, không hồi quy hiệu năng, có test cho thứ dễ vỡ — mà **không đổi hành vi parse/tải của nguồn truyện nào**.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · **nhánh `main`** · code ở `lib/` ngay tại root.
**Flutter:** `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`
**Quy mô (đo 2026-08-25):** 37 file `.dart` (~5.1k dòng) · 3 file test (10 test) · registry **62 nguồn** nhưng **chỉ 2 backend thật** (`mangadex`, `truyenqq` — xem `manga_api.dart:17-19`).

## ⚠️ Bối cảnh: repo này từng là app Electron

`main` **giờ là app Flutter**. Bản Electron cũ (Manga Crawler 3.0.14, `electron/` + `src/`, 61 connector) **đã bị thay hẳn** — chỉ còn trong lịch sử git (`a84aaf8` trở về trước). Hệ quả:

- **`ARCHITECTURE.md` vẫn là tài liệu app Electron** — nó tả `electron/main.js`, `ipcMain.handle`, `BaseConnectorService`… **không file nào trong đó còn tồn tại**. Dùng làm **spec của bản gốc để port**, **không** phải bản đồ code hiện tại.
- **`docs/TONG-HOP.md` và `docs/research-feature-2026-08-24.md` là tài liệu thời Electron.** Sổ trạng thái của track Flutter là **`docs/TONG-HOP-flutter.md`** — đọc nó trước, backlog cũ (F1, X1, P1–P3, A1, U1, U2, D1, D2) **đã đóng hết rồi, đừng làm lại**.
- Không có `pnpm`, không `package.json`, không Jest. Mọi lệnh là `flutter` / `dart`.
- Thấy mình đang sửa file `.ts/.tsx/.js` = **sai repo hoặc sai commit**, dừng và báo.

**Đọc trước khi làm bất cứ gì (bắt buộc):**
- `docs/TONG-HOP-flutter.md` — đã làm gì rồi.
- `AGENTS.md` / `CLAUDE.md` — luật GitNexus: `impact({target, direction:"upstream"})` trước khi sửa symbol, `detect_changes()` trước khi commit, cảnh báo nếu HIGH/CRITICAL. *(Index GitNexus đánh theo cây Electron cũ — lệch với code Flutter thì nói ra, đừng tin mù.)*
- `lib/theme/tokens.dart` — `AppPalette` / `AppSurface` / `AppSpace` / `AppControl` là nguồn sự thật màu/spacing. **Không hardcode.**
- `lib/services/manga_api.dart` (facade + `TtlCache`) và `lib/services/source/source_backend.dart` (hợp đồng 6 hàm).

## Định nghĩa HOÀN THÀNH (gate, phải đo, không được tự nhận)

1. `flutter analyze` → **No issues found**. *(Đo 2026-08-25: sạch, 1.1s — gate **giữ**, không phải **đạt**.)*
2. `flutter test` → xanh. *(Đo 2026-08-25: 10/10.)* Xem **T1**: hiện có test gọi mạng thật lẫn trong suite mặc định.
3. `dart format .` không còn diff. *(Đo 2026-08-25: 0 changed — gate **giữ**.)*
4. **Không file nào trong `lib/` > 400 dòng.** Hiện vượt: `lib/pages/detail_page.dart` **441**, `lib/services/source/source_catalog.dart` **403**. Sát ngưỡng: `home_page.dart` 392, `reader_page.dart` 343, `download_manager.dart` 307.
5. **Không hồi quy hiệu năng, mọi tuyên bố hiệu năng phải có số.** Chạm đường cuộn / reader / lưới bìa / tải ảnh thì đo và **dán số vào báo cáo**:
   - `flutter run --profile` + DevTools Performance → số **frame vượt 16ms** khi cuộn hết một màn, trước và sau; **hoặc**
   - DevTools Memory → **RAM ảnh** sau khi cuộn 100 bìa, trước và sau.
   Đo ở **profile mode** (debug chậm giả, số vô nghĩa). Không đo được thì ghi thẳng "chưa đo, kỳ vọng…" — **cấm chữ "mượt hơn" đứng một mình**.
6. Backlog dưới đây đóng hết, mỗi mục một commit riêng **hoặc** một dòng lý do bỏ trong `docs/TONG-HOP-flutter.md`.

## Backlog (đo 2026-08-25 — tất cả đều có dẫn chứng, không phải phỏng đoán)

> ⚠️ **Backlog rữa rất nhanh** — có agent khác chạy song song. **Trước khi nhận một mục, grep xác minh nó còn mở**; đã đóng thì đánh dấu ✅ và đi tiếp, **cấm sửa lại thứ đã sửa**.

**Bug — làm trước, đây là thứ người dùng đang chịu**

- **B1 ✅ ĐÃ ĐÓNG (`3510b2a`)** — tải xuống giờ gửi `Referer` qua `downloadImageHeaders()` (`download_manager.dart:252`). *Giữ lại để đừng ai phát hiện lại.* ~~Tải truyện về máy không gửi `Referer` → 403.~~ `DownloadManager._downloadToFile` gọi `_client.get(Uri.parse(url))` **không header nào** (`download_manager.dart:248-254`), trong khi `TruyenQQBackend` khai rõ `referer` là **bắt buộc vì CDN chặn hotlink** (`truyenqq_source.dart:23-24`). Reader và bìa thì đúng (cùng đọc `ImageHeaders`) — **chỉ đường tải xuống bị bỏ quên**.
  *Bước 1: xác nhận bằng đúng 2 request (một có Referer, một không) trên 1 URL ảnh TruyenQQ thật, in status code.* Đúng như dự đoán thì cho `DownloadManager` đọc `ImageHeaders.instance.referer` (hoặc nhận header từ `MangaApi`). Sai thì ghi lại là không phải bug và đóng mục.
- **B2 🔴 Tiến độ tải nhảy lùi — hồi quy do D1.** Pool song song 4 luồng đúng, nhưng callback vẫn đặt `task.progress = i + 1` theo **chỉ số trang**, mà pool hoàn thành **không theo thứ tự**: xong trang 7 → progress 8, rồi xong trang 2 → progress 3. Đếm **số trang đã xong** (`task.progress++`), đừng gán theo index.
- **B3 ✅ ĐÃ ĐÓNG** — `duplicates_page` giờ đọc `items` **bên trong** `builder` (có comment cảnh báo tại chỗ). *Giữ lại để đừng ai phát hiện lại.* ~~Không cập nhật khi tủ truyện đổi.~~ `items` / `groups` / `dupGroups` được tính ở `build()` **dòng 24-33**, tức **ngoài** `ListenableBuilder` (bắt đầu dòng 36). Store `notifyListeners()` thì builder chạy lại nhưng vẫn đóng gói dữ liệu cũ → `ListenableBuilder` ở đây **vô tác dụng**. Đưa phần tính vào trong `builder`, và tính một lần thôi (đang chạy mỗi build).
- **B4 Không huỷ được download đang chạy.** `remove()` xoá task khỏi `_tasks`/`_pending` (`download_manager.dart:256`) nhưng **worker vẫn tải tiếp** — không có cờ abort. Thêm cờ huỷ theo `task.key`, worker kiểm tra giữa các trang.

**Độ bền**

- **T1 Test gọi mạng thật đang nằm trong suite mặc định.** `test/truyenqq_live_test.dart` chạy mỗi lần `flutter test`; mất mạng hoặc TruyenQQ đổi domain là **cả suite đỏ** và không phân biệt được lỗi code với lỗi mạng. Thêm `@Tags(['live'])` ở đầu file + `dart_test.yaml` khai tag đó, để `flutter test` bỏ qua mặc định và `flutter test --tags live` mới chạy. **Gate 2 sau đó nghĩa là: suite offline xanh, live chạy tách và báo riêng.**
- **T2 Không có test nào cho phần dễ vỡ nhất.** `DownloadManager` (307 dòng, **vừa thêm pool song song ở D1**), `HistoryStore`, `LibraryStore` — 0 test. Ít nhất: pool tải đủ N trang không sót/không trùng, progress đơn điệu tăng (canh B2), resume bỏ qua file đã có, huỷ thì dừng thật (canh B4). Dùng `http` client giả, **không gọi mạng**.
- **R1 Tải ảnh không retry.** `_downloadToFile` lỗi một phát là hỏng cả chương; bản Electron retry **3 lần/trang** (`ARCHITECTURE.md` §8.4). Thêm retry có backoff. Đồng thời `res.bodyBytes` giữ nguyên ảnh trong RAM — với pool 4 luồng là 4 ảnh cùng lúc; cân nhắc stream xuống file.

**Kích thước & doc**

- **S1** Gate 4: `detail_page.dart` 441 → tách widget con ra `lib/pages/detail/`. `source_catalog.dart` 403 là **bảng dữ liệu thuần** — nếu quyết định miễn trừ thì ghi thẳng lý do vào sổ, đừng để nó lặng lẽ vượt gate.
- **X1** `docs/TONG-HOP-flutter.md` ghi PackagePage và DuplicatesPage là "vỏ" — **sai một nửa**: `package_page.dart` xuất CBZ thật (`archive` + `ZipEncoder`, dòng 38-52), còn `duplicates_page.dart` mới là gần-vỏ. Và nó tên "Ảnh trùng" nhưng thực tế **so tiêu đề truyện**, không hề so ảnh (bản Electron quét theo hash ảnh). Sửa sổ + đổi nhãn cho đúng việc nó làm, **hoặc** ghi rõ đây là nợ tính năng.
- **N1** 60/62 nguồn vẫn là metadata-placeholder (`TODO(BE)` ở `manga_source.dart:10`). **Không thuộc phiên GOAL** — đó là việc của prompt LOOP. Ghi ở đây để đừng ai "sửa" bằng cách xoá placeholder đi.

## Chuẩn leader/senior — tự soi diff trước khi dám nói "xong"

Mức chấp nhận là **leader/senior**, không phải "chạy được". Trước khi tuyên bố xong, tự đọc lại diff của chính mày và trả lời từng dòng. Không trả lời được = chưa xong.

**Tái sử dụng (DRY)**
- Literal nào tao gõ tay mà token đã có? Màu/spacing/bo góc/cỡ icon → `AppPalette` · `AppSpace` · `AppControl` · `AppSurface`.
- Widget nào tao viết lại mà repo đã có? `ErrorView` / `LoadingView` / `EmptyView` (`widgets/status_views.dart`, dùng ở 8 màn), `MangaCover`, `MangaCard`, `MangaTile`, `GlassCard`, `LoadMoreFooter`. Cache thì đã có `TtlCache` (`services/ttl_cache.dart`) — đừng viết cache thứ hai.
- Logic lặp **từ 2 lần trở lên** thì trích ra. Nhưng **đừng trích abstraction cho đúng 1 chỗ dùng** — over-engineer bị trừ điểm ngang DRY.

**Code chết**
- Không để code comment-out, biến/import thừa, nhánh không bao giờ chạy. **Xoá.** `flutter analyze` bắt import thừa nhưng **không** bắt nhánh chết — tự soi.

**Vòng đời & `setState`**
- **Không side-effect trong `setState()`** — chỉ được gán state. Gọi API, ghi đĩa, `Navigator`, `notifyListeners` → làm **ngoài** updater.
- **Mọi controller phải `dispose()`**: `ScrollController`, `TextEditingController`, `PageController`, `AnimationController`.
- **Không tạo controller/Future trong `build()`** — `build` chạy lại bất cứ lúc nào (đây đúng là bug P1 đã sửa, đừng tái phạm).
- **Không đọc state ở ngoài rồi dùng trong `ListenableBuilder`/`ValueListenableBuilder`** — đó là bug B3. Dữ liệu phải đọc **bên trong** builder.
- **Sau mỗi `await`, kiểm tra `mounted`** trước khi `setState` hoặc dùng `context`.
- Widget con không phụ thuộc state thì để `const`.

**Kích thước file**
- Trần cứng của gate là **400 dòng**; **đích của leader là ~200 dòng/file**. Vượt 200 thì tách widget con ra `lib/pages/<tên>/`, tách logic thuần ra `lib/utils/`.

**Rủi ro thì nói to**
- Nợ chưa xử được → ghi `TODO(BE):` kèm lý do (tiền lệ: `manga_source.dart:10`). **Cấm giấu** rủi ro sau một comment nghe êm tai.
- Thay đổi hành vi nhìn thấy được (thứ tự danh sách, tên thư mục tải về, lựa chọn nguồn đã lưu) → **báo trong câu trả lời**.

**Cổng bắt buộc trước khi nói xong**
- `flutter analyze` → 0 issue, `flutter test` → xanh, `dart format .` → không diff. Cả ba, mỗi lần, **dán output**. Nói xong mà chưa chạy = báo cáo sai.
- Đụng hiệu năng thì kèm số theo gate 5.
- **Cấm curl/gọi site thật để "kiểm chứng" trong phiên GOAL** — đọc code hoặc hỏi tao. *Ngoại lệ duy nhất: đúng 2 request của bước 1 mục B1.*

## Cách làm mỗi phiên

- Mỗi phiên chọn **1–2 mục**, không ôm cả backlog. Thứ tự: **B2 → T1 → B4 → T2 → R1 → S1/X1** (B1, B3 đã đóng).
  Lý do B2 đứng đầu: nó là hồi quy do chính D1 gây ra, và người dùng nhìn thấy tiến độ chạy lùi.
- Trước khi sửa một hàm/lớp: `impact` upstream, báo blast radius trong câu trả lời.
- Sau mỗi mục: `flutter analyze` + `flutter test` + `dart format .`, rồi commit trên nhánh `opt/<slug>` (branch từ `main`). **KHÔNG push, KHÔNG merge** — chờ tao bảo.
- Cập nhật `docs/TONG-HOP-flutter.md` (✅/⏳ + số dòng thật + output), để phiên sau không làm lại.
- **Trước khi nói xong: chạy hết checklist "Chuẩn leader/senior" trên chính diff của mày.**

## Cấm

- Cấm đổi logic parse của `mangadex_source.dart` / `truyenqq_source.dart` khi đang làm việc UI. Nếu buộc phải đụng, nói trước.
- Cấm đổi `id` nguồn trong `source_catalog.dart` — người dùng lưu lựa chọn theo `id` (`SourceStore`, key `active_source`).
- Cấm thêm dependency mới (Bloc/Riverpod/GetX/go_router…) — app dùng `setState` + `ValueNotifier` + `ChangeNotifier`, **đủ ở quy mô 5.1k dòng**.
- Cấm đo hiệu năng ở debug mode; cấm tối ưu vi mô (đổi `for` sang `map`, gom vài phép cộng) rồi gọi đó là hiệu năng. Chi phí thật ở app này nằm ở **dựng widget, decode ảnh, request mạng** — ba chỗ đó thôi.
- Cấm xoá test hoặc `skip` để cho xanh. Test đỏ = sửa code, hoặc chứng minh bằng output là do mạng.
- Cấm sửa code chỉ vì "cho đẹp" mà không nằm trong gate ở trên.

## Báo cáo cuối mỗi phiên (bằng tiếng Việt, ngắn)

| Mục | file:line | Đã làm gì | Bằng chứng (analyze/test/format/số đo) |
|-----|-----------|-----------|-----------------------------------------|

Kèm đúng **một** dòng tự chấm theo chuẩn leader: *điểm nào trong checklist mày suýt vi phạm và đã tự sửa*. Diff sạch từ đầu thì ghi "không có" — nhưng đừng ghi "không có" ba phiên liên tiếp, tao sẽ tự đọc diff để kiểm.

Kết thúc bằng: còn lại bao nhiêu mục trong gate, và mục kế tiếp nên làm là gì.
