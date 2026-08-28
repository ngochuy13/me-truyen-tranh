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
                    isHealthy:
                        s == current ? api.sourceHealthy.value : true,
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

  /// Nguồn đang dùng có live không — chỉ nguồn active mới có ngữ nghĩa
  /// (backend chỉ dựng cho nguồn đang chọn); nguồn khác coi là khoẻ.
  final bool isHealthy;
  final VoidCallback? onTap;
  const _SourceTile({
    required this.source,
    required this.active,
    required this.isHealthy,
    required this.onTap,
  });

  /// Các badge khả năng đáng hiện (mirror `_badges` của `source_page.dart` chu):
  /// icon-only + `Tooltip` + `Semantics` cho screen-reader. Chỉ hiện khả năng
  /// "đáng nói", tránh phủ icon nền cho mọi nguồn.
  List<Widget> _capabilityBadges(MangaSource s) {
    final caps = s.capabilities;
    return [
      if (caps.lang)
        const _CapabilityBadge(
          icon: Icons.language_outlined,
          tooltip: 'Đa ngôn ngữ',
          semantics: 'Hỗ trợ đổi ngôn ngữ nội dung',
        ),
      if (caps.genreFilter)
        const _CapabilityBadge(
          icon: Icons.category_outlined,
          tooltip: 'Lọc thể loại',
          semantics: 'Hỗ trợ lọc theo thể loại',
        ),
      if (caps.authorBrowse)
        const _CapabilityBadge(
          icon: Icons.person_search_outlined,
          tooltip: 'Truyện cùng tác giả',
          semantics: 'Hỗ trợ tra truyện cùng tác giả',
        ),
    ];
  }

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
                        _ActivePill(
                          color: isHealthy ? p.online : p.warn,
                          label: isHealthy ? 'Đang dùng' : 'Có thể lỗi',
                        ),
                      ],
                      // Badge khả năng — chỉ hiện thứ đáng nói (icon + tooltip +
                      // semantics cho screen-reader).
                      ..._capabilityBadges(source),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(source.host, style: theme.textTheme.bodySmall),
                  if (!active || isHealthy) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      source.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      'Nguồn này có vẻ đang lỗi — kiểm tra mạng rồi thử lại.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.warn,
                      ),
                    ),
                  ],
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
  final String label;
  const _ActivePill({required this.color, this.label = 'Đang dùng'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

/// Badge icon nhỏ cho một khả năng nguồn — dùng `Tooltip` + `Semantics` để cả
/// người dùng mouse (hover) lẫn screen-reader hiểu được, không chỉ là icon trơn.
class _CapabilityBadge extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String semantics;
  const _CapabilityBadge({
    required this.icon,
    required this.tooltip,
    required this.semantics,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: semantics,
      child: Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpace.tight),
          child: Icon(
            icon,
            size: 16,
            color: p.textFaint,
          ),
        ),
      ),
    );
  }
}
