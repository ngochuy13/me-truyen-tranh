# Research — đề xuất tính năng bản Flutter (2026-08-25)

> Sổ đề xuất tính năng từ `SĂN-TÍNH-NĂNG`, theo cú PHA A của team-loop-goal.
> Trọng tâm tick hiện tại: hạ tầng test (T1). Các đề xuất này dùng cho tick **F** sau này.

**Bối cảnh:** 8 tab (`lib/main.dart`); 2 backend thật (`lib/services/manga_api.dart:17-19`); lưu `shared_preferences` + file JSON (`lib/services/storage/persist.dart`); download gần đây có test, nhưng `LibraryStore`/`HistoryStore`/`MangaApi` là vùng 0 test.

## Đề xuất 1 — "Chương mới" cho tủ truyện (theo dõi + tự dò chương mới, local, không cần BE) — chọn làm trước

| Ô | Nội dung |
|---|---|
| Người đọc | Badge/đếm "n chương mới" cho từng truyện follow trong Thư viện; đánh dấu chương mới trong danh sách chương ở chi tiết. |
| App đã có | `library_store.dart` (toggle/items), `history_store.dart` (lịch sử + tiến độ), `MangaApi.fetchChapters` (`manga_api.dart:111-112`) qua `TtlCache` 60s. Chưa có: so chương cũ/new, badge, nơi lưu "đã biết" (cần `lastReadChapterId` trong `HistoryEntry` `history_store.dart:10-29`). |
| Sửa ở đâu | `history_store.dart` (+migration field), `updates_store.dart` mới, `library_page.dart` (badge), `detail_page.dart` (mark chương mới). |
| Chi phí | M |
| Phụ thuộc | `http`/`TtlCache` có sẵn; chỉ chạy cho 2 backend thật. |
| Rủi ro | Gọi mạng/từng truyện → giới hạn TTL + quét khi mở app. Đụng `HistoryEntry`/`LibraryStore` = vùng 0 test → thêm test đơn vị `updates_store` (pure). |
| Vì sao làm trước | Giá trị cao nhất (điểm quen Tachiyomi mà app thiếu), không cần BE, tái dùng store có sẵn, rủi ro vùng-0-test che được bằng test pure. |

## Đề xuất 2 — Sao lưu / khôi phục dữ liệu (tủ + lịch sử + source + manifest) trong Cài đặt

| Ô | Nội dung |
|---|---|
| Người đọc | Đổi máy/cài lại không mất state; xuất `.json` / import lại trong app. |
| App đã có | State nằm trong `lib/services/storage/persist.dart` (`fileFor` → docs dir): `library.json`, `history.json`, `downloads.json` (`download_manager.dart:63-74`), source qua `SourceStore.write` (`manga_api.dart:65`). `settings_page.dart` đã có nút chọn thư mục + `file_picker` (bắt `MissingPluginException` `settings_page.dart:98`). |
| Sửa ở đâu | `settings_page.dart` (SettingTile Sao lưu/Khôi phục), `persist.dart` (`exportAll()`/`importMap()` validate), `main.dart:_bootstrap`. Chỉ backup file state, không đụng thư mục manga. |
| Chi phí | S–M |
| Phụ thuộc | `file_picker ^11.0.2` có trong pubspec; desktop OK, iOS/web hạn chế native picker. `share_plus` chưa verify. |
| Rủi ro | Import JSON hỏng phải validate (try/catch; `PersistFile.readMap` trả `{}` khi JSON lỗi). Đụng `persist`/store = vùng 0 test nhưng file nhỏ; thêm test round-trip `exportAll→import`. |

## Đề xuất 3 — Mở/đọc file CBZ có sẵn trên máy (import thư viện ngoài)

| Ô | Nội dung |
|---|---|
| Người đọc | Bấm "Mở CBZ" trong Thư viện là đọc bộ truyện bỏ sẵn trong máy, không tải lại (so HakuNeko/Komga). |
| App đã có | Giải nén zip bằng `archive` (`package_page.dart:56-61` `ZipEncoder`; `archive ^4.0.9` trong pubspec — có `ZipDecoder`), `ReaderStrip` (`reader/reader_strip.dart`), `file_picker` (`settings_page.dart:93`), `library_page.dart`. |
| Sửa ở đâu | `library_page.dart` (nút Mở CBZ + picker), `services/offline_archive.dart` mới (decode zip, list ảnh, cache tạm), `reader_page.dart` (cho `ReaderPage` nhận `List<String>` ảnh local — `_loadPages` `reader_page.dart:80-114` hiện cứng theo `fetchChapterPages`). |
| Chi phí | L |
| Phụ thuộc | `archive`/`file_picker` đã có (pure Dart); macOS sandbox/web là nghẽn native picker. Không port PDF/EPUB/RAR (Flutter không có sharp/pdfkit/epub2). Giới hạn CBZ/zip. |
| Rủi ro | CBZ lớn giải nén vào RAM/tmp → đọc entry lười + dọn tmp. Đụng `ReaderPage`/`ReaderStrip` (đã có `reader_strip_test.dart`). Chi phí cao nhất. |

## Không đề xuất (đã có / đã xử / không port được)
- Referer khi tải — đã sửa (`download_manager.dart:406-409`). Huỷ download — đã có (`download_manager.dart:246-260`).
- CBZ export — đã có (`package_page.dart:49-71`). Parallel download — đã có pool (`download_manager.dart:374-401`).
- PDF render / EPUB (Electron F3/F5/F7) — cần sharp/pdfkit/epub2 (Node native), Flutter không có.

## Kết luận
Làm **Đề xuất 1** trước (giá trị cao, không cần BE, test pure che vùng-0-test); Đề xuất 2 rẻ an toàn kế tiếp; Đề xuất 3 để cuối.
