import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../analysis/analysis_runner.dart';
import '../../analysis/game_analysis.dart';
import '../../chess/chess.dart';
import '../../data/providers.dart';
import '../../data/saved_game.dart';

enum RetryResult { none, correct, wrong }

final class ReviewState {
  const ReviewState({
    this.saved,
    this.game,
    this.analysis,
    this.done = 0,
    this.total = 0,
    this.cursor = 0,
    this.error,
    this.retrying = false,
    this.retryResult = RetryResult.none,
    this.retrySelected,
  });

  final SavedGame? saved;
  final ChessGame? game;
  final GameAnalysis? analysis;

  /// Analysis progress (positions evaluated / total).
  final int done;
  final int total;

  /// Number of moves shown on the board (0 = start position).
  final int cursor;
  final String? error;

  /// "Find a better move" practice at the current error.
  final bool retrying;
  final RetryResult retryResult;
  final Square? retrySelected;

  bool get loading => analysis == null && error == null;
  double get progress => total == 0 ? 0 : done / total;

  /// The move that led to the position on the board (null at the start).
  MoveAnalysis? get current =>
      analysis == null || cursor == 0 ? null : analysis!.moves[cursor - 1];

  ChessGame? get boardGame => game?.truncate(cursor);

  ReviewState copyWith({
    SavedGame? saved,
    ChessGame? game,
    GameAnalysis? analysis,
    int? done,
    int? total,
    int? cursor,
    String? Function()? error,
    bool? retrying,
    RetryResult? retryResult,
    Square? Function()? retrySelected,
  }) => ReviewState(
    saved: saved ?? this.saved,
    game: game ?? this.game,
    analysis: analysis ?? this.analysis,
    done: done ?? this.done,
    total: total ?? this.total,
    cursor: cursor ?? this.cursor,
    error: error != null ? error() : this.error,
    retrying: retrying ?? this.retrying,
    retryResult: retryResult ?? this.retryResult,
    retrySelected: retrySelected != null ? retrySelected() : this.retrySelected,
  );
}

class ReviewController extends Notifier<ReviewState> {
  ReviewController(this.gameId);

  final String gameId;
  bool _cancelled = false;

  @override
  ReviewState build() {
    ref.onDispose(() {
      _cancelled = true;
    });
    scheduleMicrotask(_load);
    return const ReviewState();
  }

  Future<void> _load() async {
    try {
      final saved = await ref.read(gameRepositoryProvider).byId(gameId);
      if (!ref.mounted) return;
      if (saved == null) {
        state = state.copyWith(error: () => 'This game is no longer saved.');
        return;
      }
      final game = saved.toGame();
      state = state.copyWith(
        saved: saved,
        game: game,
        total: game.moves.length + 1,
      );
      if (game.moves.isEmpty) {
        state = state.copyWith(error: () => 'No moves to review yet.');
        return;
      }

      final cache = ref.read(analysisRepositoryProvider);
      var evals = await cache.evals(gameId);
      final fresh = evals == null || evals.length != game.moves.length + 1;
      if (fresh) {
        evals = await AnalysisRunner.evaluate(
          ref.read(chessEngineProvider),
          game,
          isCancelled: () => _cancelled || !ref.mounted,
          onProgress: (done, total) {
            if (ref.mounted) state = state.copyWith(done: done, total: total);
          },
        );
        if (evals == null || !ref.mounted) return;
      }
      if (!ref.mounted) return;
      final analysis = GameAnalyzer.classify(game, evals);
      if (fresh) {
        unawaited(
          cache
              .save(
                gameId,
                evals,
                whiteAccuracy: analysis.accuracy(Side.white),
                blackAccuracy: analysis.accuracy(Side.black),
              )
              .then((_) {
                if (ref.mounted) ref.invalidate(analysisSummariesProvider);
              })
              .catchError((Object _) {}),
        );
      }
      // Open on the first key moment so the review starts where it matters.
      final firstKey = analysis.keyMoments.firstOrNull;
      state = state.copyWith(
        analysis: analysis,
        done: state.total,
        cursor: firstKey == null ? 0 : firstKey.ply + 1,
      );
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        error: () =>
            'The analysis engine is not available on this device right now.',
      );
    }
  }

  void retryLoad() {
    _cancelled = false;
    state = state.copyWith(error: () => null, done: 0);
    unawaited(_load());
  }

  void goTo(int cursor) {
    final max = state.game?.moves.length ?? 0;
    state = state.copyWith(
      cursor: cursor.clamp(0, max),
      retrying: false,
      retryResult: RetryResult.none,
      retrySelected: () => null,
    );
  }

  void next() => goTo(state.cursor + 1);
  void previous() => goTo(state.cursor - 1);
  void first() => goTo(0);
  void last() => goTo(state.game?.moves.length ?? 0);

  // ---------------------------------------------------------------------------
  // "Find a better move"
  // ---------------------------------------------------------------------------

  /// Rewinds to just before the current error so the player can try again.
  void startRetry() {
    final m = state.current;
    if (m == null || !m.cls.isError) return;
    state = state.copyWith(
      cursor: m.ply,
      retrying: true,
      retryResult: RetryResult.none,
      retrySelected: () => null,
    );
  }

  /// The error being retried (the move played from the shown position).
  MoveAnalysis? get retryTarget =>
      state.retrying ? state.analysis?.moves[state.cursor] : null;

  void retryTap(Square square) {
    final g = state.boardGame;
    final target = retryTarget;
    if (g == null || target == null) return;
    final selected = state.retrySelected;
    if (selected != null && g.isLegal(selected, square)) {
      _judge(g, selected, square);
      return;
    }
    final own = g.pieceAt(square)?.color == g.turn;
    state = state.copyWith(
      retrySelected: () => own && square != selected ? square : null,
    );
  }

  void retryDrop(Square from, Square to) {
    final g = state.boardGame;
    if (g == null || retryTarget == null || !g.isLegal(from, to)) return;
    _judge(g, from, to);
  }

  void _judge(ChessGame g, Square from, Square to) {
    final played = g.play(from, to)?.lastMove?.uci;
    final target = retryTarget!;
    final ok =
        played != null &&
        (played == target.bestUci ||
            (target.bestUci == null && played != target.record.uci));
    state = state.copyWith(
      retryResult: ok ? RetryResult.correct : RetryResult.wrong,
      retrySelected: () => null,
    );
  }

  void endRetry() => goTo(state.cursor + 1);
}

final reviewControllerProvider = NotifierProvider.autoDispose
    .family<ReviewController, ReviewState, String>(ReviewController.new);
