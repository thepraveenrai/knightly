import '../chess/chess.dart';
import 'lesson_models.dart';

enum LessonFeedback { none, correct, wrong }

/// The state of a lesson in progress. Immutable: every action returns a new
/// session, which keeps the UI controller trivial and the logic testable.
final class LessonSession {
  const LessonSession._({
    required this.lesson,
    required this.stepIndex,
    required this.game,
    required this.solved,
    this.found = const {},
    this.feedback = LessonFeedback.none,
    this.message,
    this.mistakes = 0,
    this.hintsUsed = 0,
    this.showHint = false,
    this.pendingReply,
    this.lastWrongSquare,
  });

  factory LessonSession.start(Lesson lesson) =>
      _enter(lesson, 0, null, mistakes: 0, hintsUsed: 0);

  final Lesson lesson;
  final int stepIndex;

  /// Position on the board.
  final ChessGame game;

  /// Whether the current step's task is done (Continue is available).
  final bool solved;

  /// Quiz squares found so far.
  final Set<Square> found;
  final LessonFeedback feedback;
  final String? message;
  final int mistakes;
  final int hintsUsed;
  final bool showHint;

  /// Opponent reply waiting to be played (UI plays it after a short pause).
  final String? pendingReply;

  /// Last wrongly tapped quiz square, for a brief red flash.
  final Square? lastWrongSquare;

  LessonStep get step => lesson.steps[stepIndex];

  /// The learner's side: whoever moves in the lesson's first position.
  Side get playerSide => ChessGame.fromFen(lesson.steps.first.fen!).turn;
  bool get isLastStep => stepIndex == lesson.steps.length - 1;
  bool get isFinished => isLastStep && solved && pendingReply == null;
  double get progress => (stepIndex + (solved ? 1 : 0)) / lesson.steps.length;

  /// 3 stars for a clean run, fewer for mistakes and hints.
  int get stars {
    final slips = mistakes + hintsUsed;
    if (slips == 0) return 3;
    if (slips <= 2) return 2;
    return 1;
  }

  /// Squares the quiz piece can reach.
  Set<Square> get quizTargets => switch (step) {
    SquareQuizStep(:final pieceSquare) => game.legalDestinationsFrom(
      Square.fromName(pieceSquare),
    ),
    _ => const {},
  };

  int get quizRequired => switch (step) {
    SquareQuizStep(:final required) => required ?? quizTargets.length,
    _ => 0,
  };

  /// The prompt or explanation to show for the current step.
  String get instruction => switch (step) {
    ExplainStep(:final text) => text,
    SquareQuizStep(:final prompt) => prompt,
    MoveStep(:final prompt) => prompt,
  };

  /// The hint arrow for a move step (first accepted solution).
  (Square, Square)? get hintMove => switch (step) {
    MoveStep(:final solutions) when solutions.isNotEmpty => (
      Square.fromName(solutions.first.substring(0, 2)),
      Square.fromName(solutions.first.substring(2, 4)),
    ),
    _ => null,
  };

  /// Whose pieces may be moved in this step (`null` = none).
  Side? get movableSide =>
      step is MoveStep && !solved && pendingReply == null ? game.turn : null;

  static LessonSession _enter(
    Lesson lesson,
    int index,
    ChessGame? previous, {
    required int mistakes,
    required int hintsUsed,
  }) {
    final step = lesson.steps[index];
    final fen = step.fen;
    final game = fen != null
        ? ChessGame.fromFen(fen)
        : (previous ??
              (throw StateError('First step of ${lesson.id} needs a FEN')));
    return LessonSession._(
      lesson: lesson,
      stepIndex: index,
      // Start each step with a clean history so "last move" highlights and
      // replies relate only to this step.
      game: ChessGame.fromFen(game.fen),
      solved: step is ExplainStep,
      mistakes: mistakes,
      hintsUsed: hintsUsed,
    );
  }

  LessonSession _copy({
    ChessGame? game,
    bool? solved,
    Set<Square>? found,
    LessonFeedback? feedback,
    String? Function()? message,
    int? mistakes,
    int? hintsUsed,
    bool? showHint,
    String? Function()? pendingReply,
    Square? Function()? lastWrongSquare,
  }) => LessonSession._(
    lesson: lesson,
    stepIndex: stepIndex,
    game: game ?? this.game,
    solved: solved ?? this.solved,
    found: found ?? this.found,
    feedback: feedback ?? this.feedback,
    message: message != null ? message() : this.message,
    mistakes: mistakes ?? this.mistakes,
    hintsUsed: hintsUsed ?? this.hintsUsed,
    showHint: showHint ?? this.showHint,
    pendingReply: pendingReply != null ? pendingReply() : this.pendingReply,
    lastWrongSquare: lastWrongSquare != null
        ? lastWrongSquare()
        : this.lastWrongSquare,
  );

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Square quiz: the player taps [square].
  LessonSession tapQuizSquare(Square square) {
    final step = this.step;
    if (step is! SquareQuizStep || solved) return this;
    if (found.contains(square) || square == Square.fromName(step.pieceSquare)) {
      return this;
    }
    if (!quizTargets.contains(square)) {
      return _copy(
        feedback: LessonFeedback.wrong,
        message: () =>
            "The piece can't reach ${square.name}. Try another square.",
        mistakes: mistakes + 1,
        lastWrongSquare: () => square,
      );
    }
    final nextFound = {...found, square};
    final done = nextFound.length >= quizRequired;
    return _copy(
      found: nextFound,
      solved: done,
      feedback: done ? LessonFeedback.correct : LessonFeedback.none,
      message: () =>
          done ? step.success : '${nextFound.length} of $quizRequired found.',
      lastWrongSquare: () => null,
    );
  }

  /// Move step: the player plays [from]→[to]. Illegal moves are ignored;
  /// legal but wrong moves are not played and give feedback.
  LessonSession tryMove(Square from, Square to, {Role? promotion}) {
    final step = this.step;
    if (step is! MoveStep || solved || pendingReply != null) return this;
    final next = game.play(from, to, promotion: promotion);
    if (next == null) return this;
    final uci = next.lastMove!.uci;

    final correct =
        step.solutions.contains(uci) ||
        (step.acceptAnyMate && next.position.isCheckmate);

    if (!correct) {
      return _copy(
        feedback: LessonFeedback.wrong,
        message: () =>
            step.wrong[uci] ??
            (next.position.isCheck
                ? 'Check, but not the move we are looking for. Try again.'
                : 'Not quite — try again.'),
        mistakes: mistakes + 1,
      );
    }

    final reply = step.reply;
    return _copy(
      game: next,
      solved: reply == null,
      feedback: LessonFeedback.correct,
      message: () => step.success,
      showHint: false,
      pendingReply: () => reply,
    );
  }

  /// Plays the opponent's queued reply.
  LessonSession applyReply() {
    final reply = pendingReply;
    if (reply == null) return this;
    final next = game.playUci(reply);
    if (next == null) {
      throw StateError('Illegal reply $reply in ${lesson.id}');
    }
    return _copy(game: next, solved: true, pendingReply: () => null);
  }

  /// Reveal the hint (counts against stars once per step).
  LessonSession revealHint() {
    if (showHint || solved) return this;
    return _copy(showHint: true, hintsUsed: hintsUsed + 1);
  }

  /// Move to the next step (no-op on the last one).
  LessonSession next() {
    if (!solved || isLastStep) return this;
    return _enter(
      lesson,
      stepIndex + 1,
      game,
      mistakes: mistakes,
      hintsUsed: hintsUsed,
    );
  }
}
