import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/analysis/game_analysis.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/data/analysis_repository.dart';
import 'package:knightly/data/game_repository.dart';
import 'package:knightly/data/saved_game.dart';
import 'package:sembast/sembast_memory.dart';

SavedGame saved(String id, ChessGame g) => SavedGame.fromGame(
  id: id,
  mode: GameMode.local,
  game: g,
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  test(
    'clearing history removes finished games and their reviews only',
    () async {
      final db = newDatabaseFactoryMemory().openDatabase('h.db');
      final games = SembastGameRepository(db);
      final analysis = SembastAnalysisRepository(db);

      final mated = ChessGame.standard().playSanLine([
        'f3',
        'e5',
        'g4',
        'Qh4#',
      ]);
      final resigned = ChessGame.standard().playSan('e4')!.resign(Side.black);
      final ongoing = ChessGame.standard().playSanLine(['d4', 'd5']);
      await games.save(saved('a', mated));
      await games.save(saved('b', resigned));
      await games.save(saved('c', ongoing));
      const evals = [PositionEval(eval: Eval.cp(0))];
      await analysis.save('a', evals, whiteAccuracy: 50);
      await analysis.save('c', evals, whiteAccuracy: 70);

      var notified = 0;
      final sub = games.changes.listen((_) => notified++);
      addTearDown(sub.cancel);

      final removed = await games.clearFinished();
      await analysis.deleteFor(removed);

      expect(removed.toSet(), {'a', 'b'});
      expect((await games.all()).map((g) => g.id), ['c']);
      expect((await games.latestOngoing())!.id, 'c');
      expect(await analysis.evals('a'), isNull);
      expect(await analysis.evals('c'), isNotNull);
      expect((await analysis.summaries()).map((s) => s.gameId), ['c']);
      await pumpEventQueue();
      expect(notified, 1, reason: 'screens refresh once');
    },
  );
}
