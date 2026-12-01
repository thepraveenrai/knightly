import 'dart:io' as io;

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

void main() {
  late int loaded;

  setUpAll(() {
    loaded = PuzzlePack.loadBundled(
      io.File('assets/puzzles/lichess_pack.tsv').readAsStringSync(),
    );
  });

  test('pack loads thousands of puzzles across every theme', () {
    expect(loaded, greaterThan(3500));
    expect(PuzzlePack.all.length, loaded + PuzzlePack.curated.length);
    final ids = PuzzlePack.all.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length), reason: 'unique ids');
    for (final t in PuzzleTheme.values) {
      expect(PuzzlePack.ofTheme(t).length, greaterThan(20), reason: t.name);
    }
    final ratings = PuzzlePack.all.map((p) => p.rating);
    expect(ratings.reduce((a, b) => a < b ? a : b), lessThan(600));
    expect(ratings.reduce((a, b) => a > b ? a : b), greaterThan(2200));
  });

  test('every bundled puzzle plays through and is solved', () {
    var mates = 0;
    for (final p in PuzzlePack.all.skip(PuzzlePack.curated.length)) {
      var s = PuzzleSession.start(p);
      for (var i = 0; i < p.moves.length; i += 2) {
        final (f, t, r) = parse(p.moves[i]);
        s = s.tryMove(f, t, promotion: r);
        expect(
          s.feedback,
          PuzzleFeedback.correct,
          reason: '${p.id} ${p.moves[i]}',
        );
        if (s.pendingReply != null) s = s.applyReply();
        if (s.isOver) break;
      }
      expect(s.state, PuzzleState.solved, reason: p.id);
      if (p.mateIn != null) {
        mates++;
        expect(s.game.position.isCheckmate, isTrue, reason: p.id);
      }
    }
    expect(mates, greaterThan(1000));
  });

  test('mate-in-1 and mate-in-2 puzzles are exact', () {
    for (final p in PuzzlePack.all.where((p) => (p.mateIn ?? 9) <= 2)) {
      final pos = ChessGame.fromFen(p.fen).position;
      expect(MateSolver.canMate(pos, p.mateIn!), isTrue, reason: p.id);
      if (p.mateIn == 2) {
        expect(MateSolver.canMate(pos, 1), isFalse, reason: '${p.id} has M1');
      }
    }
  });

  test('daily puzzle cycles through the whole pack without repeats', () {
    final seen = <String>{};
    final start = DateTime(2027);
    for (var d = 0; d < PuzzlePack.all.length; d++) {
      seen.add(PuzzlePack.daily(start.add(Duration(days: d))).id);
    }
    expect(seen, hasLength(PuzzlePack.all.length));
  });
}
