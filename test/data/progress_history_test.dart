import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/analysis/game_analysis.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/data/analysis_repository.dart';
import 'package:knightly/data/puzzle_progress.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test('puzzle rating history records each rated attempt (capped)', () {
    var s = const PuzzleStats();
    for (var i = 0; i < 70; i++) {
      s = s.afterAttempt(
        puzzleRating: 800,
        clean: i.isEven,
        now: DateTime(2026, 12, 1),
      );
    }
    expect(s.ratingHistory, hasLength(60));
    expect(s.ratingHistory.last, s.rating);
    final back = PuzzleStats.fromJson(s.toJson());
    expect(back.ratingHistory, s.ratingHistory);
  });

  test('analysis summaries store accuracy per reviewed game', () async {
    final repo = SembastAnalysisRepository(
      newDatabaseFactoryMemory().openDatabase('a.db'),
    );
    const evals = [PositionEval(eval: Eval.cp(20), best: 'e2e4')];
    await repo.save('g1', evals, whiteAccuracy: 82.5, blackAccuracy: 61);
    await repo.save('g2', evals, whiteAccuracy: 90);
    final all = await repo.summaries();
    expect(all.map((s) => s.gameId), ['g1', 'g2']);
    expect(all.first.white, 82.5);
    expect(all.first.black, 61);
    expect(all.last.black, isNull);
    expect(await repo.evals('g1'), hasLength(1));
  });
}
