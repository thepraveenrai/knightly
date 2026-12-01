import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/game/local_game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/learn/learn_screen.dart';
import '../features/play/play_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/puzzles/puzzles_screen.dart';
import '../features/shell/app_shell.dart';

/// Route paths, so features never hard-code strings.
abstract final class Routes {
  static const home = '/home';
  static const play = '/play';
  static const learn = '/learn';
  static const puzzles = '/puzzles';
  static const profile = '/profile';

  /// Full-screen game routes sit above the tab shell.
  static const localGame = '/game/local';
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createRouter() => GoRouter(
  navigatorKey: _rootKey,
  initialLocation: Routes.home,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        _branch(Routes.home, const HomeScreen()),
        _branch(Routes.play, const PlayScreen()),
        _branch(Routes.learn, const LearnScreen()),
        _branch(Routes.puzzles, const PuzzlesScreen()),
        _branch(Routes.profile, const ProfileScreen()),
      ],
    ),
    GoRoute(
      path: Routes.localGame,
      parentNavigatorKey: _rootKey,
      builder: (context, state) => const LocalGameScreen(),
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => screen)],
);
