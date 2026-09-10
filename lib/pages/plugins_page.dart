import 'package:flutter/material.dart';

import '../services/aggregate/active_sources.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../services/sync/sync_service.dart';
import '../theme/tokens.dart';
import '../utils/vietnamese.dart';
import '../utils/responsive.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

/// Màn Plugin — quản lý nguồn truyện (mirror `source_page.dart` của chu): liệt
/// kê **toàn bộ** nguồn đã đăng ký (không chỉ nguồn có backend chạy thật), tìm
/// nhanh theo tên/host/mô tả, tắt/bật nguồn, bấm để chọn nguồn ưu tiên.
///
/// Màn này làm **hai việc tách bạch**:
///
/// * **Chọn nguồn** (bấm vào dòng): nguồn ưu tiên khi một truyện có mặt ở nhiều
///   nguồn — bản của nó đứng làm đại diện cho thẻ gộp. Trang chủ **không** còn
///   phụ thuộc lựa chọn này.
/// * **Tắt / bật nguồn** (công tắc): nguồn tắt thì không góp truyện vào trang
///   chủ lẫn tìm kiếm nữa. Đây mới là thứ đổi nội dung người dùng thấy.
class PluginsPage extends StatefulWidget {
  final MangaApi api;
  const PluginsPage({super.key, required this.api});

  @override
  State<PluginsPage> createState() => _PluginsPageState();
}

class _PluginsPageState extends State<PluginsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// Nguồn đang tắt — đọc từ [ActiveSources], nơi giữ bản trong bộ nhớ dùng
  /// chung với trang chủ. Trước đây màn này tự đọc kho async và giữ bản riêng,
  /// nên tắt nguồn xong trang chủ không hề biết.
  Set<String> get _hidden => ActiveSources.instance.hidden;

  /// Đang xem cả nguồn đã tắt (để bật lại) hay không.
  bool _showHidden = false;

  MangaApi get api => widget.api;

  @override
  void initState() {
    super.initState();
    ActiveSources.instance.addListener(_onSourcesChanged);
    // Đọc lại kho trên đĩa: màn này mở được mà không đi qua splash (deep link,
    // test), và một máy khác có thể vừa đồng bộ về trạng thái mới.
    ActiveSources.instance.load();
    // Một lượt đồng bộ chạy nền có thể tắt/bật nguồn ngay lúc màn đang mở —
    // không nghe thì danh sách đứng im cho tới lần vào lại.
    SyncService.instance.status.addListener(_reloadHidden);
  }

  @override
  void dispose() {
    SyncService.instance.status.removeListener(_reloadHidden);
    ActiveSources.instance.removeListener(_onSourcesChanged);
    _search.dispose();
    super.dispose();
  }

  void _onSourcesChanged() {
    if (mounted) setState(() {});
  }

  /// Sau một vòng đồng bộ: kho trên đĩa có thể đã đổi, kéo lại vào bản chung.
  void _reloadHidden() {
    HiddenSourceStore.read().then((ids) {
      if (!mounted) return;
      ActiveSources.instance.adopt(ids);
    });
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  /// Nguồn **đang chọn** không bao giờ tính là đã tắt — tắt nốt nó là tự nhốt
  /// mình: dòng đang chọn biến mất và hết đường đổi sang nguồn khác.
  bool _isHidden(MangaSource s) =>
      s.id != api.source.id && _hidden.contains(s.id);

  /// Số nguồn đang tắt (chỉ đếm nguồn thật có trong danh sách).
  int get _hiddenCount => SourceRegistry.all.where(_isHidden).length;

  /// Lọc theo tên, host hoặc mô tả — người dùng nhớ nguồn qua cái nào cũng có.
  /// So khớp **không dấu**: gõ "truyen qq" vẫn ra "TruyenQQ". Nguồn đã tắt chỉ
  /// lọt vào khi người dùng bấm "Xem".
  List<MangaSource> _filtered() {
    final q = foldForMatch(_query);
    return SourceRegistry.all
        .where((s) => _showHidden || !_isHidden(s))
        .where(
          (s) =>
              q.isEmpty ||
              foldForMatch(s.label).contains(q) ||
              foldForMatch(s.host).contains(q) ||
              foldForMatch(s.description).contains(q),
        )
        .toList();
  }

  /// Tắt / bật lại một nguồn, kèm snackbar **Hoàn tác** — bấm nhầm công tắc
  /// thì lấy lại được ngay, không phải đi tìm trong danh sách đã tắt.
  Future<void> _setHidden(MangaSource s, bool hide) async {
    if (hide && s.id == api.source.id) return;
    if (!await ActiveSources.instance.setHidden(s.id, hide)) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            hide
                ? 'Đã tắt ${s.label} — trang chủ không lấy truyện ở đây nữa.'
                : 'Đã bật lại ${s.label}.',
          ),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => _setHidden(s, !hide),
          ),
        ),
      );
  }

  void _clearQuery() {
    _search.clear();
    setState(() => _query = '');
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final gutter = _gutter(context);
    final shown = _filtered();
    final hiddenCount = _hiddenCount;
    return SafeArea(
      child: ContentWidth(
        maxWidth: 900,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpace.loose,
            gutter,
            AppSpace.page,
          ),
          children: [
            Text('Plugin', style: theme.textTheme.headlineSmall),
            Text(
              'Quản lý nguồn truyện',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpace.loose),
            // Danh sách nguồn dài dần theo thời gian; cuộn tìm một cái tên
            // trong hai chục thẻ cao 90px là việc không đáng phải làm.
            if (SourceRegistry.all.length > 6) ...[
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Tìm nguồn theo tên hoặc host…',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Xoá từ khoá',
                          icon: const Icon(Icons.close),
                          onPressed: _clearQuery,
                        ),
                ),
              ),
              const SizedBox(height: AppSpace.loose),
            ],
            SectionHeader(
              title: 'Nguồn có sẵn',
              trailingText: _query.isEmpty
                  ? '${shown.length} nguồn'
                  : '${shown.length}/${SourceRegistry.all.length}',
            ),
            if (hiddenCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.normal),
                child: Row(
                  children: [
                    Icon(
                      Icons.visibility_off_outlined,
                      size: 16,
                      color: p.textFaint,
                    ),
                    const SizedBox(width: AppSpace.tight + 2),
                    Expanded(
                      child: Text(
                        'Đang tắt $hiddenCount nguồn',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _showHidden = !_showHidden),
                      child: Text(_showHidden ? 'Thu lại' : 'Xem'),
                    ),
                  ],
                ),
              ),
            if (shown.isEmpty)
              EmptyView(
                icon: Icons.search_off,
                message: _query.isEmpty
                    ? 'Không còn nguồn nào hiện ra.'
                    : 'Không có nguồn nào khớp "$_query".',
                hint: hiddenCount > 0 && !_showHidden
                    ? 'Còn $hiddenCount nguồn đang tắt — xem cả nhóm đó để tìm tiếp.'
                    : null,
                action: hiddenCount > 0 && !_showHidden
                    ? FilledButton.tonalIcon(
                        onPressed: () => setState(() => _showHidden = true),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Xem nguồn đã tắt'),
                      )
                    : FilledButton.tonalIcon(
                        onPressed: _clearQuery,
                        icon: const Icon(Icons.close),
                        label: const Text('Xoá từ khoá'),
                      ),
              )
            else
              // Lồng hai nguồn sống: `sourceListenable` để đổi nguồn đang bật,
              // `sourceHealthy` để cờ "Có thể lỗi" chuyển ngay khi request mạng
              // hỏng/sống lại — không nghe thì huy hiệu đứng nguyên màu xanh.
              ValueListenableBuilder<MangaSource>(
                valueListenable: api.sourceListenable,
                builder: (context, current, _) => ValueListenableBuilder<bool>(
                  valueListenable: api.sourceHealthy,
                  builder: (context, healthy, _) => Column(
                    children: [
                      for (final s in shown)
                        _SourceTile(
                          source: s,
                          active: s == current,
                          hidden: _isHidden(s),
                          isHealthy: s == current ? healthy : true,
                          onTap: s == current || _isHidden(s) || !s.hasBackend
                              ? null
                              : () => _switch(s),
                          // Nguồn đang chọn không có công tắc: tắt nó xong là
                          // hết đường quay lại đổi nguồn khác.
                          onToggleHidden: s == current
                              ? null
                              : () => _setHidden(s, !_isHidden(s)),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpace.section),
            Text(
              'App Electron gốc có 60+ nguồn scrape (Node native). Trong bản '
              'Flutter này chỉ nguồn REST đang chạy thật; nguồn chưa có backend '
              'vẫn hiện để biết (xám, không chọn được).',
              style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final MangaSource source;
  final bool active;

  /// Đang bị giấu — chỉ hiện khi người dùng bấm "Xem", để hiện lại.
  final bool hidden;

  /// `null` = không cho giấu (nguồn đang dùng).
  final VoidCallback? onToggleHidden;

  /// Nguồn đang dùng có live không — chỉ nguồn active mới có ngữ nghĩa
  /// (backend chỉ dựng cho nguồn đang chọn); nguồn khác coi là khoẻ.
  final bool isHealthy;
  final VoidCallback? onTap;
  const _SourceTile({
    required this.source,
    required this.active,
    required this.hidden,
    required this.isHealthy,
    required this.onTap,
    required this.onToggleHidden,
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
        // như chỉ là "đang được chọn". Nguồn đã giấu vẫn đọc được nhưng phải
        // nhìn ra ngay là khác nhóm.
        opacity: unavailable ? 0.5 : (hidden ? 0.6 : 1),
        child: Row(
          children: [
            Expanded(
              child: GlassCard(
                onTap: onTap,
                padding: const EdgeInsets.all(AppSpace.normal),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: p.accentWash,
                      child: Icon(
                        hidden
                            ? Icons.visibility_off_outlined
                            : Icons.extension_outlined,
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
                          Text(
                            hidden ? 'Đã tắt · ${source.host}' : source.host,
                            style: theme.textTheme.bodySmall,
                          ),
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
            // Nút mắt nằm NGOÀI card: `GlassCard` phủ một `InkWell` full-bleed lên
            // trên nội dung nên mọi nút đặt bên trong đều không bấm được.
            if (onToggleHidden != null) ...[
              const SizedBox(width: AppSpace.tight),
              IconButton(
                tooltip: hidden
                    ? 'Bật lại — lấy truyện từ nguồn này'
                    : 'Tắt — bỏ nguồn này khỏi trang chủ và tìm kiếm',
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                color: p.textFaint,
                visualDensity: VisualDensity.compact,
                onPressed: onToggleHidden,
              ),
            ],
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
          child: Icon(icon, size: 16, color: p.textFaint),
        ),
      ),
    );
  }
}
