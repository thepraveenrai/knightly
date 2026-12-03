import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:knightly/chess/chess.dart';
import 'package:knightly/data/analysis_repository.dart';
import 'package:knightly/data/game_repository.dart';
import 'package:knightly/data/lesson_progress.dart';
import 'package:knightly/data/puzzle_progress.dart';
import 'package:knightly/data/saved_game.dart';
import 'package:knightly/data/providers.dart';
import 'package:knightly/features/game/game_controller.dart';
import 'package:knightly/features/learn/lesson_controller.dart';
import 'package:sembast/sembast_memory.dart';

/// A deterministic engine: plays a scripted move if given, otherwise the first
/// legal move. Set [hold] to keep searches pending until [release] is called.
class FakeEngine implements ChessEngine {
  final requests = <EngineRequest>[];
  final scripted = <String>[];
  bool hold = false;
  bool failing = false;
  int newGames = 0;
  int stops = 0;
  final _pending = <Completer<void>>[];

  @override
  Future<EngineResult> search(EngineRequest request) async {
    requests.add(request);
    if (failing) throw const EngineUnavailableException('test');
    if (hold) {
      final c = Completer<void>();
      _pending.add(c);
      await c.future;
    }
    final game = ChessGame.fromUciMoves(request.startFen, request.uciMoves);
    final legal = game.legalUciMoves;
    if (legal.isEmpty) return const EngineResult(bestMove: null, lines: []);
    final move = scripted.isNotEmpty && legal.contains(scripted.first)
        ? scripted.removeAt(0)
        : legal.first;
    return EngineResult(
      bestMove: move,
      lines: [
        EngineLine(
          multiPv: 1,
          depth: 1,
          evaluation: const Eval.cp(25),
          pv: [move],
        ),
      ],
    );
  }

  void release() {
    for (final c in _pending) {
      c.complete();
    }
    _pending.clear();
  }

  @override
  Future<void> newGame() async => newGames++;

  @override
  void stop() => stops++;

  @override
  Future<void> dispose() async {}
}

/// Provider overrides for tests: fake engine, in-memory storage, no pacing.
/// Real storage, but listing games takes as long as on a phone, so tests
/// see the frames where a screen still shows the previous list.
class SlowGameRepository implements GameRepository {
  SlowGameRepository(this._inner);

  /// A fresh in-memory store.
  factory SlowGameRepository.inMemory() => SlowGameRepository(
    SembastGameRepository(
      newDatabaseFactoryMemory().openDatabase('knightly-slow.db'),
    ),
  );

  final GameRepository _inner;
  static const delay = Duration(milliseconds: 200);

  @override
  Future<List<SavedGame>> all({int? limit}) async {
    final games = await _inner.all(limit: limit);
    await Future<void>.delayed(delay);
    return games;
  }

  @override
  Future<void> save(SavedGame game, {bool notify = true}) =>
      _inner.save(game, notify: notify);
  @override
  void notifyChanged() => _inner.notifyChanged();
  @override
  Future<SavedGame?> byId(String id) => _inner.byId(id);
  @override
  Future<SavedGame?> latestOngoing() => _inner.latestOngoing();
  @override
  Future<void> delete(String id) => _inner.delete(id);
  @override
  Future<List<String>> clearFinished() => _inner.clearFinished();
  @override
  Stream<void> get changes => _inner.changes;
}

List<Override> testOverrides({
  required FakeEngine engine,
  GameRepository? repository,
}) {
  final db = newDatabaseFactoryMemory().openDatabase('knightly-test.db');
  final repo = repository ?? SembastGameRepository(db);
  return [
    chessEngineProvider.overrideWithValue(engine),
    gameRepositoryProvider.overrideWithValue(repo),
    lessonProgressRepositoryProvider.overrideWithValue(
      SembastLessonProgressRepository(db),
    ),
    puzzleProgressRepositoryProvider.overrideWithValue(
      SembastPuzzleProgressRepository(db),
    ),
    analysisRepositoryProvider.overrideWithValue(SembastAnalysisRepository(db)),
    botPacingProvider.overrideWithValue(Duration.zero),
    lessonReplyDelayProvider.overrideWithValue(Duration.zero),
  ];
}
