/// Lesson content model — pure Dart, no Flutter.
///
/// Lessons are written as Dart data (not JSON) so content is type-checked and
/// a test can replay every lesson to prove each position and move is legal.
library;

enum CourseLevel { beginner, intermediate, advanced }

final class Course {
  const Course({
    required this.id,
    required this.title,
    required this.summary,
    required this.level,
    required this.lessons,
  });

  final String id;
  final String title;
  final String summary;
  final CourseLevel level;
  final List<Lesson> lessons;
}

final class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.summary,
    required this.steps,
  });

  final String id;
  final String title;
  final String summary;
  final List<LessonStep> steps;
}

/// An arrow from one square to another, e.g. `('e2', 'e4')`.
typedef Arrow = (String from, String to);

sealed class LessonStep {
  const LessonStep({
    this.fen,
    this.arrows = const [],
    this.highlights = const [],
  });

  /// Position for this step. `null` continues from where the previous step
  /// left off (after any moves played), so multi-move lines stay consistent.
  final String? fen;
  final List<Arrow> arrows;

  /// Squares to emphasise (gold tint).
  final List<String> highlights;
}

/// Read-only explanation over a position.
final class ExplainStep extends LessonStep {
  const ExplainStep({
    super.fen,
    required this.text,
    super.arrows,
    super.highlights,
  });

  final String text;
}

/// "Tap the squares this piece can reach." Targets are computed from the real
/// rules, so the content can never disagree with the game.
final class SquareQuizStep extends LessonStep {
  const SquareQuizStep({
    super.fen,
    required this.prompt,
    required this.pieceSquare,
    this.required,
    required this.success,
    super.highlights,
  });

  final String prompt;

  /// Square of the piece whose moves the player must find.
  final String pieceSquare;

  /// How many targets must be found (`null` = all of them).
  final int? required;
  final String success;
}

/// "Play the right move." Any move in [solutions] is accepted; [reply] is the
/// opponent's answer, played automatically afterwards.
final class MoveStep extends LessonStep {
  const MoveStep({
    super.fen,
    required this.prompt,
    required this.solutions,
    required this.success,
    this.reply,
    this.hint,
    this.wrong = const {},
    this.acceptAnyMate = false,
    super.arrows,
    super.highlights,
  });

  final String prompt;

  /// Accepted moves in UCI (castling as king-two-squares, e.g. `e1g1`).
  final List<String> solutions;
  final String success;
  final String? reply;
  final String? hint;

  /// Tailored feedback for specific wrong moves (UCI → message).
  final Map<String, String> wrong;

  /// Also accept any other move that delivers checkmate.
  final bool acceptAnyMate;
}
