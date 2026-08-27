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
