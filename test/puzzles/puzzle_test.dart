import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/puzzles/mate_solver.dart';
import 'package:knightly/puzzles/puzzle.dart';
import 'package:knightly/puzzles/puzzle_pack.dart';
import 'package:knightly/puzzles/puzzle_session.dart';

(Square, Square, Role?) parse(String uci) => (
  Square.fromName(uci.substring(0, 2)),
  Square.fromName(uci.substring(2, 4)),
  uci.length > 4 ? Role.fromChar(uci[4]) : null,
);

PuzzleSession playScript(Puzzle p) {
  var s = PuzzleSession.start(p);
  for (var i = 0; i < p.moves.length; i += 2) {
    final (f, t, r) = parse(p.moves[i]);
    s = s.tryMove(f, t, promotion: r);
    expect(
      s.feedback,
      PuzzleFeedback.correct,
      reason: '${p.id}: ${p.moves[i]}',
    );
    if (s.pendingReply != null) {
      expect(s.pendingReply, p.moves[i + 1], reason: p.id);
      s = s.applyReply();
    }
  }
  return s;
}

void main() {
  test('ids are unique and every theme has puzzles', () {
    final ids = PuzzlePack.all.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    // New themes are filled by the bundled pack (see bundled_pack_test).
    for (final t in [
      PuzzleTheme.mateIn1,
      PuzzleTheme.mateIn2,
      PuzzleTheme.fork,
      PuzzleTheme.pinSkewer,
      PuzzleTheme.discovered,
    ]) {
      expect(PuzzlePack.ofTheme(t), isNotEmpty, reason: t.name);
    }
  });

  for (final p in PuzzlePack.all) {
    test('${p.id} is sound', () {
      final start = ChessGame.fromFen(p.fen);
      expect(p.moves.length.isOdd, isTrue, reason: 'ends on a player move');

      // The scripted line is legal.
      var g = start;
      for (final m in p.moves) {
        final next = g.playUci(m);
        expect(next, isNotNull, reason: '${p.id}: $m illegal in ${g.fen}');
        g = next!;
      }

      final mateIn = p.mateIn;
      if (mateIn != null) {
        expect(g.position.isCheckmate, isTrue, reason: '${p.id} line mates');
        expect(p.playerMoves, mateIn);
        expect(MateSolver.canMate(start.position, mateIn), isTrue);
        expect(
          MateSolver.canMate(start.position, mateIn - 1),
          isFalse,
          reason: '${p.id} has a shorter mate',
        );
      } else {
        final side = start.turn;
        int material(ChessGame x) =>
            x.materialBalance * (side == Side.white ? 1 : -1);
        expect(
          material(g) - material(start),
          greaterThanOrEqualTo(2),
          reason: '${p.id} should win material',
        );
      }

      final s = playScript(p);
      expect(s.state, PuzzleState.solved);
      expect(s.cleanSolve, isTrue);
    });
  }

  group('PuzzleSession', () {
    test('wrong move is not played, counts as a mistake, retry allowed', () {
      final p = PuzzlePack.byId('m1-back-rank')!;
      var s = PuzzleSession.start(p);
      s = s.tryMove(Square.fromName('e1'), Square.fromName('e2'));
      expect(s.feedback, PuzzleFeedback.wrong);
      expect(s.game.fen, ChessGame.fromFen(p.fen).fen);
      s = s.tryMove(Square.fromName('e1'), Square.fromName('e8'));
      expect(s.state, PuzzleState.solved);
      expect(s.cleanSolve, isFalse, reason: 'had a mistake');
    });

    test('any mate is accepted in a mate-in-1', () {
      final p = PuzzlePack.byId('m1-queen-kiss')!; // listed Qg7#, Qh7# also
      final s = PuzzleSession.start(p)
          .tryMove(Square.fromName('a7'), Square.fromName('h7'));
      expect(s.state, PuzzleState.solved);
    });

    test('alternative mating line in a mate-in-2 is accepted', () {
      final p = PuzzlePack.byId('m2-ladder')!; // listed Ra7; Rb7 also works
      var s = PuzzleSession.start(p)
          .tryMove(Square.fromName('b1'), Square.fromName('b7'));
      expect(s.feedback, PuzzleFeedback.correct);
      expect(s.offScript, isTrue);
      s = s.applyReply();
      // Find the mate the solver says exists and play it.
      final mate = MateSolver.moves(s.game.position)
          .firstWhere((m) => s.game.position.playUnchecked(m).isCheckmate);
      s = s.tryMove(mate.from, mate.to, promotion: mate.promotion);
      expect(s.state, PuzzleState.solved);
    });

    test('hint marks the piece and the solve as assisted', () {
      final p = PuzzlePack.byId('t-knight-fork')!;
      var s = PuzzleSession.start(p).revealHint();
      expect(s.hintSquare, Square.fromName('d5'));
      expect(s.hintsUsed, 1);
      s = playScriptFrom(s, p);
      expect(s.state, PuzzleState.solved);
      expect(s.cleanSolve, isFalse);
    });

    test('revealing the solution plays the line to the end', () {
      final p = PuzzlePack.byId('m2-philidor')!;
      final s = PuzzleSession.start(p).revealSolution();
      expect(s.state, PuzzleState.revealed);
      expect(s.game.position.isCheckmate, isTrue);
    });

    test('black-to-move puzzles orient to Black', () {
      final s = PuzzleSession.start(PuzzlePack.byId('m1-black-back-rank')!);
      expect(s.playerSide, Side.black);
    });
  });

  group('selection', () {
    test('daily puzzle is stable per day and changes across days', () {
      final a = PuzzlePack.daily(DateTime(2026, 12, 1, 8));
      final b = PuzzlePack.daily(DateTime(2026, 12, 1, 23));
      final c = PuzzlePack.daily(DateTime(2026, 12, 2));
      expect(a.id, b.id);
      expect(a.id, isNot(c.id));
    });

    test('next prefers unseen puzzles near the rating', () {
      final p = PuzzlePack.next(
        theme: PuzzleTheme.mateIn1,
        attempted: {'m1-back-rank'},
        solved: {'m1-back-rank'},
        rating: 900,
      );
      expect(p.theme, PuzzleTheme.mateIn1);
      expect(p.id, isNot('m1-back-rank'));
      expect((p.rating - 900).abs(), lessThanOrEqualTo(50));
    });
  });
}

PuzzleSession playScriptFrom(PuzzleSession s, Puzzle p) {
  for (var i = s.index; i < p.moves.length; i += 2) {
    final (f, t, r) = parse(p.moves[i]);
    s = s.tryMove(f, t, promotion: r);
    if (s.pendingReply != null) s = s.applyReply();
  }
  return s;
}
