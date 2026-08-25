# TEAM LOOP — sổ tick

> Sổ vận hành vòng lặp Goal/loop (điều phối bên ngoài, agent con thi công).
> Mỗi tick: một hạng mục trọn vẹn, đủ PHA A→C. Chỉ `THỢ-CODE` ghi file `lib/`/`test/`.

## Tick log

| Tick | Hạng mục | Nhánh/SHA | SOI-CODE | SOI-UIUX | TRƯỞNG-TEST | Kết cục |
|------|----------|-----------|----------|----------|-------------|---------|
| 1 | T1 — tách live test bằng `@Tags` | — | — | — | — | đang chạy |

## Ghi chú tick 1 (T1)

- **Mục tiêu:** `truyenqq_live_test.dart` (và mọi test đụng mạng thật) gắn `@Tags(['live'])`; thêm `dart_test.yaml` loại `live` khỏi suite mặc định → `flutter test` offline xanh, không nhầm lỗi code với lỗi mạng.
- **Bối cảnh:** TONG-HOP gate mục 2 nhắc `screens_smoke_test.dart` đỏ 2 case (Home/Detail) do dựng với MockClient — kiểm trong PHA A xem có dính mạng thật không.
- **Thứ tự:** B2/B4 đóng (e4e87db) → không còn B mở. Ưu tiên kế tiếp = hạ tầng test → T1 trước T2 (đúng thứ tự backlog + là tiền đề gate).
