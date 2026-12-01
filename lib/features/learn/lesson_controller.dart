import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess.dart';
import '../../data/providers.dart';
import '../../learn/lesson_catalog.dart';
import '../../learn/lesson_session.dart';

typedef PendingLessonPromotion = ({Square from, Square to});

final class LessonViewState {
  const LessonViewState({
    required this.session,
    this.selected,
    this.pendingPromotion,
  });

  final LessonSession session;
  final Square? selected;
  final PendingLessonPromotion? pendingPromotion;

  Set<Square> get legalTargets => selected == null
      ? const {}
      : session.game.legalDestinationsFrom(selected!);

  LessonViewState copyWith({
    LessonSession? session,
    Square? Function()? selected,
    PendingLessonPromotion? Function()? pendingPromotion,
  }) => LessonViewState(
    session: session ?? this.session,
    selected: selected != null ? selected() : this.selected,
    pendingPromotion: pendingPromotion != null
        ? pendingPromotion()
        : this.pendingPromotion,
  );
}

/// Delay before the lesson's scripted opponent replies. Zero in tests.
final lessonReplyDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 650),
);

class LessonController extends Notifier<LessonViewState> {
  LessonController(this.lessonId);

  final String lessonId;
  bool _recorded = false;

  LessonSession get session => state.session;

  @override
  LessonViewState build() {
    final lesson = LessonCatalog.lesson(lessonId);
    if (lesson == null) throw ArgumentError.value(lessonId, 'lessonId');
    return LessonViewState(session: LessonSession.start(lesson));
  }

  void _set(LessonSession next) {
    state = state.copyWith(
      session: next,
      selected: () => null,
      pendingPromotion: () => null,
    );
    if (next.pendingReply != null) _scheduleReply(next);
    if (next.isFinished && !_recorded) {
      _recorded = true;
      unawaited(
        ref
            .read(lessonProgressRepositoryProvider)
            .record(next.lesson.id, next.stars)
            .catchError((Object _) {}),
      );
    }
  }

  void _scheduleReply(LessonSession waiting) {
    final delay = ref.read(lessonReplyDelayProvider);
    unawaited(
      Future<void>.delayed(delay).then((_) {
        // Ignore if the lesson moved on (restart, dispose) meanwhile.
        if (!ref.mounted || !identical(state.session, waiting)) return;
        _set(waiting.applyReply());
      }),
    );
  }

  /// Taps on the board: quiz answers, or tap-to-move on move steps.
  void tapSquare(Square square) {
    if (session.step is SquareQuizStep) {
      _set(session.tapQuizSquare(square));
      return;
    }
    final side = session.movableSide;
    if (side == null || state.pendingPromotion != null) return;
    final selected = state.selected;
    if (selected != null && session.game.isLegal(selected, square)) {
      _attempt(selected, square);
      return;
    }
    final piece = session.game.pieceAt(square);
    final own = piece != null && piece.color == side;
    state = state.copyWith(
      selected: () => own && square != selected ? square : null,
    );
  }

  void select(Square square) {
    final side = session.movableSide;
    if (side == null) return;
    if (session.game.pieceAt(square)?.color != side) return;
    state = state.copyWith(selected: () => square);
  }

  void dropPiece(Square from, Square to) {
    if (session.movableSide == null) return;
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

  void showHint() => _set(session.revealHint());

  void next() => _set(session.next());

  void restart() {
    _recorded = false;
    _set(LessonSession.start(session.lesson));
  }
}

final lessonControllerProvider = NotifierProvider.autoDispose
    .family<LessonController, LessonViewState, String>(LessonController.new);
