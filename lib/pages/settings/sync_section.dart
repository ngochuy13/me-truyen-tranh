import 'package:flutter/material.dart';

import '../../services/sync/sync_code.dart';
import '../../services/sync/sync_service.dart';
import '../../theme/tokens.dart';
import 'setting_tile.dart';

/// Mục Đồng bộ trong Cài đặt: bật mã đồng bộ nhiều máy, hiện trạng thái, tắt.
///
/// Luồng: máy đầu tiên "Tạo mã mới" rồi chép mã sang máy kia; máy sau dán mã
/// vào. Không có đăng ký tài khoản — mã chính là danh tính (xem `SyncCode`).
class SyncSection extends StatefulWidget {
  const SyncSection({super.key});

  @override
  State<SyncSection> createState() => _SyncSectionState();
}

class _SyncSectionState extends State<SyncSection> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SyncStatus>(
      valueListenable: SyncService.instance.status,
      builder: (context, status, _) {
        final enabled = SyncService.instance.enabled;
        if (!enabled) {
          return Column(
            children: [
              SettingTile(
                icon: Icons.sync_outlined,
                title: 'Đồng bộ nhiều máy',
                subtitle: 'Tắt — đang đọc giữ trên máy này',
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.normal),
                // Wrap thay vì Row: hai nút xuống hàng khi màn hẹp thay vì
                // tràn ngang (Row overflow đã bắt được ở smoke test).
                child: Wrap(
                  spacing: AppSpace.tight,
                  runSpacing: AppSpace.tight,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _createCode,
                      icon: const Icon(Icons.add),
                      label: const Text('Tạo mã mới'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _enterCode,
                      icon: const Icon(Icons.input),
                      label: const Text('Nhập mã'),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            SettingTile(
              icon: Icons.sync,
              title: 'Đồng bộ nhiều máy',
              subtitle: _subtitle(status),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.normal),
              child: Wrap(
                spacing: AppSpace.tight,
                runSpacing: AppSpace.tight,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: status.busy ? null : _syncNow,
                    icon: Icon(status.busy ? Icons.sync : Icons.sync_outlined),
                    label: Text(
                      status.busy ? 'Đang đồng bộ...' : 'Đồng bộ ngay',
                    ),
                  ),
                  TextButton(onPressed: _disable, child: const Text('Tắt')),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _subtitle(SyncStatus s) {
    if (s.message.isNotEmpty) return s.message;
    return 'Bật — mã ${SyncService.instance.code?.pretty}';
  }

  Future<void> _createCode() async {
    final code = SyncCode.generate();
    await _confirmEnable(code, isNew: true);
  }

  Future<void> _enterCode() async {
    final controller = TextEditingController();
    final input = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhập mã đồng bộ'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'XXXX-XXXX-XXXX-XXXX-XXXX',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Bật đồng bộ'),
          ),
        ],
      ),
    );
    if (input == null || input.trim().isEmpty || !mounted) return;
    try {
      final code = SyncCode.parse(input);
      await _confirmEnable(code, isNew: false);
    } on SyncCodeException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _confirmEnable(SyncCode code, {required bool isNew}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isNew ? 'Mã đồng bộ mới' : 'Bật đồng bộ?'),
        content: Text(
          isNew
              ? 'Chép mã này sang máy kia (Cài đặt → Đồng bộ → Nhập mã). '
                    'Kẻ chép được mã thì đọc được tủ truyện của bạn:\n\n'
                    '${code.pretty}'
              : 'Nhập mã này thì máy này trộn chung tủ truyện & tiến độ với '
                    'những máy cùng mã.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Đồng ý'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await SyncService.instance.enableWith(code);
      _snack('Đã bật đồng bộ.');
    } catch (e) {
      _snack(SyncService.describe(e));
    }
  }

  Future<void> _syncNow() async {
    try {
      final r = await SyncService.instance.syncNow();
      _snack(r.summary);
    } catch (e) {
      _snack(SyncService.describe(e));
    }
  }

  Future<void> _disable() async {
    await SyncService.instance.disable();
    _snack('Đã tắt đồng bộ trên máy này.');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
