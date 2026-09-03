import 'package:flutter/material.dart';

import '../../services/sync/sync_code.dart';
import '../../theme/tokens.dart';

/// Hỏi mã đồng bộ của máy kia. Trả `null` nếu huỷ.
///
/// Kiểm mã ngay khi gõ (chứ không đợi bấm nút) vì gõ sai một ký tự là trỏ sang
/// một document hoàn toàn khác — im lặng tạo ra tủ truyện trống thay vì báo lỗi
/// sẽ khiến người dùng tưởng đồng bộ hỏng.
Future<SyncCode?> askSyncCode(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<SyncCode>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) {
        final parsed = SyncCode.tryParse(controller.text);
        return AlertDialog(
          title: const Text('Nhập mã đồng bộ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mở app ở máy đã bật đồng bộ, chép mã ở đó rồi gõ vào đây.',
              ),
              const SizedBox(height: AppSpace.normal),
              TextField(
                controller: controller,
                autofocus: true,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  letterSpacing: 1.2,
                ),
                decoration: const InputDecoration(
                  hintText: 'XXXX-XXXX-XXXX-XXXX-XXXX',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: parsed == null
                  ? null
                  : () => Navigator.pop(dialogContext, parsed),
              child: const Text('Kết nối'),
            ),
          ],
        );
      },
    ),
  );
}

/// Xác nhận trước khi tắt đồng bộ — nói rõ cái gì mất, cái gì không.
Future<bool?> askDisableSync(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Tắt đồng bộ?'),
    content: const Text(
      'Máy này sẽ quên mã đồng bộ. Tủ truyện và tiến độ trên máy vẫn còn '
      'nguyên, dữ liệu trên mạng cũng không bị xoá — gõ lại đúng mã là kết '
      'nối lại được.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Huỷ'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialogContext, true),
        child: const Text('Tắt'),
      ),
    ],
  ),
);
