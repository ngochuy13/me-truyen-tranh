import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../services/backup/backup_service.dart';
import '../../theme/tokens.dart';

/// Khối "Sao lưu" trong Cài đặt: xuất dữ liệu đọc ra file JSON rồi nhập lại ở
/// máy khác. Không cần máy chủ — file tự bưng qua Zalo/Drive/USB.
///
/// Nhập là **trộn** (mỗi truyện giữ chương đọc xa nhất), riêng cài đặt thì hỏi
/// trước vì nó đè. Không chứa mật khẩu hay phiên đăng nhập.
class BackupSection extends StatefulWidget {
  const BackupSection({super.key});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final json = await BackupService().exportJson();
      final bytes = Uint8List.fromList(utf8.encode(json));
      final saved = await saveBackupFile(
        BackupService.fileNameFor(DateTime.now()),
        bytes,
      );
      if (!mounted) return;
      if (!saved) return; // người dùng bấm huỷ
      _snack('Đã lưu file sao lưu.');
    } catch (e) {
      if (mounted) _snack('Không xuất được file sao lưu: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final bytes = await pickBackupFile();
      if (!mounted || bytes == null) return; // huỷ
      // Giải mã + kiểm định dạng TRƯỚC khi hỏi: file hỏng thì đừng bắt người
      // dùng trả lời hộp thoại rồi mới báo lỗi.
      final data = BackupService.decode(utf8.decode(bytes));
      final restoreSettings = await _askRestoreSettings();
      if (!mounted || restoreSettings == null) return; // huỷ
      final report = await BackupService().import(
        data,
        restoreSettings: restoreSettings,
      );
      if (!mounted) return;
      _snack(
        report.settingsRestored
            ? '${report.summary} Khởi động lại app để áp dụng cài đặt.'
            : report.summary,
      );
    } on BackupFormatException catch (e) {
      if (mounted) _snack(e.message);
    } on FormatException {
      if (mounted) _snack('File không phải văn bản JSON.');
    } catch (e) {
      if (mounted) _snack('Không nhập được file sao lưu: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Hỏi trước khi nhập: có lấy luôn cài đặt của máy kia không. Trả `null` khi
  /// huỷ. Đây là phần **đè** duy nhất của luồng nhập — tủ truyện/tiến độ chỉ
  /// trộn nên không cần hỏi.
  Future<bool?> _askRestoreSettings() {
    var restore = false;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Nhập dữ liệu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tủ truyện, lịch sử đọc và chỗ đọc dở sẽ được trộn vào máy '
                'này — không mất gì đang có.',
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: restore,
                onChanged: (v) => setState(() => restore = v ?? false),
                title: const Text('Lấy cả cài đặt'),
                subtitle: const Text(
                  'Nền tối/sáng, lịch sử tìm, nguồn đang chọn — sẽ đè lên '
                  'cài đặt của máy này.',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, restore),
              child: const Text('Nhập'),
            ),
          ],
        ),
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.backup_outlined, color: p.accentOnSurface),
            const SizedBox(width: AppSpace.loose),
            Text('Sao lưu', style: theme.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Xuất file'),
              ),
            ),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _import,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Nhập file'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        Text(
          'Xuất tủ truyện, lịch sử đọc và cài đặt ra một file JSON; chép sang '
          'máy khác rồi Nhập là có lại. Nhập là trộn — mỗi truyện giữ chương '
          'đọc xa nhất, không đè mất tiến độ. File không chứa mật khẩu.',
          style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
        ),
      ],
    );
  }
}
