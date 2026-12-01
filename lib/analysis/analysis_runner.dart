import '../chess/chess.dart';
import 'game_analysis.dart';

/// Runs the engine over every position of a game.
abstract final class AnalysisRunner {
  /// Per-position search: depth 12 or 220 ms, whichever comes first, with
  /// two lines so "only moves" can be detected.
  static const limit = DepthTimeLimit(12, Duration(milliseconds: 220));

  /// Evaluates the start position and the position after every move.
  ///
  /// [onProgress] receives (done, total). Returns `null` if [isCancelled]
  /// became true.
  static Future<List<PositionEval>?> evaluate(
    ChessEngine engine,
    ChessGame game, {
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final total = game.moves.length + 1;
    final evals = <PositionEval>[];
    await engine.newGame();
    for (var ply = 0; ply < total; ply++) {
      if (isCancelled?.call() ?? false) return null;
      final position = game.truncate(ply);
      final terminal = GameAnalyzer.terminal(position);
      if (terminal != null) {
        evals.add(terminal);
      } else {
        final result = await engine.search(
          EngineRequest(
            startFen: game.startFen,
            uciMoves: game.uciMoves.sublist(0, ply),
            limit: limit,
            multiPv: 2,
          ),
        );
        evals.add(
          PositionEval(
            eval: result.evaluation ?? const Eval.cp(0),
            best: result.bestMove,
            second: result.lines.length > 1 ? result.lines[1].evaluation : null,
          ),
        );
      }
      onProgress?.call(ply + 1, total);
    }
    return evals;
  }
}
