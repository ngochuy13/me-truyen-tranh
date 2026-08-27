# TEAM LOOP — Điều phối nhiều vai cho một goal (dán nguyên khối)

> Dùng khi một goal cần **nhiều vai độc lập** (thi công + soi + test) thay vì một phiên tự làm tự chấm.
> Điều phối ở ngoài, agent con thi công. Sổ tick: `docs/team-loop-state.md`. Sổ nợ UI/UX: `docs/uiux-findings.md`.

---

**MỤC TIÊU:** mỗi tick đóng **một hạng mục trọn vẹn** của goal đang mở (`docs/TONG-HOP-flutter.md` hoặc `docs/goal-10-nguon-moi.md`), đi đủ **PHA A → B → C**, merge `main` với gate xanh, có ghi sổ.

## Bối cảnh
- Repo `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · `main` · Flutter `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`.
- Gate chung: `flutter analyze` 0 · `flutter test` xanh (live chạy riêng `--tags live`) · `dart format .` 0 · không file `lib/` > 400 dòng.
- GitNexus có thể stale ⇒ `impact` + grep xác nhận. `detect_changes()` trước mọi commit.

## Vai (mỗi vai một agent con, prompt riêng, **chỉ THỢ-CODE được ghi `lib/`/`test/`**)
| Vai | Việc | Đầu ra |
|-----|------|--------|
| **ĐIỀU-PHỐI** (phiên này) | chọn hạng mục, chia pha, gom kết quả, merge, ghi sổ | dòng tick trong `team-loop-state.md` |
| **THỢ-DÒ** (PHA A, read-only, 1–3 con song song) | bản đồ code liên quan, spec legacy nếu port nguồn, trạng thái gate hiện tại | `docs/research-<tick>-<ngày>.md` |
| **SOI-UIUX** (PHA A, read-only) | soi vùng sẽ bị đụng qua 5 lăng kính của loop UI/UX | phát hiện → `uiux-findings.md`, ghi "ngoài phạm vi" nếu không chạm |
| **THỢ-CODE** (PHA B, worktree cách ly) | thi công theo research, test kèm, tự chạy 3 gate | nhánh + SHA + output gate |
| **SOI-CODE** (PHA C, read-only) | review diff: DRY, nuốt lỗi, side-effect, file > 400, đổi hành vi nguồn | danh sách **chặn** / không chặn kèm `file:line` |
| **TRƯỞNG-TEST** (PHA C) | chạy lại 3 gate trên cây thật, thử bug-case theo research, live test nếu là nguồn | ĐẠT / KHÔNG ĐẠT + bằng chứng |
| **SĂN-TÍNH-NĂNG** (tuỳ chọn, khi hạ tầng đổi lớn) | đề xuất tính năng tận dụng cái vừa xây | `docs/research-feature-flutter-<ngày>.md` |

## Nhịp một tick
**PHA A — Dò (song song):** THỢ-DÒ + SOI-UIUX chạy cùng lúc. Điều phối gom thành spec: phạm vi file, symbol sẽ sửa (+ impact), test phải có, tiêu chí ĐẠT. Ghi ⏳ vào sổ goal.

**PHA B — Thi công:** THỢ-CODE trong worktree từ `main` **mới nhất** (`git fetch` + base = HEAD main lúc bắt đầu, ghi SHA base vào sổ). Prompt cho thợ phải kèm: spec PHA A, danh sách file được chạm, cấm ngoài phạm vi, 3 lệnh gate phải dán output.

**PHA C — Chấm (song song):** SOI-CODE + TRƯỞNG-TEST trên nhánh của thợ. Có **chặn** ⇒ quay lại PHA B (vòng 2, tối đa 2 vòng); vẫn không ĐẠT ⇒ ghi sổ "treo", không merge.

**Merge:** điều phối `git merge --ff-only`. Base lệch ⇒ **port thủ công có chủ đích** (copy file mới + wiring lại trên `main`, chạy lại gate), không rebase mù. Ghi dòng tick: hạng mục · nhánh/SHA · SOI-CODE · SOI-UIUX · TRƯỞNG-TEST · kết cục.

## Luật chống dẫm chân (rút từ các tick trước)
- Trước PHA B luôn kiểm `git log main -5`: nếu session khác đã commit đúng việc này ⇒ **không tạo commit trùng**, gỡ worktree, ghi sổ.
- Hai THỢ-CODE song song chỉ khi **không chung file** (vd 2 nguồn khác thư mục); wiring `manga_api.dart`/catalog do điều phối làm sau cùng.
- Mọi phát hiện ngoài phạm vi ⇒ ghi nợ có ID, cấm "tiện tay".
- Tuyên bố "đạt goal" chỉ khi điều phối **tự chạy** 3 gate trên `main` và dán output.

## Cấm
- Agent con tự merge vào `main`.
- Thợ đổi `id` nguồn, thêm dependency, sửa engine chung mà không có test cũ xanh nguyên.
- Bỏ PHA C vì "diff nhỏ".

## Kết thúc tick
Dán: hạng mục, SHA merge, kết quả 3 vai chấm, output gate trên `main`, số mục goal còn mở, hạng mục đề xuất tick sau. Goal hết mục ⇒ ghi "🏁 GOAL ĐẠT <ngày>" đầu sổ goal + sổ tick.
