import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/learn/lesson_catalog.dart';
import 'package:knightly/learn/lesson_session.dart';

(Square, Square, Role?) parseUci(String uci) => (
  Square.fromName(uci.substring(0, 2)),
  Square.fromName(uci.substring(2, 4)),
  uci.length > 4 ? Role.fromChar(uci[4]) : null,
);

void main() {
  test('lesson and course ids are unique', () {
    final lessonIds = LessonCatalog.allLessons.map((l) => l.id).toList();
    expect(lessonIds.toSet(), hasLength(lessonIds.length));
    final courseIds = LessonCatalog.courses.map((c) => c.id).toList();
    expect(courseIds.toSet(), hasLength(courseIds.length));
  });

  for (final course in LessonCatalog.courses) {
    group(course.title, () {
      for (final lesson in course.lessons) {
        test('${lesson.id} plays through cleanly', () {
          expect(lesson.steps, isNotEmpty);
          expect(
            lesson.steps.first.fen,
            isNotNull,
            reason: 'first step needs a position',
          );

          var s = LessonSession.start(lesson);
          for (var i = 0; i < lesson.steps.length; i++) {
            final step = s.step;
            switch (step) {
              case ExplainStep():
                expect(s.solved, isTrue);
              case SquareQuizStep(:final pieceSquare):
                expect(
                  s.game.pieceAt(Square.fromName(pieceSquare)),
                  isNotNull,
                  reason: '$pieceSquare is empty',
                );
                expect(
                  s.quizTargets.length,
                  greaterThanOrEqualTo(s.quizRequired),
                );
                for (final sq in s.quizTargets.take(s.quizRequired)) {
                  s = s.tapQuizSquare(sq);
                }
                expect(s.solved, isTrue);
              case MoveStep(:final solutions, :final wrong, :final reply):
                // Every listed solution must be accepted from this position.
                for (final sol in solutions) {
                  final (f, t, p) = parseUci(sol);
                  final attempt = s.tryMove(f, t, promotion: p);
                  expect(
                    attempt.feedback,
                    LessonFeedback.correct,
                    reason: '${lesson.id} step $i: $sol not accepted',
                  );
                }
                // Every tailored wrong move must be legal and rejected.
                for (final w in wrong.keys) {
                  final (f, t, p) = parseUci(w);
                  final attempt = s.tryMove(f, t, promotion: p);
                  expect(
                    attempt.feedback,
                    LessonFeedback.wrong,
                    reason: '${lesson.id} step $i: $w should be wrong',
                  );
                  expect(attempt.message, wrong[w]);
                }
                final (f, t, p) = parseUci(solutions.first);
                s = s.tryMove(f, t, promotion: p);
                if (reply != null) {
                  expect(s.pendingReply, reply);
                  s = s.applyReply();
                }
                expect(s.solved, isTrue);
            }
            if (i < lesson.steps.length - 1) s = s.next();
          }
          expect(s.isFinished, isTrue);
          expect(s.stars, 3);
        });
      }
    });
  }

  test('checkmate lessons really end in checkmate', () {
    for (final id in [
      'mates-back-rank',
      'mates-scholars',
      'mates-ladder',
      'mates-queen',
      'mates-smothered',
    ]) {
      var s = LessonSession.start(LessonCatalog.lesson(id)!);
      while (true) {
        final step = s.step;
        if (step is MoveStep) {
          final (f, t, p) = parseUci(step.solutions.first);
          s = s.tryMove(f, t, promotion: p);
          if (step.reply != null) s = s.applyReply();
        }
        if (s.isLastStep) break;
        s = s.next();
      }
      expect(s.game.position.isCheckmate, isTrue, reason: id);
    }
  });

  group('LessonSession behaviour', () {
    final rook = LessonCatalog.lesson('pieces-rook')!;

    test('wrong quiz taps count as mistakes and lower stars', () {
      var s = LessonSession.start(rook).next(); // quiz step
      s = s.tapQuizSquare(Square.fromName('e5'));
      expect(s.feedback, LessonFeedback.wrong);
      expect(s.lastWrongSquare, Square.fromName('e5'));
      s = s.tapQuizSquare(Square.fromName('f6'));
      s = s.tapQuizSquare(Square.fromName('g7'));
      expect(s.mistakes, 3);
      expect(s.stars, 1);
      // Repeated or piece-square taps are ignored.
      final again = s.tapQuizSquare(Square.fromName('d4'));
      expect(again.mistakes, 3);
    });

    test('a wrong move is not played and gives tailored feedback', () {
      final pawn = LessonCatalog.lesson('pieces-pawn')!;
      var s = LessonSession.start(pawn).next(); // "advance two squares"
      final before = s.game.fen;
      s = s.tryMove(Square.fromName('e2'), Square.fromName('e3'));
      expect(s.game.fen, before);
      expect(s.feedback, LessonFeedback.wrong);
      expect(s.message, contains('two'));
      expect(s.solved, isFalse);
    });

    /// Solves the quiz on step 1 and advances to step 2 (the capture).
    LessonSession toCaptureStep() {
      var s = LessonSession.start(rook).next();
      for (final sq in s.quizTargets.take(s.quizRequired)) {
        s = s.tapQuizSquare(sq);
      }
      return s.next();
    }

    test('cannot skip an unsolved step', () {
      final quiz = LessonSession.start(rook).next();
      expect(quiz.next().stepIndex, quiz.stepIndex);
    });

    test('hints are counted once per step and show an arrow', () {
      var s = toCaptureStep();
      expect(s.step, isA<MoveStep>());
      expect(s.hintMove, isNotNull);
      s = s.revealHint().revealHint();
      expect(s.hintsUsed, 1);
      expect(s.showHint, isTrue);
      expect(s.stars, 2);
    });

    test('illegal moves are ignored without penalty', () {
      var s = toCaptureStep();
      s = s.tryMove(Square.fromName('d4'), Square.fromName('e5'));
      expect(s.mistakes, 0);
      expect(s.feedback, LessonFeedback.none);
    });

    test('continuing steps keep the position after the reply', () {
      final knight = LessonCatalog.lesson('pieces-knight')!;
      var s = LessonSession.start(knight);
      while (s.step is! MoveStep || (s.step as MoveStep).reply == null) {
        if (!s.solved) {
          final st = s.step;
          if (st is SquareQuizStep) {
            for (final sq in s.quizTargets) {
              s = s.tapQuizSquare(sq);
            }
          } else if (st is MoveStep) {
            final (f, t, p) = parseUci(st.solutions.first);
            s = s.tryMove(f, t, promotion: p);
          }
        }
        s = s.next();
      }
      s = s.tryMove(Square.fromName('b5'), Square.fromName('c7'));
      expect(s.movableSide, isNull, reason: 'waiting for reply');
      s = s.applyReply().next();
      expect(s.game.pieceAt(Square.fromName('c7'))?.role, Role.knight);
      expect(s.game.pieceAt(Square.fromName('e7'))?.role, Role.king);
    });
  });

  test('catalog helpers', () {
    expect(LessonCatalog.nextInCourse('pieces-rook')?.id, 'pieces-bishop');
    expect(LessonCatalog.nextInCourse('pieces-pawn'), isNull);
    expect(LessonCatalog.firstIncomplete({'pieces-rook'})?.id, 'pieces-bishop');
    expect(LessonCatalog.courseOf('mates-ladder')?.id, 'first-mates');
  });
}
