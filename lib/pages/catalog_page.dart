import 'package:flutter/material.dart';

import '../services/manga_api.dart';
import '../services/offline_catalog.dart';
import '../theme/tokens.dart';
import '../widgets/manga_cover_cell.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';

/// Danh mục toàn bộ truyện (full list) tải sẵn trong app — duyệt/tìm offline.
class CatalogPage extends StatefulWidget {
  final MangaApi api;
  const CatalogPage({super.key, required this.api});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    OfflineCatalog.instance.load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: OfflineCatalog.instance,
        builder: (context, _) {
          final cat = OfflineCatalog.instance;
          if (!cat.loaded) return const LoadingView();
          final loadError = cat.error;
          if (loadError != null) {
            return ErrorView(
              message: loadError,
              onRetry: OfflineCatalog.instance.load,
            );
          }
          final list = cat.search(_query);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.loose,
                  AppSpace.page,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Danh mục',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpace.tight),
                    TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Tìm trong ${cat.count} truyện…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Xoá tìm kiếm',
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.tight),
              Expanded(
                child: list.isEmpty
                    ? const EmptyView.noMatches()
                    : GridView.builder(
                        padding: const EdgeInsets.all(AppSpace.page),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 150,
                              mainAxisSpacing: AppSpace.loose,
                              crossAxisSpacing: AppSpace.loose,
                              childAspectRatio: 0.6,
                            ),
                        itemCount: list.length,
                        itemBuilder: (context, i) => MangaCoverCell(
                          manga: list[i],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DetailPage(
                                api: widget.api,
                                mangaId: list[i].id,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
