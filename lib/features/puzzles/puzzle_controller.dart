import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess.dart';
import '../../data/providers.dart';
import '../../data/puzzle_progress.dart';
import '../../puzzles/puzzle_pack.dart';
import '../../puzzles/puzzle_session.dart';
import '../learn/lesson_controller.dart' show lessonReplyDelayProvider;

final class PuzzleViewState {
  const PuzzleViewState({
    required this.session,
    this.selected,
    this.pendingPromotion,
    this.ratingDelta,
  });

  final PuzzleSession session;
  final Square? selected;
  final ({Square from, Square to})? pendingPromotion;

  /// Rating change from this puzzle (set once the result is recorded).
  final int? ratingDelta;

  Set<Square> get legalTargets => selected == null
      ? const {}
      : session.game.legalDestinationsFrom(selected!);

  PuzzleViewState copyWith({
    PuzzleSession? session,
    Square? Function()? selected,
    ({Square from, Square to})? Function()? pendingPromotion,
    int? Function()? ratingDelta,
  }) => PuzzleViewState(
    session: session ?? this.session,
    selected: selected != null ? selected() : this.selected,
    pendingPromotion: pendingPromotion != null
        ? pendingPromotion()
        : this.pendingPromotion,
    ratingDelta: ratingDelta != null ? ratingDelta() : this.ratingDelta,
  );
}

class PuzzleController extends Notifier<PuzzleViewState> {
  PuzzleController(this.puzzleId);

  final String puzzleId;

  /// The first outcome (rating-relevant) has been recorded.
  bool _recordedFirst = false;
  bool _recordedSolve = false;

  PuzzleSession get session => state.session;

  @override
  PuzzleViewState build() {
    final puzzle = PuzzlePack.byId(puzzleId);
    if (puzzle == null) throw ArgumentError.value(puzzleId, 'puzzleId');
    return PuzzleViewState(session: PuzzleSession.start(puzzle));
  }

  void _set(PuzzleSession next) {
    final before = session;
    state = state.copyWith(
      session: next,
      selected: () => null,
      pendingPromotion: () => null,
    );
    if (next.pendingReply != null) _scheduleReply(next);

    // The first slip (mistake, hint, giving up) or a clean solve decides the
    // rating; a later solve still marks the puzzle as solved.
    final slipped =
        next.mistakes > before.mistakes ||
        next.hintsUsed > before.hintsUsed ||
        next.state == PuzzleState.revealed;
    if (!_recordedFirst && (slipped || next.cleanSolve)) {
      _recordedFirst = true;
      _record(clean: next.cleanSolve && !slipped, rateIt: true);
    } else if (next.state == PuzzleState.solved && !_recordedSolve) {
      _recordedSolve = true;
      _record(clean: true, rateIt: false);
    }
  }

  void _record({required bool clean, required bool rateIt}) {
    final repo = ref.read(puzzleProgressRepositoryProvider);
    if (rateIt) {
      final stats =
          ref.read(puzzleProgressProvider).value?.$1 ?? const PuzzleStats();
      final already =
          ref.read(puzzleProgressProvider).value?.$2.containsKey(puzzleId) ??
          false;
      if (!already) {
        final after = PuzzleStats.rate(
          stats.rating,
          session.puzzle.rating,
          won: clean,
        );
        state = state.copyWith(ratingDelta: () => after - stats.rating);
      }
    }
    unawaited(
      repo
          .record(
            puzzleId: puzzleId,
            puzzleRating: session.puzzle.rating,
            clean: clean,
          )
          .catchError((Object _) {}),
    );
  }

  void _scheduleReply(PuzzleSession waiting) {
    final delay = ref.read(lessonReplyDelayProvider);
    unawaited(
      Future<void>.delayed(delay).then((_) {
        if (!ref.mounted || !identical(session, waiting)) return;
        _set(waiting.applyReply());
      }),
    );
  }

  void tapSquare(Square square) {
    if (!session.canMove || state.pendingPromotion != null) return;
    final selected = state.selected;
    if (selected != null && session.game.isLegal(selected, square)) {
      _attempt(selected, square);
      return;
    }
    final piece = session.game.pieceAt(square);
    final own = piece != null && piece.color == session.playerSide;
    state = state.copyWith(
      selected: () => own && square != selected ? square : null,
    );
  }

  void select(Square square) {
    if (!session.canMove) return;
    if (session.game.pieceAt(square)?.color != session.playerSide) return;
    state = state.copyWith(selected: () => square);
  }

  void dropPiece(Square from, Square to) {
    if (!session.canMove) return;
    if (session.game.isLegal(from, to)) {
      _attempt(from, to);
    } else {
      state = state.copyWith(selected: () => null);
    }
  }

  void _attempt(Square from, Square to) {
    if (session.game.isPromotion(from, to)) {
      state = state.copyWith(
        selected: () => null,
        pendingPromotion: () => (from: from, to: to),
      );
      return;
    }
    _set(session.tryMove(from, to));
  }

  void completePromotion(Role role) {
    final p = state.pendingPromotion;
    if (p == null) return;
    _set(session.tryMove(p.from, p.to, promotion: role));
  }

  void cancelPromotion() =>
      state = state.copyWith(pendingPromotion: () => null);

  void hint() => _set(session.revealHint());

  void giveUp() => _set(session.revealSolution());

  /// Try the same puzzle again (rating is already decided).
  void retry() => state = PuzzleViewState(
    session: PuzzleSession.start(session.puzzle),
    ratingDelta: state.ratingDelta,
  );
}

final puzzleControllerProvider = NotifierProvider.autoDispose
    .family<PuzzleController, PuzzleViewState, String>(PuzzleController.new);
