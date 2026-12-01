import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../chess/chess.dart';
import '../data/saved_game.dart';
import '../features/game/game_controller.dart';
import '../features/game/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/learn/learn_screen.dart';
import '../features/play/computer_setup_screen.dart';
import '../features/play/play_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/puzzles/puzzles_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';

/// Route paths, so features never hard-code strings.
abstract final class Routes {
  static const home = '/home';
  static const play = '/play';
  static const computerSetup = '/play/computer';
  static const learn = '/learn';
  static const puzzles = '/puzzles';
  static const profile = '/profile';
  static const settings = '/settings';

  /// Full-screen game routes sit above the tab shell.
  static const localGame = '/game/local';
  static const _computerGame = '/game/computer';

  static String computerGame({required String botId, required Side side}) =>
      '$_computerGame?bot=$botId&side=${side.name}';

  /// Route for resuming [game]; pass the game itself as `extra`.
  static String resume(SavedGame game) => game.mode == GameMode.computer
      ? computerGame(
          botId: game.botId ?? Bots.all.first.id,
          side: game.playerSide ?? Side.white,
        )
      : localGame;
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
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.play,
              builder: (context, state) => const PlayScreen(),
              routes: [
                GoRoute(
                  path: 'computer',
                  parentNavigatorKey: _rootKey,
                  builder: (context, state) => const ComputerSetupScreen(),
                ),
              ],
            ),
          ],
        ),
        _branch(Routes.learn, const LearnScreen()),
        _branch(Routes.puzzles, const PuzzlesScreen()),
        _branch(Routes.profile, const ProfileScreen()),
      ],
    ),
    GoRoute(
      path: Routes.settings,
      parentNavigatorKey: _rootKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: Routes.localGame,
      parentNavigatorKey: _rootKey,
      builder: (context, state) {
        final resume = state.extra;
        return GameScreen(
          setup: resume is SavedGame
              ? GameSetup.resume(resume)
              : const GameSetup.local(),
        );
      },
    ),
    GoRoute(
      path: Routes._computerGame,
      parentNavigatorKey: _rootKey,
      builder: (context, state) {
        final resume = state.extra;
        if (resume is SavedGame) {
          return GameScreen(setup: GameSetup.resume(resume));
        }
        final q = state.uri.queryParameters;
        return GameScreen(
          setup: GameSetup.computer(
            botId: Bots.byId(q['bot'] ?? '').id,
            playerSide: q['side'] == 'black' ? Side.black : Side.white,
          ),
        );
      },
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => screen)],
);
