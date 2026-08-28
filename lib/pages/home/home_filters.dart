import 'package:flutter/material.dart';

import '../../models/api_types.dart';
import '../../services/manga_api.dart';
import '../../services/source/manga_source.dart';
import '../../theme/tokens.dart';
import '../../widgets/active_filter_chip.dart';
import '../home_filter_menu.dart';

/// Dải bộ lọc Home: chọn nguồn/sắp xếp/trạng thái/ngôn ngữ + các chip bộ lọc
/// đang active (bấm để xoá riêng từng chiều, "Xoá tất cả" về mặc định).
///
/// Tách riêng để `HomePage` không phình quá 400 dòng — phần này vốn nằm trong
/// trang, chỉ thao tác qua callback [onUpdateFilter]/[onSwitchSource].
class HomeFilters extends StatelessWidget {
  final MangaApi api;
  final MangaFilter filter;
  final ValueChanged<MangaFilter> onUpdateFilter;
  const HomeFilters({
    super.key,
    required this.api,
    required this.filter,
    required this.onUpdateFilter,
  });

  /// Có chiều lọc nào lệch mặc định không — quyết định hiện dải chip.
  bool get _filterActive =>
      filter.sort != MangaSort.latestUpdated ||
      filter.status != MangaStatus.all ||
      filter.lang != MangaLang.vi;

  /// Xoá hết bộ lọc về mặc định (giữ nguyên nguồn — nguồn là lựa chọn đứng
  /// riêng, không phải chiều lọc).
  void _resetFilters() => onUpdateFilter(const MangaFilter());

  /// Mỗi chiều lọc đang active thành một chip xoá được + một chip "Xoá tất cả".
  List<Widget> _activeFilterChips() => [
    if (filter.sort != MangaSort.latestUpdated)
      ActiveFilterChip(
        label: filter.sort.label,
        onClear: () =>
            onUpdateFilter(filter.copyWith(sort: MangaSort.latestUpdated)),
      ),
    if (filter.status != MangaStatus.all)
      ActiveFilterChip(
        label: filter.status.label,
        onClear: () => onUpdateFilter(filter.copyWith(status: MangaStatus.all)),
      ),
    if (filter.lang != MangaLang.vi)
      ActiveFilterChip(
        label: filter.lang.label,
        onClear: () => onUpdateFilter(filter.copyWith(lang: MangaLang.vi)),
      ),
    if (_filterActive)
      ActiveFilterChip(label: 'Xoá tất cả', onClear: _resetFilters),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        0,
        AppSpace.page,
        AppSpace.normal,
      ),
      child: Wrap(
        spacing: AppSpace.tight,
        runSpacing: AppSpace.tight,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _sourceMenu(context),
          _sortMenu(context),
          _statusMenu(context),
          _langMenu(context),
          for (final chip in _activeFilterChips()) chip,
        ],
      ),
    );
  }

  Widget _sourceMenu(BuildContext context) {
    return ValueListenableBuilder<MangaSource>(
      valueListenable: api.sourceListenable,
      builder: (context, current, _) => FilterMenu(
        icon: Icons.public,
        label: current.label,
        onSelected: (v) => api.switchSource(v as MangaSource),
        items: [
          for (final s in api.sources)
            PopupMenuItem(
              value: s,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilterMenuRow(label: s.label, selected: current == s),
                  Text(
                    s.host,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sortMenu(BuildContext context) {
    return FilterMenu(
      icon: Icons.swap_vert,
      label: filter.sort.label,
      onSelected: (s) {
        if (s != filter.sort) {
          onUpdateFilter(filter.copyWith(sort: s as MangaSort));
        }
      },
      items: [
        for (final s in MangaSort.values)
          PopupMenuItem(
            value: s,
            child: FilterMenuRow(label: s.label, selected: filter.sort == s),
          ),
      ],
    );
  }

  Widget _statusMenu(BuildContext context) {
    return SegmentedButton<MangaStatus>(
      showSelectedIcon: false,
      segments: [
        for (final s in MangaStatus.values)
          ButtonSegment(value: s, label: Text(s.label)),
      ],
      selected: {filter.status},
      onSelectionChanged: (sel) {
        final v = sel.first;
        if (v != filter.status) {
          onUpdateFilter(filter.copyWith(status: v));
        }
      },
    );
  }

  Widget _langMenu(BuildContext context) {
    return FilterMenu(
      icon: Icons.language,
      label: filter.lang.label,
      onSelected: (l) {
        final v = l as MangaLang;
        if (v != filter.lang) onUpdateFilter(filter.copyWith(lang: v));
      },
      items: [
        for (final l in MangaLang.values)
          PopupMenuItem(
            value: l,
            child: FilterMenuRow(label: l.label, selected: filter.lang == l),
          ),
      ],
    );
  }
}
