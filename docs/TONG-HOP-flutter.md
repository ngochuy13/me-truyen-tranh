# Sổ GOAL — Tối ưu code + UI + UX (nhánh `uiux/cat-bai-va-cai-dat`)

> Nhánh nền `main` · code ở `lib/`. Gate: analyze 0 · test xanh · format 0 · không file `lib/` > 400 dòng · backlog sổ không mục mở.
> Đường dẫn 3 lệnh gate: `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter analyze|test`, `dart format --output=none --set-exit-if-changed .`

---

## Tick 2026-08-27 — Gate 4: tách model download

**Mục:** Gate 4 — `download_manager.dart` = 404 dòng (file duy nhất vượt 400). Không nợ thứ tự.
**Nhánh:** `uiux/cat-bai-va-cai-dat` (base `main`). Không sửa symbol hàm/class logic của DownloadManager (chỉ tách model thuần), nên không cần impact — grep xác nhận consumer của model.
**Sửa (nhỏ nhất):** kéo `enum DownloadStatus` + `class DownloadedChapter` + `class DownloadTask` về file mới `lib/services/download/download_models.dart` (49 dòng). `download_manager.dart` `import` + `export` file đó; các import cũ `...download_manager.dart` vẫn phân giải được. **Hành vi không đổi.**
- `download_manager.dart`: 404 → **357** · `download_models.dart`: 49.
- Consumer model ngoài manager: chỉ `downloads_page.dart` (DownloadTask/DownloadStatus), `package_page.dart` (DownloadedChapter) — còn import manager nên không đụng.

**Gate (dán output thật):**
- `flutter analyze` → **No issues found!** (1.7s)
- `flutter test` → **All tests passed!** `+204 ~15`
- `dart format --output=none --set-exit-if-changed .` → **Formatted 116 files (0 changed)**, exit 0
- Gate 4 → `find lib -name '*.dart' | xargs wc -l | awk '$1>400'` → **NO FILE >400**

**Commit:** `b2647e4` `refactor(download): tách model DownloadStatus/DownloadedChapter/DownloadTask ra download_models.dart`
**Merge:** chưa merge về `main` (18 commit branch so ahead; chờ phối hợp track song song).

**Còn mở (ngoài tick này, ghi để tick sau):** F5 referer theo task · F2 tải tất cả tuần tự · UX-cat-01/UX-lib-03 notifyListeners dày · U1–U4 lỗi mạng/retry · UI1–UI6 token · yurineko XOR/X-Ik · comick 429 throttle.

---

## Tick cập nhật — Campaign tái hiện tính năng từ me-truyen-chu (2026-08-28)

**Bối cảnh:** user yêu cầu liệt kê tính năng bên `me-truyen-chu` rồi làm lại cho `me-truyen-tranh`, theo vòng lặp plan → code → QC → user cảm nhận, nhiều agent.

**Backlog tái hiện (xếp ưu tiên + phụ thuộc):**
| # | Tính năng | Nguồn chu | Loại | Trạng thái |
|---|-----------|-----------|------|-----------|
| T1 | Search-as-you-type + lịch sử + truyện đọc nhiều | D1 | UX client | ✅ merged (commit `3db2168`) |
| T2 | Hero carousel trên Home | C2 | UX client | ✅ merged (commit `7a27397`) |
| T3 | Detail: đọc-tiếp theo tiến độ + dải cùng tác giả | E2/E3 | UX client | ✅ merged về main (commit `252736a` + `06b8182` + `4bfca9f`, ff-only `4bfca9f`) |
| T4 | Feed cache stale-while-revalidate + prefetch bìa | C3/C5 | Perf/UX | ✅ merged về main (commit `e1c883c`, ff-only) |
| T5 | Reader: cache chương phiên đọc + prefetch + phím tắt + flush tiến độ | F1/F3 | UX reader | ✅ merged về main (commit `c596d75`, ff-only) |
| T6 | Backend healthy + badge khả năng nguồn | C4/L1 | Kiến trúc | ✅ merged về main (commit `64cd95f`, ff-only) |
| T7 | Backup/Restore JSON (merge timestamp) | J1 | Độc lập | ✅ merged về main (commit `4f690f7` + `1f8543b`, ff-only) |
| T8 | Account: email + Google OAuth (tách Firebase) | H1-H3 | Firebase | ✅ merged (commit `2cd267e`) — email+pass; Google OAuth bỏ (nguồn Firebase gốc của chu không có nút Google) |
| T9 | Sync đa máy Firestore + mã 20 ký tự + AES-GCM (tách Firebase) | K1 | Firebase | ✅ merged (commit `bc9acc5` + `be5a4eb` + `4f430bd`, agent song song — code trùng hệt thiết kế của tôi) |
| R5 | Reader settings display sheet (nền canvas + khớp ảnh + khe trang, áp sống) | F | UX reader | ✅ merged về main (commit `40399ec`, ff-only) |
| R6 | Tự tải chương khi đọc (WiFi-only, batch 10, tự tải tiếp khi có WiFi) | F | UX reader | ✅ merged về main (commit `0ba2ca7`) |
| R7 | Multi-source: lịch sử đọc gắn nguồn + badge nguồn dải Tiếp tục đọc | F | UX library | ✅ merged về main (commit `7fbf6b9`) |
| R8 | Home: chip bộ lọc active + "Xoá tất cả" (giữ nguồn) + nút Xoá bộ lọc khi rỗng | F | UX home | ✅ merged về main (commit `d10d9dd`) |
| R9 | Plugin: nguồn chức năng quản lý nguồn — liệt kê toàn bộ + ô tìm + nguồn chưa port xám | F | UX plugins | ✅ merged về main (commit `9385cf4`) |
| R10 | Responsive: ContentWidth + bố cục 2 cột màn Chi tiết + tách HomeFilters | F | UX desktop | ✅ merged về main (commit `805cbfe`) |

**Quyết định:** Firebase (T8/T9) — port đúng kiến trúc nhưng ngắt khỏi Firebase thật, đổ API key sau là chạy. Quy mô toàn diện.
