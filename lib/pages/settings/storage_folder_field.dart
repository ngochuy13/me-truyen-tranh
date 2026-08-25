import 'dart:io';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Ô chọn thư mục tải truyện: gõ tay hoặc bấm nút chọn, kèm lối về mặc định.
///
/// iOS không cho app ghi ra ngoài sandbox nên chỉ hiển thị, không cho sửa.
class StorageFolderField extends StatelessWidget {
  final TextEditingController controller;
  final bool isDefault;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onPick;
  final VoidCallback onReset;
  final VoidCallback onOpen;

  const StorageFolderField({
    super.key,
    required this.controller,
    required this.isDefault,
    required this.onSubmitted,
    required this.onPick,
    required this.onReset,
    required this.onOpen,
  });

  /// Nền tảng có cho chọn thư mục ngoài vùng của app hay không.
  static bool get editable => !Platform.isIOS && !Platform.isAndroid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.folder_outlined, color: p.accentOnSurface),
            const SizedBox(width: AppSpace.loose),
            Text('Thư mục tải truyện', style: theme.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        TextField(
          controller: controller,
          enabled: editable,
          onSubmitted: onSubmitted,
          style: theme.textTheme.bodySmall,
          decoration: InputDecoration(
            isDense: true,
            suffixIcon: editable
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Chọn thư mục',
                        icon: const Icon(Icons.folder_open, size: 20),
                        onPressed: onPick,
                      ),
                      IconButton(
                        tooltip: 'Về mặc định',
                        icon: const Icon(Icons.restart_alt, size: 20),
                        onPressed: isDefault ? null : onReset,
                      ),
                    ],
                  )
                : null,
          ),
        ),
        const SizedBox(height: AppSpace.tight),
        Row(
          children: [
            Expanded(
              child: Text(
                editable
                    ? 'Chọn thư mục hoặc gõ đường dẫn rồi nhấn Enter. Thư mục '
                          'sẽ được tạo nếu chưa có. Chương đã tải trước đó '
                          'vẫn nằm ở thư mục cũ.'
                    : 'Thư mục do hệ điều hành quản lý, không đổi được trên '
                          'nền tảng này.',
                style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
              ),
            ),
            if (Platform.isMacOS || Platform.isWindows || Platform.isLinux)
              TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.launch, size: 16),
                label: const Text('Mở'),
              ),
          ],
        ),
      ],
    );
  }
}
