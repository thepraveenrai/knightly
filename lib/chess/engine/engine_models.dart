import 'package:dartchess/dartchess.dart';

/// How long / how deep the engine should think.
sealed class SearchLimit {
  const SearchLimit();
  String get uci;
}

final class DepthLimit extends SearchLimit {
  const DepthLimit(this.depth);
  final int depth;
  @override
  String get uci => 'depth $depth';
}

final class MoveTimeLimit extends SearchLimit {
  const MoveTimeLimit(this.duration);
  final Duration duration;
  @override
  String get uci => 'movetime ${duration.inMilliseconds}';
}

/// Stops at whichever comes first: [depth] or [duration].
final class DepthTimeLimit extends SearchLimit {
  const DepthTimeLimit(this.depth, this.duration);
  final int depth;
  final Duration duration;
  @override
  String get uci => 'depth $depth movetime ${duration.inMilliseconds}';
}

final class NodesLimit extends SearchLimit {
  const NodesLimit(this.nodes);
  final int nodes;
  @override
  String get uci => 'nodes $nodes';
}

/// Strength settings applied before a search.
sealed class EngineStrength {
  const EngineStrength();
}

/// Full strength (used for hints and analysis).
final class FullStrength extends EngineStrength {
  const FullStrength();
}

/// Stockfish's built-in Elo limiter (valid roughly 1320–3190).
final class EloStrength extends EngineStrength {
  const EloStrength(this.elo);
  final int elo;
}

/// A single search request.
final class EngineRequest {
  const EngineRequest({
    required this.startFen,
    this.uciMoves = const [],
    required this.limit,
    this.multiPv = 1,
    this.strength = const FullStrength(),
  });

  /// Position the game started from, plus the moves played since — sent this
  /// way so the engine can see repetitions.
  final String startFen;
  final List<String> uciMoves;
  final SearchLimit limit;
  final int multiPv;
  final EngineStrength strength;
}

/// Engine evaluation, always from **White's** point of view.
final class Eval implements Comparable<Eval> {
  const Eval.cp(int this.centipawns) : mate = null;
  const Eval.mate(int this.mate) : centipawns = null;

  final int? centipawns;

  /// Moves to mate; positive = White mates, negative = Black mates.
  final int? mate;

  bool get isMate => mate != null;

  /// A single comparable number (mates map to very large values).
  int get score {
    if (mate != null) {
      final m = mate!;
      return m > 0 ? 100000 - m * 100 : -100000 - m * 100;
    }
    return centipawns!;
  }

  /// Score for [side] (positive is good for that side).
  int scoreFor(Side side) => side == Side.white ? score : -score;

  /// Human-friendly string: `+1.4`, `-0.3`, `M3`, `-M2`.
  String get display {
    if (mate != null) return mate! > 0 ? 'M${mate!}' : '-M${-mate!}';
    final pawns = centipawns! / 100;
    final s = pawns.abs().toStringAsFixed(1);
    if (centipawns == 0) return '0.0';
    return pawns > 0 ? '+$s' : '-$s';
  }

  @override
  int compareTo(Eval other) => score.compareTo(other.score);

  @override
  bool operator ==(Object other) =>
      other is Eval && other.centipawns == centipawns && other.mate == mate;

  @override
  int get hashCode => Object.hash(centipawns, mate);

  @override
  String toString() => 'Eval($display)';
}

/// One principal variation reported by the engine.
final class EngineLine {
  const EngineLine({
    required this.multiPv,
    required this.depth,
    required this.evaluation,
    required this.pv,
  });

  final int multiPv;
  final int depth;
  final Eval evaluation;

  /// Moves in UCI notation; the first is this line's candidate move.
  final List<String> pv;

  String get move => pv.first;
}

/// Final result of a search.
final class EngineResult {
  const EngineResult({required this.bestMove, required this.lines});

  /// UCI best move, or `null` when there is no legal move.
  final String? bestMove;

  /// Best line per MultiPV slot, ordered best first.
  final List<EngineLine> lines;

  Eval? get evaluation => lines.isEmpty ? null : lines.first.evaluation;
}
