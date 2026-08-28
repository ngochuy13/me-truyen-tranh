import 'package:flutter/material.dart';

import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';
import '../widgets/glass_card.dart';

/// Màn Plugin — quản lý nguồn truyện (mirror `source_page.dart` của chu): liệt
/// kê **toàn bộ** nguồn đã đăng ký (không chỉ nguồn có backend chạy thật), tìm
/// nhanh theo tên/host/mô tả, bấm để chuyển sang nguồn đó.
class PluginsPage extends StatefulWidget {
  final MangaApi api;
  const PluginsPage({super.key, required this.api});

  @override
  State<PluginsPage> createState() => _PluginsPageState();
}

class _PluginsPageState extends State<PluginsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _switch(MangaSource s) async {
    final changed = await _trySwitch(s);
    if (!mounted) return;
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
      await widget.api.switchSource(s);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Lọc nhanh theo tên/host/mô tả — ~60 nguồn nên gõ 2-3 ký tự là thấy.
  bool _matches(MangaSource s) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return s.label.toLowerCase().contains(q) ||
        s.host.toLowerCase().contains(q) ||
        s.description.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final sources = [
      for (final s in SourceRegistry.all)
        if (_matches(s)) s,
    ];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Plugin', style: theme.textTheme.headlineSmall),
          Text(
            'Quản lý nguồn truyện',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: AppSpace.normal),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Lọc theo tên, host, mô tả…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xoá bộ lọc',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.loose),
          ValueListenableBuilder<MangaSource>(
            valueListenable: widget.api.sourceListenable,
            builder: (context, current, _) => Column(
              children: [
                for (final s in sources)
                  _SourceTile(
                    source: s,
                    active: s == current,
                    isHealthy: s == current
                        ? widget.api.sourceHealthy.value
                        : true,
                    onTap: s == current || !s.hasBackend
                        ? null
                        : () => _switch(s),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            'App Electron gốc có 60+ nguồn scrape (Node native); bản Flutter '
            'này chỉ một số nguồn có backend chạy thật — nguồn không có backend '
            'hiện để biết (xám, không chọn được). Dùng ô tìm để tìm nguồn.',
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
    final unavailable = !source.hasBackend;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: Opacity(
        // Nguồn chưa port backend: nhìn là biết không chọn được, đừng để trông
        // như chỉ là "đang được chọn".
        opacity: unavailable ? 0.5 : 1,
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
                    if (unavailable) ...[
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'Chưa có backend — đăng ký để quản lý, chưa đọc được.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textFaint,
                        ),
                      ),
                    ] else if (!active || isHealthy) ...[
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
          child: Icon(icon, size: 16, color: p.textFaint),
        ),
      ),
    );
  }
}
