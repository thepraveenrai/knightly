import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

import '../chess/chess.dart';
import '../learn/lesson_catalog.dart';
import 'analysis_repository.dart';
import 'game_repository.dart';
import 'lesson_progress.dart';
import 'puzzle_progress.dart';
import 'saved_game.dart';
import 'stockfish_engine.dart';

/// The single on-device engine shared by bots and hints. Started lazily on
/// first search, kept alive for the app's lifetime.
final chessEngineProvider = Provider<ChessEngine>((ref) {
  final engine = createStockfishEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// The on-device database shared by all repositories (opened once).
final databaseProvider = Provider<Future<Database>>((ref) async {
  final dir = await getApplicationSupportDirectory();
  return databaseFactoryIo.openDatabase('${dir.path}/knightly.db');
});

/// Local game storage.
final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => SembastGameRepository(ref.watch(databaseProvider)),
);

/// Lesson completion and stars.
final lessonProgressRepositoryProvider = Provider<LessonProgressRepository>(
  (ref) => SembastLessonProgressRepository(ref.watch(databaseProvider)),
);

/// Lesson id → best result; refreshes when progress changes.
final lessonProgressProvider = StreamProvider<Map<String, LessonResult>>((
  ref,
) async* {
  final repo = ref.watch(lessonProgressRepositoryProvider);
  yield await repo.all();
  await for (final _ in repo.changes) {
    yield await repo.all();
  }
});

/// The next lesson to take, in learning order.
final nextLessonProvider = Provider<Lesson?>((ref) {
  final done = ref.watch(lessonProgressProvider).value ?? const {};
  return LessonCatalog.firstIncomplete(done.keys.toSet());
});

/// All saved games, newest first; refreshes when games change.
final savedGamesProvider = StreamProvider<List<SavedGame>>((ref) async* {
  final repo = ref.watch(gameRepositoryProvider);
  yield await repo.all();
  await for (final _ in repo.changes) {
    yield await repo.all();
  }
});

/// Games that ended or were abandoned in this session.
///
/// Updated the instant it happens, so "Continue game" never offers a game
/// that's over while the saved list is still reloading in the background
/// (it would flash on Home right after leaving a finished game).
final closedGameIdsProvider = NotifierProvider<ClosedGameIds, Set<String>>(
  ClosedGameIds.new,
);

class ClosedGameIds extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void close(String id) {
    if (!state.contains(id)) state = {...state, id};
  }

  /// The game is live again (e.g. a takeback after resigning).
  void reopen(String id) {
    if (state.contains(id)) state = {...state}..remove(id);
  }
}

/// The game to offer under "Continue", if any.
final ongoingGameProvider = Provider<SavedGame?>((ref) {
  final games = ref.watch(savedGamesProvider).value ?? const [];
  final closed = ref.watch(closedGameIdsProvider);
  for (final g in games) {
    if (!g.isFinished && g.uciMoves.isNotEmpty && !closed.contains(g.id)) {
      return g;
    }
  }
  return null;
});

final playerStatsProvider = Provider<PlayerStats>((ref) {
  final games = ref.watch(savedGamesProvider).value ?? const [];
  return PlayerStats.from(games);
});

/// The ongoing game rebuilt once and shared by every "Continue" card,
/// instead of each screen replaying the moves on every rebuild.
final ongoingGamePreviewProvider = Provider<ChessGame?>(
  (ref) => ref.watch(ongoingGameProvider)?.toGame(),
);

/// Puzzle rating, streak and per-puzzle results.
final puzzleProgressRepositoryProvider = Provider<PuzzleProgressRepository>(
  (ref) => SembastPuzzleProgressRepository(ref.watch(databaseProvider)),
);

/// (stats, records) together; refreshes when puzzle progress changes.
final puzzleProgressProvider =
    StreamProvider<(PuzzleStats, Map<String, PuzzleRecord>)>((ref) async* {
      final repo = ref.watch(puzzleProgressRepositoryProvider);
      Future<(PuzzleStats, Map<String, PuzzleRecord>)> load() async =>
          (await repo.stats(), await repo.records());
      yield await load();
      await for (final _ in repo.changes) {
        yield await load();
      }
    });

/// Cached engine evaluations for game reviews.
final analysisRepositoryProvider = Provider<AnalysisRepository>(
  (ref) => SembastAnalysisRepository(ref.watch(databaseProvider)),
);

/// Accuracy of reviewed games, oldest first (refreshed after each review).
final analysisSummariesProvider = FutureProvider<List<AnalysisSummary>>(
  (ref) => ref.watch(analysisRepositoryProvider).summaries(),
);

/// Permanently deletes finished games and their reviews (unfinished games,
/// puzzle and lesson progress are kept). Returns how many games were removed.
Future<int> clearGameHistory(WidgetRef ref) async {
  final ids = await ref.read(gameRepositoryProvider).clearFinished();
  await ref.read(analysisRepositoryProvider).deleteFor(ids);
  ref.invalidate(analysisSummariesProvider);
  return ids.length;
}
