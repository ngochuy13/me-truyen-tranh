# LOOP — Soi UI/UX + hiệu năng theo vùng (dán nguyên khối)

> Chế độ **Loop**: mỗi tick soi **một vùng màn hình** qua 5 lăng kính, ghi phát hiện vào sổ, **sửa tại chỗ thứ nhỏ và chắc**, ghi nợ thứ to.
> Sổ phát hiện: `docs/uiux-findings.md` · nhật ký tick: `docs/research-loop-uiux-<ngày>.md`.

---

**MỤC TIÊU MỖI TICK:** vùng được chọn không còn lỗi "đúng nguyên lý" chưa được ghi; phát hiện nào cost **S và không chạm goal đang mở** thì sửa xong trong tick, có gate xanh.

## Bối cảnh
- Repo `/Users/macbook/WorkPlace/Hackathon/me-truyen-tranh` · `main` · Flutter `/Users/macbook/WorkPlace/Flutter/flutter/bin/flutter`.
- Token duy nhất: `lib/theme/tokens.dart` + `app_theme.dart` (hệ "Grid calm": accent `#2F5BEA`, hairline + shadow mềm, bo control 8 / card 12 / menu 6, system font). Repo tham chiếu style: `me-truyen-chu/lib/theme/`.
- Widget dùng chung: `lib/widgets/` (`glass_card`, `manga_card`, `manga_cover`, `status_views`, `load_more_footer`…) — **dùng cái có sẵn trước khi tạo widget mới**.
- Đã có: `Semantics`/tooltip cho reader và nút icon; lazy list ở detail/library; `memCacheWidth` cho bìa; `TtlCache` cho API.

## Bảng vùng (xoay vòng; ghi ngày soi gần nhất vào cột cuối trong nhật ký)
| # | Vùng | File chính |
|---|------|-----------|
| 1 | Mới cập nhật (Home) | `pages/home_page.dart` (404 dòng — cần tách) |
| 2 | Chi tiết truyện | `pages/detail_page.dart` + `pages/detail/*` |
| 3 | Reader | `pages/reader_page.dart` + `pages/reader/*` |
| 4 | Tải truyện | `pages/downloads_page.dart` + `services/download/*` |
| 5 | Thư viện | `pages/library_page.dart` + `history_store` / `library_store` |
| 6 | Nguồn (Plugin) + Cài đặt | `pages/plugins_page.dart` + `pages/settings/*` |
| 7 | Đóng gói + Ảnh trùng (vỏ) | `pages/package_page.dart`, `pages/duplicates_page.dart` |
| 8 | Vỏ app / điều hướng / theme | `main.dart`, `theme/*`, `widgets/*` |

Chọn vùng **lâu chưa soi nhất**; vùng vừa có commit lớn được ưu tiên.

## 5 lăng kính (mỗi cái phải có kết luận "sạch" hoặc phát hiện kèm `file:line`)
1. **HIỆU NĂNG** — rebuild thừa (`notifyListeners` dày, subscribe cả store), build trong `build()`, list non-lazy (`...map` vào children), decode ảnh full-size, gọi mạng lặp không cache, I/O toàn file ở hot-path.
2. **ĐỘ BỀN** — `Future` không catch trong `initState`, `setState` sau `dispose`/không check `mounted`, lỗi hiện thô `e.toString()`, `return` im lặng, không retry chỗ mạng chập chờn.
3. **UI** — bỏ qua token (màu/`fontSize` hardcode), text không `maxLines`/`overflow`, vùng chạm < 48dp, layout vỡ khi textScaler lớn / màn hẹp < 720, sáng-tối lệch.
4. **UX** — hành động phá huỷ không xác nhận, trạng thái rỗng/lỗi không nói được lý do + cách xử lý, thao tác offline lại cần mạng, tiến độ nhảy lùi, số liệu đếm sai nguồn.
5. **A11Y** — nút chỉ icon thiếu tooltip/Semantics, toggle không có trạng thái đọc được, thứ tự focus.

## Các bước một tick
1. Mở nhật ký `docs/research-loop-uiux-<ngày>.md` (tạo nếu chưa có): ghi vùng, file đã đọc.
2. Đọc **toàn bộ** file của vùng. Với mỗi lăng kính: ghi sạch hoặc phát hiện. Mỗi phát hiện: `ID` (`UX-<vùng>-NN`), lăng kính, `file:line`, mô tả một câu, mức **S/M/L**, cờ *đúng nguyên lý* / *CHƯA ĐO*.
3. Phân loại: **sửa ngay** (S, cục bộ, không chạm goal/loop khác đang mở) · **ghi nợ** (M/L hoặc cần quyết định sản phẩm — hỏi chủ repo bằng câu ngắn trong sổ, không tự quyết).
4. Sửa: nhánh `uiux/<slug>` từ `main`, `impact` + grep symbol, sửa nhỏ nhất, test widget/unit cho thứ vừa sửa, gate `analyze 0 · test xanh · format 0`, `detect_changes()`, commit `fix(ui/ux): ...`.
5. Ghi ✅/nợ vào `docs/uiux-findings.md` (gạch ID đã sửa, kèm SHA). Nhật ký ghi: đã xem, phát hiện, đã sửa, không sửa và lý do.

## Cấm
- Tạo hệ màu/typography thứ hai ngoài `tokens.dart`.
- Redesign một màn trong tick soi — loop này **sửa lỗi nguyên lý**, không làm lại giao diện.
- Sửa logic parse/tải nguồn (thuộc loop nguồn) hay hạ tầng lớn (thuộc goal tối ưu) — chỉ ghi nợ kèm ID.
- Kết luận "sạch" mà không nêu file đã đọc.

## Kết thúc tick
Dán: vùng, số phát hiện mới / đã sửa / ghi nợ, SHA, output gate, vùng đề xuất tick sau.
