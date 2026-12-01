import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';

import 'bots.dart';
import 'engine_models.dart';

/// Turns an engine result into the move a bot actually plays.
class MoveSelector {
  MoveSelector([math.Random? random]) : _random = random ?? math.Random();

  final math.Random _random;

  /// Picks a move for a bot of [style].
  ///
  /// [legalUciMoves] is used for the occasional blunder and as a fallback.
  /// Returns `null` only if there are no legal moves at all.
  String? choose({
    required BotStyle style,
    required EngineResult result,
    required Side sideToMove,
    required List<String> legalUciMoves,
  }) {
    if (legalUciMoves.isEmpty) return null;

    switch (style) {
      case EloStyle():
        return result.bestMove ?? legalUciMoves.first;

      case HumanizedStyle(:final temperature, :final blunderChance):
        final lines = result.lines;
        // Never "blunder" past a forced mate for us — even beginners take a
        // mate in one when they see it.
        final hasMateInOne =
            lines.isNotEmpty &&
            lines.first.evaluation.mate == (sideToMove == Side.white ? 1 : -1);
        if (!hasMateInOne && _random.nextDouble() < blunderChance) {
          return legalUciMoves[_random.nextInt(legalUciMoves.length)];
        }
        if (lines.isEmpty) return result.bestMove ?? legalUciMoves.first;

        final scores = [
          for (final l in lines) l.evaluation.scoreFor(sideToMove).toDouble(),
        ];
        final best = scores.reduce(math.max);
        final weights = [
          for (final s in scores) math.exp((s - best) / temperature),
        ];
        final total = weights.reduce((a, b) => a + b);
        var pick = _random.nextDouble() * total;
        for (var i = 0; i < lines.length; i++) {
          pick -= weights[i];
          if (pick <= 0) return lines[i].move;
        }
        return lines.last.move;
    }
  }
}
