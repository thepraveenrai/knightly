import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

import '../chess/engine/chess_engine.dart';
import 'game_repository.dart';
import 'saved_game.dart';
import 'stockfish_engine.dart';

/// The single on-device engine shared by bots and hints. Started lazily on
/// first search, kept alive for the app's lifetime.
final chessEngineProvider = Provider<ChessEngine>((ref) {
  final engine = createStockfishEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// Local game storage.
final gameRepositoryProvider = Provider<GameRepository>((ref) {
  Future<Database> open() async {
    final dir = await getApplicationSupportDirectory();
    return databaseFactoryIo.openDatabase('${dir.path}/knightly.db');
  }

  return SembastGameRepository(open());
});

/// All saved games, newest first; refreshes when games change.
final savedGamesProvider = StreamProvider<List<SavedGame>>((ref) async* {
  final repo = ref.watch(gameRepositoryProvider);
  yield await repo.all();
  await for (final _ in repo.changes) {
    yield await repo.all();
  }
});

/// The game to offer under "Continue", if any.
final ongoingGameProvider = Provider<SavedGame?>((ref) {
  final games = ref.watch(savedGamesProvider).value ?? const [];
  for (final g in games) {
    if (!g.isFinished && g.uciMoves.isNotEmpty) return g;
  }
  return null;
});

final playerStatsProvider = Provider<PlayerStats>((ref) {
  final games = ref.watch(savedGamesProvider).value ?? const [];
  return PlayerStats.from(games);
});
