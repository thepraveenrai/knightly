import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/analysis/analysis_runner.dart';
import 'package:knightly/analysis/game_analysis.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/puzzles/puzzle.dart';

import '../helpers/fakes.dart';

PositionEval cp(int v, String best, {int? second}) => PositionEval(
  eval: Eval.cp(v),
  best: best,
  second: second == null ? null : Eval.cp(second),
);

void main() {
  // 1.e4 e5 2.Qh5 Nc6 3.Bc4 Nf6?? 4.Qxf7#
  final game = ChessGame.standard().playSanLine([
    'e4',
    'e5',
    'Qh5',
    'Nc6',
    'Bc4',
    'Nf6',
    'Qxf7#',
  ]);
  final evals = [
    cp(30, 'e2e4'),
    cp(30, 'e7e5'),
    cp(30, 'g1f3'), // Qh5 is not best
    cp(10, 'b8c6'),
    cp(30, 'f1c4'),
    cp(40, 'g7g6', second: 60), // Black to move: Nf6?? blunders
    const PositionEval(eval: Eval.mate(1), best: 'h5f7'),
    GameAnalyzer.terminal(game)!,
  ];

  group('WinChance', () {
    test('is 50 at equality, symmetric and saturates on mate', () {
      expect(WinChance.of(const Eval.cp(0), Side.white), closeTo(50, 0.01));
      expect(
        WinChance.of(const Eval.cp(200), Side.white) +
            WinChance.of(const Eval.cp(200), Side.black),
        closeTo(100, 0.01),
      );
      expect(WinChance.of(const Eval.mate(3), Side.white), 100);
      expect(WinChance.of(const Eval.mate(3), Side.black), 0);
    });
  });

  group('classification', () {
    final a = GameAnalyzer.classify(game, evals);

    test('best, small-loss and checkmate moves', () {
      expect(a.moves[0].cls, MoveClass.best); // e4
      expect(a.moves[2].cls, MoveClass.excellent); // Qh5, tiny loss
      expect(a.moves[2].bestSan, 'Nf3');
      expect(a.moves[6].cls, MoveClass.best); // Qxf7#
      expect(a.moves[6].explanation, contains('Checkmate'));
    });

    test('the losing move is a blunder with a concrete explanation', () {
      final nf6 = a.moves[5];
      expect(nf6.record.san, 'Nf6');
      expect(nf6.cls, MoveClass.blunder);
      expect(nf6.refutationSan, 'Qxf7#');
      expect(nf6.explanation, contains('forced mate'));
      expect(nf6.explanation, contains('Better was g6'));
    });

    test('accuracy, counts and key moments', () {
      expect(a.accuracy(Side.white)!, greaterThan(a.accuracy(Side.black)!));
      expect(a.count(Side.black, MoveClass.blunder), 1);
      expect(a.keyMoments.map((m) => m.record.san), contains('Nf6'));
      expect(a.whiteWinSeries, hasLength(game.moves.length + 1));
      expect(a.whiteWinSeries.last, 100);
    });

    test('recommendations target the error type', () {
      final recs = a.recommendations(side: Side.black);
      expect(recs.first.puzzleTheme, PuzzleTheme.fork);
      expect(recs.first.title, contains('loose pieces'));
    });

    test('only move is "great"; dropping a win is "missed win"', () {
      final g = ChessGame.standard().playSanLine(['e4', 'e5']);
      final great = GameAnalyzer.classify(g, [
        cp(30, 'e2e4', second: -300),
        cp(30, 'e7e5'),
        cp(30, 'g1f3'),
      ]);
      expect(great.moves[0].cls, MoveClass.great);

      final missed = GameAnalyzer.classify(g, [
        cp(600, 'd2d4'),
        cp(50, 'e7e5'),
        cp(50, 'g1f3'),
      ]);
      expect(missed.moves[0].cls, MoveClass.missedWin);
      expect(missed.recommendations(side: Side.white), isNotEmpty);
    });
  });

  test('evals round-trip through JSON', () {
    for (final e in evals) {
      final back = PositionEval.fromJson(e.toJson());
      expect(back.eval, e.eval);
      expect(back.best, e.best);
      expect(back.second, e.second);
    }
  });

  test('runner evaluates every position and reports progress', () async {
    final engine = FakeEngine();
    final progress = <int>[];
    final result = await AnalysisRunner.evaluate(
      engine,
      game,
      onProgress: (done, _) => progress.add(done),
    );
    expect(result, hasLength(game.moves.length + 1));
    expect(result!.last.eval.mate, isNotNull, reason: 'final mate is terminal');
    expect(progress.last, game.moves.length + 1);
    expect(engine.requests.every((r) => r.multiPv == 2), isTrue);
    // Terminal position needs no search.
    expect(engine.requests, hasLength(game.moves.length));
  });

  test('runner stops when cancelled', () async {
    var n = 0;
    final result = await AnalysisRunner.evaluate(
      FakeEngine(),
      game,
      onProgress: (_, _) => n++,
      isCancelled: () => n >= 2,
    );
    expect(result, isNull);
  });
}
