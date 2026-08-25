# GOAL — Tối ưu code + UI + UX (dán nguyên khối dưới đây)

> Dùng cho: chế độ **Goal** (chạy nhiều phiên tới khi đạt gate). Sửa `<>` nếu đổi máy.

---

**MỤC TIÊU:** đưa app Mê Truyện Tranh (bản **Flutter**) về chuẩn "senior" đo được — code sạch, màn hình mượt, UX không im lặng — mà **không đổi hành vi parse/tải của nguồn truyện nào**.

**Repo:** `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh`
**Nhánh code hiện tại:** `nguon/domain-maintenance` — **đây là bản Flutter**, code ở `lib/` **ngay tại root**.
**Flutter:** `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`
**Quy mô (đo 2026-08-25):** 35 file `.dart` trong `lib/` (~4.8k dòng) · 2 file test (6 test) · registry 62 nguồn nhưng **chỉ 2 nguồn có backend thật** (`mangadex`, `truyenqq`).

## ⚠️ Đọc kỹ đoạn này trước, kẻo làm nhầm codebase

Repo có **hai app khác nhau ở hai nhánh**:

| Nhánh | Codebase | Trạng thái |
|---|---|---|
| `main` | **Electron 33 + React 19 + TS** (Manga Crawler 3.0.14, `electron/` + `src/`, 61 connector) | app gốc, không đụng trong phiên này |
| `nguon/domain-maintenance` ← **đang ở đây** | **Flutter** (`lib/`, `pubspec.yaml`) | app đang viết lại, **đây là thứ phải tối ưu** |

Hệ quả bắt buộc nhớ:
- **`ARCHITECTURE.md` trên nhánh này vẫn là tài liệu của app Electron** — nó tả `electron/main.js`, `ipcMain.handle`, `BaseConnectorService`… **những thứ KHÔNG tồn tại ở nhánh này**. Dùng nó làm **spec của bản gốc để port**, tuyệt đối **không** dùng làm bản đồ code hiện tại.
- **`docs/TONG-HOP.md` và `docs/research-feature-2026-08-24.md` là backlog thời Electron** (`pnpm typecheck`, `npx jest`, `main.js` 2716 dòng…). **Không dùng làm backlog Flutter.** Sổ trạng thái của track Flutter là **`docs/TONG-HOP-flutter.md`** — chưa có thì phiên đầu tạo ra.
- Không có `pnpm`, không có `package.json`, không có Jest ở nhánh này. Mọi lệnh là `flutter` / `dart`.

**Đọc trước khi làm bất cứ gì (bắt buộc):**
- `AGENTS.md` / `CLAUDE.md` — luật GitNexus: **chạy `impact({target, direction:"upstream"})` trước khi sửa một symbol**, `detect_changes()` trước khi commit, cảnh báo nếu HIGH/CRITICAL. *(Lưu ý: index GitNexus đang đánh theo cây Electron ở `main` — kết quả có thể lệch với code Flutter. Lệch thì nói ra, đừng tin mù.)*
- `README.md` — tính năng bản Flutter (bảng tab trong đó **đã lạc hậu**: ghi 4 tab, `lib/main.dart` hiện có **8 tab**).
- `lib/theme/tokens.dart` — `AppPalette` / `AppSurface` / `AppSpace` / `AppControl` là nguồn sự thật cho màu/spacing/bo góc. **Không hardcode màu, không hardcode số đo** đã có token.
- `lib/services/manga_api.dart` (facade) + `lib/services/source/source_backend.dart` (hợp đồng 6 hàm) — hiểu tầng nguồn trước khi đụng UI.

## Định nghĩa HOÀN THÀNH (gate, phải đo, không được tự nhận)

1. `flutter analyze` → **No issues found**. *(Đo 2026-08-25: sạch, 1.2s — gate này là **giữ**, không phải **đạt**; mọi lần chẻ file phải đo lại.)*
2. `flutter test` → xanh. *(Đo 2026-08-25: 6/6 pass.)* Riêng **`test/truyenqq_live_test.dart` gọi mạng thật** — chạy tách, nếu fail phải chỉ ra fail vì mạng/đổi domain (in output), **không được lờ, không được xoá**.
3. `dart format .` không còn diff. **⚠️ Hiện ĐANG BẨN: 29/38 file lệch format** (đo 2026-08-25) — đây là mục **F1**, rẻ nhất, làm phiên đầu và commit riêng để diff các phiên sau đọc được.
4. **Không file nào trong `lib/` > 400 dòng.** Hiện vượt: `lib/services/source/manga_source.dart` **444**, `lib/pages/detail_page.dart` **404**. Sát ngưỡng, phải theo dõi: `home_page.dart` 380, `reader_page.dart` 301, `download_manager.dart` 282. Chẻ thành widget con đặt trong thư mục con cùng tên (`lib/pages/detail/`, `lib/pages/home/`…) — **tách là dời code, không viết lại logic**.
5. **Không hồi quy hiệu năng, và mọi tuyên bố hiệu năng phải có số.** Chạm vào đường cuộn / reader / lưới bìa thì phải đo, bằng một trong hai cách, và **dán số vào báo cáo**:
   - `flutter run --profile` + DevTools Performance → số **frame vượt 16ms** khi cuộn hết một màn danh sách, trước và sau.
   - hoặc `flutter run --profile` + DevTools Memory → **RAM ảnh** sau khi cuộn 100 bìa, trước và sau.
   Không đo được thì ghi thẳng "chưa đo, kỳ vọng…" — **cấm chữ "mượt hơn" đứng một mình**. Đo ở **profile mode**, không đo ở debug (debug chậm giả, số vô nghĩa).
6. Backlog dưới đây đóng hết, mỗi mục một commit riêng **hoặc** một dòng lý do bỏ trong `docs/TONG-HOP-flutter.md`:
   - **F1** `dart format .` — 29 file lệch (gate 3).
   - **A1** **`Semantics` = 0 trong toàn bộ `lib/`** (đã grep). Reader (`reader_page.dart`) và các nút chỉ-có-icon là chỗ đau nhất: vùng bấm chuyển trang/chương phải có nhãn đọc được, nút icon phải có `tooltip`/`Semantics(label:)`.
   - **U1** phân trang chỉ tồn tại ở `home_page.dart` (`_hasMore` / `_loadingMore` / `_error` / `ScrollController` + `LoadMoreFooter`). Các màn danh sách khác (`catalog_page`, `library_page`, `downloads_page`) **không có gì**. Xác định màn nào *thật sự* cần phân trang (`catalog` đọc asset offline 1.4MB, `library` đọc local — có thể **không cần**) rồi mới quyết: hoặc trích controller dùng chung, hoặc ghi rõ "không cần" vào sổ. **Đừng trích abstraction cho 1 chỗ dùng.**
   - **U2** `MangaApi` **không có cache** — rời chi tiết truyện rồi quay lại là gọi mạng lại từ đầu. Thêm TTL-cache theo `sourceId` (mẫu tốt: `_Entry<T>{value, expires}` + **prune entry hết hạn**, đừng để map phình theo phiên). Đo trước/sau bằng số request, đừng nói suông.
   - **D1** tải chương **hoàn toàn tuần tự**: `_processLoop` chạy 1 task một lúc, và trong `_downloadTask` các trang tải bằng `for` tuần tự (`download_manager.dart:173` `_processLoop`, `:200` vòng `for` trang). Bản Electron gốc tải **1–5 luồng/chương**. Thêm giới hạn luồng cấu hình được cho các **trang trong một chương** (không phải nhiều chương song song — dễ vỡ thứ tự và bị site chặn). Có cờ huỷ chưa? Khảo sát trước, báo rồi mới sửa.
   - **D2** `manga_source.dart` 444 dòng nhưng **60/62 nguồn chỉ là metadata-placeholder** (`hasBackend: false`, xem `TODO(BE)` ở dòng 34). Tách bảng dữ liệu ra `lib/services/source/source_catalog.dart`, giữ `MangaSource` + `SourceRegistry` + `SourceStore` mỏng lại. Đây là cách rẻ nhất để về dưới 400 dòng mà không đụng logic.
   - **P1** **`PageController` được tạo mới ngay trong `build()`** — `reader_page.dart:140`. Mỗi lần `setState` (kể cả chỉ bấm ẩn/hiện thanh điều khiển) là một controller mới: **không ai `dispose`** và `PageView` bị dựng lại. Đây vừa là rò rỉ vừa là giật. Đưa lên `State` field + `dispose()`.
   - **P2** **danh sách chương dựng một lượt, không lazy** — `detail_page.dart:141` là `ListView(children:[...])` và `:180` spread `..._chapters.map(...)`. Truyện MangaDex vài trăm–vài nghìn chương ⇒ dựng ngần ấy widget mỗi lần rebuild. Chuyển sang `CustomScrollView` + `SliverList.builder` (hoặc `ListView.builder`). **Đo trước/sau bằng số widget hoặc thời gian mở trang chi tiết của một truyện dài có thật, ghi tên truyện.**
   - **P3** **bìa truyện không giới hạn cỡ decode** — `manga_cover.dart` chỉ đặt `width`/`height` layout, không có `memCacheWidth`/`maxWidthDiskCache`. Ảnh gốc 1000px+ vẫn decode full-size vào RAM cho **từng ô lưới**. Thêm trần decode theo `devicePixelRatio` × cỡ hiển thị. **Không áp trần này cho ảnh trong reader** — ở đó người dùng phóng to, cần nguyên cỡ.
   - **X1** doc lệch: bảng tab trong `README.md` ghi 4 tab (Truyện mới / Danh mục / Tủ truyện / Tải xuống), `lib/main.dart` thực tế **8 tab** (Tải truyện · Mới cập nhật · Đọc online · Thư viện · Đóng gói · Ảnh trùng · Plugin · Cài đặt). Sửa README cho khớp và ghi rõ tab nào còn là vỏ.

## Chuẩn leader/senior — tự soi diff trước khi dám nói "xong"

Mức chấp nhận là **leader/senior**, không phải "chạy được". Trước khi tuyên bố xong một mục, tự đọc lại diff của chính mày và trả lời từng dòng dưới đây. Không trả lời được = chưa xong.

**Tái sử dụng (DRY)**
- Có literal nào tao gõ tay mà token đã có sẵn không? Màu/spacing/bo góc/cỡ icon → `AppPalette` · `AppSpace` · `AppControl` · `AppSurface` trong `lib/theme/tokens.dart`.
- Có widget nào tao viết lại mà repo đã có? `ErrorView` / `LoadingView` / `EmptyView` (`widgets/status_views.dart`, đang dùng ở 8 màn), `MangaCover`, `MangaCard`, `MangaTile`, `GlassCard`, `LoadMoreFooter`.
- Logic nào lặp **từ 2 lần trở lên** thì trích ra hàm/widget. Nhưng **đừng trích abstraction cho đúng 1 chỗ dùng** — đó là over-engineer, cũng bị trừ điểm ngang DRY.

**Code chết**
- Không để lại code comment-out, biến/import không dùng, nhánh không bao giờ chạy. **Xoá**, đừng để lại kèm một dòng giải thích tử tế. `flutter analyze` bắt import thừa — nhưng nó **không** bắt nhánh chết, tự soi.

**Vòng đời & `setState` (Flutter, khác React nhưng cùng tinh thần)**
- **Không side-effect trong `setState()`.** `setState` chỉ được gán state. Gọi API, ghi đĩa, `Navigator`, `notifyListeners` → tính/gọi **ngoài** updater. Sai chỗ này gây rebuild lồng nhau và lỗi rất khó lần.
- **Mọi controller phải `dispose()`**: `ScrollController`, `TextEditingController`, `PageController`, `AnimationController`. Hiện chỉ 3 chỗ có `dispose()` (`home_page:47`, `catalog_page:31`, `download_manager:273`) — **xem mục P1, reader đang thiếu**.
- **Không tạo controller/Future trong `build()`.** `build` chạy lại bất cứ lúc nào; thứ có trạng thái phải nằm ở `State` field, khởi tạo ở `initState`.
- **Sau mỗi `await`, kiểm tra `mounted` trước khi `setState` hoặc dùng `context`.** Người dùng thoát màn giữa chừng là bình thường.
- Widget con nào không phụ thuộc state thì để `const` — cắt rebuild gần như miễn phí.

**Kích thước file**
- Trần cứng của gate là **400 dòng**; **đích của leader là ~200 dòng/file**. Vượt 200 thì tách widget con ra `lib/pages/<tên>/`, tách logic thuần ra `lib/utils/`. Không viết IIFE/closure làm việc thật ngay giữa cây widget.

**Rủi ro thì nói to**
- Chỗ nào biết là nợ mà chưa xử được thì ghi `TODO(BE):` kèm lý do — repo đã có tiền lệ ở `manga_source.dart:34`. **Cấm giấu** rủi ro sau một comment nghe êm tai.
- Thay đổi hành vi nhìn thấy được (thứ tự danh sách, tên thư mục tải về, lựa chọn nguồn đã lưu) → **báo trong câu trả lời**, đừng để tao tự phát hiện.

**Cổng bắt buộc trước khi nói xong**
- `flutter analyze` → **0 issue**, `flutter test` → xanh, `dart format .` → không diff. Cả ba, mỗi lần, **dán output**. Nói xong mà chưa chạy = báo cáo sai.
- Đụng hiệu năng thì kèm số theo gate 5.
- **Cấm curl/gọi site thật để "kiểm chứng" trong phiên GOAL** — muốn biết nguồn hoạt động thế nào thì đọc code, hoặc hỏi tao. (Probe mạng là việc của prompt LOOP, không phải ở đây.)

## Cách làm mỗi phiên

- Mỗi phiên chọn **1–2 mục**, không ôm cả backlog. Thứ tự:
  **F1 (format)** → **P1 (controller trong `build` — bug rò rỉ, rẻ và rõ)** → **X1 (doc sai)** → **P2/P3 (hiệu năng có số đo)** → **A1 (accessibility)** → **U2/D1 (cache + tải song song)** → **U1/D2 (refactor)**.
  Lý do xếp P1 sát trên: nó vừa là bug vừa mất 10 phút, để lại thì mọi số đo reader sau này đều nhiễu.
- Trước khi sửa một hàm/lớp: `impact` upstream, báo blast radius trong câu trả lời.
- Sau mỗi mục: `flutter analyze` + `flutter test` + `dart format .`, rồi commit trên nhánh `opt/<slug>` (branch từ `nguon/domain-maintenance`, **không phải từ `main`** — `main` là app Electron). **KHÔNG push, KHÔNG merge** — chờ tao bảo.
- Cập nhật trạng thái mục đó trong `docs/TONG-HOP-flutter.md` (✅/⏳ + số dòng thật), để phiên sau không làm lại.
- **Trước khi nói xong: chạy hết checklist "Chuẩn leader/senior" ở trên trên chính diff của mày.** Tự tìm được lỗi thì sửa rồi mới báo — đừng bắt tao làm người soi diff đầu tiên.

## Cấm

- **Cấm đụng `electron/` hay `src/`** — hai thư mục đó không có ở nhánh này; thấy mình đang sửa `.ts/.tsx/.js` là **đã checkout nhầm nhánh**, dừng lại và báo.
- Cấm đổi logic parse/tải của `mangadex_source.dart` / `truyenqq_source.dart` khi đang làm việc UI. `test/truyenqq_live_test.dart` canh nguồn — nếu buộc phải đụng, nói trước.
- Cấm đổi `id` của nguồn trong registry — người dùng lưu lựa chọn theo `id` (`SourceStore`, key `active_source`).
- Cấm thêm dependency mới (Bloc/Riverpod/GetX/go_router…) — app dùng `setState` + `ValueNotifier` + `ChangeNotifier` và **thế là đủ ở quy mô 4.8k dòng này**.
- Cấm tuyên bố "mượt hơn / nhanh hơn X%" nếu chưa đo, và **cấm đo ở debug mode** — chỉ `--profile` mới ra số thật. Chưa đo thì viết thẳng "chưa đo, kỳ vọng…".
- Cấm tối ưu vi mô không ai đo được (đổi `for` sang `map`, gom vài phép cộng) rồi gọi đó là hiệu năng. Hiệu năng ở app này nằm ở **dựng widget, decode ảnh, và request mạng** — ba chỗ đó thôi.
- Cấm xoá test hoặc `skip` để cho xanh. Test đỏ = sửa code, hoặc chứng minh bằng output là do mạng.
- Cấm sửa code chỉ vì "cho đẹp" mà không nằm trong gate ở trên.

## Báo cáo cuối mỗi phiên (bằng tiếng Việt, ngắn)

| Mục | file:line | Đã làm gì | Bằng chứng (analyze/test/format/số đo) |
|-----|-----------|-----------|-----------------------------------------|

Kèm đúng **một** dòng tự chấm theo chuẩn leader: *điểm nào trong checklist mày suýt vi phạm và đã tự sửa*. Nếu diff sạch từ đầu thì ghi "không có" — nhưng đừng ghi "không có" ba phiên liên tiếp, tao sẽ tự đọc diff để kiểm.

Kết thúc bằng: còn lại bao nhiêu mục trong gate, và mục kế tiếp nên làm là gì.
