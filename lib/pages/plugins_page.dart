import 'package:flutter/material.dart';

import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';
import '../widgets/glass_card.dart';

/// Màn Plugin — quản lý nguồn truyện (mirror app Electron cũ). Bấm vào một
/// nguồn để chuyển sang nguồn đó.
class PluginsPage extends StatelessWidget {
  final MangaApi api;
  const PluginsPage({super.key, required this.api});

  Future<void> _switch(BuildContext context, MangaSource s) async {
    final changed = await _trySwitch(s);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          changed
              ? 'Đã chuyển sang nguồn "${s.label}".'
              : 'Đã chuyển tạm thời sang "${s.label}", nhưng chưa lưu được '
                    'lựa chọn — mở lại app sẽ quay về nguồn trước.',
        ),
      ),
    );
  }

  /// Đổi nguồn; trả về `false` nếu đổi được trong bộ nhớ nhưng **chưa lưu**
  /// được xuống đĩa. `switchSource` đổi nguồn (bắn listener cho Home nạp lại)
  /// trước khi ghi prefs — lỗi ở bước lưu là nửa vời, phải cho người dùng biết
  /// chứ không để nó trôi thành ngoại lệ im lặng trong vùng async.
  Future<bool> _trySwitch(MangaSource s) async {
    try {
      await api.switchSource(s);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Plugin', style: theme.textTheme.headlineSmall),
          Text(
            'Quản lý nguồn truyện',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: AppSpace.loose),
          ValueListenableBuilder<MangaSource>(
            valueListenable: api.sourceListenable,
            builder: (context, current, _) => Column(
              children: [
                for (final s in api.sources)
                  _SourceTile(
                    source: s,
                    active: s == current,
                    onTap: s == current ? null : () => _switch(context, s),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            'App Electron gốc có 60+ nguồn scrape (Node native). Trong bản '
            'Flutter này chỉ nguồn REST đang chạy thật; các nguồn còn lại là '
            'đăng ký metadata để quản lý/ghi nhận lựa chọn.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final MangaSource source;
  final bool active;
  final VoidCallback? onTap;
  const _SourceTile({
    required this.source,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpace.normal),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: p.accentWash,
              child: Icon(
                Icons.extension_outlined,
                size: 20,
                color: p.accentOnSurface,
              ),
            ),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          source.label,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (active) ...[
                        const SizedBox(width: AppSpace.tight),
                        _ActivePill(color: p.online),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(source.host, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    source.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivePill extends StatelessWidget {
  final Color color;
  const _ActivePill({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Đang dùng',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}
