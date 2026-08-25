import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'services/manga_api.dart';
import 'theme/app_theme.dart';

Future<void> main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeTruyenApp());
}

class MeTruyenApp extends StatelessWidget {
  const MeTruyenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mê Truyện Tranh',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      scrollBehavior: const AppScrollBehavior(),
      home: const _Root(),
    );
  }
}

/// Giữ [MangaApi] sống suốt vòng đời app.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final MangaApi _api = MangaApi();

  @override
  Widget build(BuildContext context) {
    return HomePage(api: _api);
  }
}
