import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/sync/sync_code.dart';
import '../../services/sync/sync_service.dart';
import '../../theme/tokens.dart';
import 'sync_dialogs.dart';

/// Khối "Đồng bộ nhiều máy" trong Cài đặt: bật bằng một mã, mọi máy gõ cùng mã
/// là chung tủ truyện. Không có backend riêng — dữ liệu nằm mã hoá trên
/// Firestore (xem [SyncService]).
///
/// Dựng cùng một khuôn với [BackupSection] ngay phía trên: hàng tiêu đề có
/// icon, rồi control, rồi một đoạn giải thích nhạt màu.
class SyncSection extends StatefulWidget {
  const SyncSection({super.key});

  @override
  State<SyncSection> createState() => _SyncSectionState();
}

class _SyncSectionState extends State<SyncSection> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final sync = SyncService.instance;
    return ValueListenableBuilder<SyncStatus>(
      valueListenable: sync.status,
      builder: (context, status, _) {
        final code = sync.code;
        final running = _busy || status.busy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sync, color: p.accentOnSurface),
                const SizedBox(width: AppSpace.loose),
                Text('Đồng bộ nhiều máy', style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: AppSpace.tight),
            if (code == null)
              _off(running)
            else
              _on(code, status, running),
            const SizedBox(height: AppSpace.tight),
            Text(
              code == null
                  ? 'Bật ở máy này để lấy một mã đồng bộ, rồi gõ đúng mã đó ở '
                        'máy khác. Tủ truyện và chỗ đọc dở tự khớp giữa các '
                        'máy. Dữ liệu được mã hoá bằng chính mã đó — không có '
                        'mã thì không ai đọc được, kể cả chỗ lưu.'
                  : 'Giữ mã này cẩn thận: mất mã là mất đường vào dữ liệu đã '
                        'đồng bộ, và ai có mã cũng đọc được tủ truyện của bạn.',
              style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
            ),
          ],
        );
      },
    );
  }

  Widget _off(bool running) => Row(
    children: [
      Expanded(
        child: FilledButton.tonalIcon(
          onPressed: running ? null : _enable,
          icon: const Icon(Icons.cloud_sync_outlined, size: 18),
          label: const Text('Bật đồng bộ'),
        ),
      ),
      const SizedBox(width: AppSpace.normal),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: running ? null : _join,
          icon: const Icon(Icons.login_outlined, size: 18),
          label: const Text('Nhập mã có sẵn'),
        ),
      ),
    ],
  );

  Widget _on(SyncCode code, SyncStatus status, bool running) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CodeBox(code: code, onCopied: _snack),
        const SizedBox(height: AppSpace.tight),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: running ? null : _syncNow,
                icon: running
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync, size: 18),
                label: Text(running ? 'Đang đồng bộ...' : 'Đồng bộ ngay'),
              ),
            ),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: running ? null : _disable,
                icon: const Icon(Icons.link_off, size: 18),
                label: const Text('Tắt'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          _statusLine(status),
          style: theme.textTheme.bodySmall?.copyWith(
            color: status.phase == SyncPhase.error
                ? theme.colorScheme.error
                : context.palette.textFaint,
          ),
        ),
      ],
    );
  }

  /// Máy đầu tiên: sinh mã rồi bật luôn. Không hỏi lại — mã hiện ngay trong ô
  /// chép được ở trên, đọc ở đó tiện hơn đọc trong một hộp thoại đã tắt.
  Future<void> _enable() => _runEnable(SyncCode.generate());

  Future<void> _join() async {
    final code = await askSyncCode(context);
    if (code == null) return;
    await _runEnable(code);
  }

  Future<void> _runEnable(SyncCode code) => _guard(() async {
    final result = await SyncService.instance.enableWith(code);
    _snack('Đã bật đồng bộ. ${result.summary}');
  });

  Future<void> _syncNow() => _guard(() async {
    final result = await SyncService.instance.syncNow();
    _snack(result.summary);
  });

  Future<void> _disable() async {
    if (await askDisableSync(context) != true) return;
    await SyncService.instance.disable();
    _snack('Đã tắt đồng bộ trên máy này.');
  }

  /// Mọi thao tác chạm mạng đều đi qua đây: khoá nút, đổi lỗi thành câu tiếng
  /// Việt, và luôn mở khoá lại kể cả khi ném.
  Future<void> _guard(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      _snack(SyncService.describe(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _statusLine(SyncStatus status) {
    if (status.phase == SyncPhase.error) return status.message;
    final at = status.lastSyncAt;
    if (at == null) return 'Chưa đồng bộ lần nào.';
    return 'Đồng bộ lần cuối: ${_when(at)}.';
  }

  static String _when(DateTime at) {
    final gap = DateTime.now().difference(at);
    if (gap.inMinutes < 1) return 'vừa xong';
    if (gap.inHours < 1) return '${gap.inMinutes} phút trước';
    if (gap.inDays < 1) return '${gap.inHours} giờ trước';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(at.day)}/${two(at.month)} ${two(at.hour)}:${two(at.minute)}';
  }
}

/// Mã hiện to, bấm là chép — máy sau cần gõ lại đúng chuỗi này.
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code, required this.onCopied});

  final SyncCode code;
  final void Function(String message) onCopied;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InkWell(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: code.pretty));
        onCopied('Đã chép mã đồng bộ.');
      },
      borderRadius: BorderRadius.circular(AppControl.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.normal,
          vertical: AppSpace.tight,
        ),
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: BorderRadius.circular(AppControl.radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                code.pretty,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'monospace',
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.copy_outlined, size: 18, color: p.textFaint),
          ],
        ),
      ),
    );
  }
}
