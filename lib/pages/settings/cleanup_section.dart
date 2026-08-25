import 'package:flutter/material.dart';

import '../../services/storage/storage_cleaner.dart';
import '../../theme/tokens.dart';

/// Một thao tác dọn dẹp: nút bấm, mô tả, và lời hỏi trước khi xoá (nếu cần).
typedef _Action = ({
  IconData icon,
  String label,
  String hint,
  ({String title, String body})? confirm,
  Future<CleanupOutcome> Function() run,
});

/// Khối "Dọn dẹp" trong Cài đặt.
///
/// Tự lo trọn vòng: hỏi xác nhận -> khoá nút -> chạy -> báo kết quả. Màn Cài
/// đặt chỉ cần biết đã có gì đó thay đổi để tính lại dung lượng ([onFinished]).
class CleanupSection extends StatefulWidget {
  final VoidCallback onFinished;

  const CleanupSection({super.key, required this.onFinished});

  @override
  State<CleanupSection> createState() => _CleanupSectionState();
}

class _CleanupSectionState extends State<CleanupSection> {
  /// Nhãn thao tác đang chạy (null = rảnh) — khoá cả cụm để không bấm chồng
  /// hai thao tác cùng đụng vào một thư mục.
  String? _running;

  List<_Action> get _actions => [
    (
      icon: Icons.image_outlined,
      label: 'Xoá cache ảnh',
      hint: 'Ảnh bìa và trang truyện tải tạm. Xoá xong app tự tải lại khi cần.',
      confirm: null,
      run: StorageCleaner.clearImageCache,
    ),
    (
      icon: Icons.healing_outlined,
      label: 'Dọn mục hỏng',
      hint:
          'Chương ghi là "đã tải" nhưng file không còn — hay gặp sau khi đổi '
          'thư mục lưu. Chỉ sửa sổ sách, không xoá file nào.',
      confirm: null,
      run: StorageCleaner.pruneMissing,
    ),
    (
      icon: Icons.folder_delete_outlined,
      label: 'Xoá file CBZ',
      hint: 'File đã xuất ở màn Đóng gói. Chương đã tải vẫn còn nguyên.',
      confirm: (
        title: 'Xoá file CBZ đã xuất?',
        body:
            'Mọi file .cbz trong thư mục xuất sẽ bị xoá, không hoàn tác được.',
      ),
      run: StorageCleaner.deleteExports,
    ),
    (
      icon: Icons.delete_sweep_outlined,
      label: 'Xoá chương đã tải',
      hint: 'Giải phóng nhiều chỗ nhất. Tủ truyện và lịch sử đọc vẫn giữ.',
      confirm: (
        title: 'Xoá tất cả chương đã tải?',
        body:
            'Ảnh của mọi chương sẽ bị xoá khỏi máy, không hoàn tác được. '
            'Truyện vẫn đọc online được như thường.',
      ),
      run: StorageCleaner.deleteAllChapters,
    ),
  ];

  Future<void> _run(_Action action) async {
    final confirm = action.confirm;
    if (confirm != null && !await _ask(confirm.title, confirm.body)) return;

    setState(() => _running = action.label);
    try {
      final outcome = await action.run();
      _snack(outcome.message);
    } catch (e) {
      // Xoá file hỏng giữa chừng là chuyện có thật (quyền, ổ ngoài rút ra).
      // Nói ra thay vì im lặng như thể đã xong.
      _snack('${action.label} thất bại: $e');
    } finally {
      if (mounted) setState(() => _running = null);
      widget.onFinished();
    }
  }

  Future<bool> _ask(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    return ok ?? false;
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
            Icon(Icons.cleaning_services_outlined, color: p.accentOnSurface),
            const SizedBox(width: AppSpace.loose),
            Text('Dọn dẹp', style: theme.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        for (final action in _actions) ...[
          _ActionRow(
            icon: action.icon,
            label: action.label,
            hint: action.hint,
            destructive: action.confirm != null,
            busy: _running == action.label,
            onPressed: _running == null ? () => _run(action) : null,
          ),
          const SizedBox(height: AppSpace.tight),
        ],
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final bool destructive;
  final bool busy;
  final VoidCallback? onPressed;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.destructive,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: Text(
              hint,
              style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.normal),
        // Bề ngang cố định: cả cột nút thẳng hàng, và không nhảy cỡ khi icon
        // đổi sang spinner.
        SizedBox(
          width: 200,
          child: OutlinedButton.icon(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: destructive ? p.warn : null,
              side: BorderSide(color: destructive ? p.warn : p.divider),
            ),
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(icon, size: 18),
            label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }
}
