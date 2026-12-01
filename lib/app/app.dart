import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/knightly_theme.dart';
import 'router.dart';

class KnightlyApp extends StatefulWidget {
  const KnightlyApp({super.key});

  @override
  State<KnightlyApp> createState() => _KnightlyAppState();
}

class _KnightlyAppState extends State<KnightlyApp> {
  late final GoRouter _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Knightly',
      debugShowCheckedModeBanner: false,
      theme: KnightlyTheme.light(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}
