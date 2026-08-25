import 'package:flutter/material.dart';

import 'pages/catalog_page.dart';
import 'pages/downloads_page.dart';
import 'pages/duplicates_page.dart';
import 'pages/home_page.dart';
import 'pages/library_page.dart';
import 'pages/package_page.dart';
import 'pages/plugins_page.dart';
import 'pages/settings_page.dart';
import 'services/download/download_manager.dart';
import 'services/manga_api.dart';
import 'services/storage/history_store.dart';
import 'services/storage/library_store.dart';
import 'services/source/manga_source.dart';
import 'services/theme_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeTruyenApp());
}

class MeTruyenApp extends StatelessWidget {
  const MeTruyenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeStore.instance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Mê Truyện Tranh',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        scrollBehavior: const AppScrollBehavior(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final MangaApi _api = MangaApi();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      LibraryStore.instance.load(),
      HistoryStore.instance.load(),
      DownloadManager.instance.init(),
    ]);
    final saved = await SourceStore.read();
    _api.restoreSource(saved);
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _RootShell(api: _api);
  }
}

class _RootShell extends StatefulWidget {
  final MangaApi api;
  const _RootShell({required this.api});

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  int _index = 0;

  /// 8 màn hình theo đúng app Electron gốc (Mê Truyện Tranh).
  List<({IconData icon, IconData active, String label, WidgetBuilder builder})>
      get _destinations => [
        (
          icon: Icons.download_outlined,
          active: Icons.download,
          label: 'Tải truyện',
          builder: (_) => DownloadsPage(api: widget.api),
        ),
        (
          icon: Icons.auto_awesome_outlined,
          active: Icons.auto_awesome,
          label: 'Mới cập nhật',
          builder: (_) => HomePage(api: widget.api),
        ),
        (
          icon: Icons.menu_book_outlined,
          active: Icons.menu_book,
          label: 'Đọc online',
          builder: (_) => CatalogPage(api: widget.api),
        ),
        (
          icon: Icons.auto_stories_outlined,
          active: Icons.auto_stories,
          label: 'Thư viện',
          builder: (_) => LibraryPage(api: widget.api),
        ),
        (
          icon: Icons.inventory_2_outlined,
          active: Icons.inventory_2,
          label: 'Đóng gói',
          builder: (_) => const PackagePage(),
        ),
        (
          icon: Icons.content_copy_outlined,
          active: Icons.content_copy,
          label: 'Ảnh trùng',
          builder: (_) => const DuplicatesPage(),
        ),
        (
          icon: Icons.extension_outlined,
          active: Icons.extension,
          label: 'Plugin',
          builder: (_) => PluginsPage(api: widget.api),
        ),
        (
          icon: Icons.settings_outlined,
          active: Icons.settings,
          label: 'Cài đặt',
          builder: (_) => const SettingsPage(),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final d = _destinations;
    final content = IndexedStack(
      index: _index,
      children: [for (var i = 0; i < d.length; i++) d[i].builder(context)],
    );
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: MediaQuery.sizeOf(context).width >= 1200,
              minExtendedWidth: 200,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: MediaQuery.sizeOf(context).width >= 1200
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: [
                for (final e in d)
                  NavigationRailDestination(
                    icon: Icon(e.icon),
                    selectedIcon: Icon(e.active),
                    label: Text(e.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(d[_index].label),
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('Mê Truyện Tranh')),
            for (var i = 0; i < d.length; i++)
              ListTile(
                leading: Icon(i == _index ? d[i].active : d[i].icon),
                title: Text(d[i].label),
                selected: i == _index,
                onTap: () {
                  setState(() => _index = i);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
      body: content,
    );
  }
}
