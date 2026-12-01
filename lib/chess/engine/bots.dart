import 'engine_models.dart';

/// How a bot chooses its moves.
sealed class BotStyle {
  const BotStyle();
}

/// Human-like weak play: look at several candidate moves at shallow depth and
/// sample one, preferring better moves, with an occasional outright blunder.
///
/// Stockfish's own limiter bottoms out around 1300 Elo, so the beginner bots
/// use this instead — they make *believable* mistakes rather than random ones.
final class HumanizedStyle extends BotStyle {
  const HumanizedStyle({
    required this.depth,
    required this.candidates,
    required this.temperature,
    required this.blunderChance,
  });

  final int depth;

  /// MultiPV count: how many candidate moves the bot "considers".
  final int candidates;

  /// Softmax temperature in centipawns — higher means sloppier.
  final double temperature;

  /// Probability of playing a random legal move instead.
  final double blunderChance;
}

/// Stockfish's built-in UCI_Elo limiter.
final class EloStyle extends BotStyle {
  const EloStyle({required this.elo, required this.thinkTime});
  final int elo;
  final Duration thinkTime;
}

/// A named opponent on the bot ladder.
final class BotProfile {
  const BotProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.rating,
    required this.tagline,
    required this.style,
  });

  final String id;
  final String name;
  final String level;
  final int rating;
  final String tagline;
  final BotStyle style;

  EngineRequest request({
    required String startFen,
    required List<String> uciMoves,
  }) => switch (style) {
    HumanizedStyle(:final depth, :final candidates) => EngineRequest(
      startFen: startFen,
      uciMoves: uciMoves,
      limit: DepthLimit(depth),
      multiPv: candidates,
    ),
    EloStyle(:final elo, :final thinkTime) => EngineRequest(
      startFen: startFen,
      uciMoves: uciMoves,
      limit: MoveTimeLimit(thinkTime),
      strength: EloStrength(elo),
    ),
  };
}

abstract final class Bots {
  static const all = [
    BotProfile(
      id: 'pip',
      name: 'Pip',
      level: 'Beginner',
      rating: 400,
      tagline: 'Just learned how the pieces move. Friendly and forgiving.',
      style: HumanizedStyle(
        depth: 1,
        candidates: 8,
        temperature: 260,
        blunderChance: 0.22,
      ),
    ),
    BotProfile(
      id: 'rookie',
      name: 'Rook-ie',
      level: 'Casual',
      rating: 800,
      tagline: 'Knows the basics, but leaves pieces hanging now and then.',
      style: HumanizedStyle(
        depth: 2,
        candidates: 6,
        temperature: 120,
        blunderChance: 0.08,
      ),
    ),
    BotProfile(
      id: 'ada',
      name: 'Bishop Ada',
      level: 'Club',
      rating: 1200,
      tagline: 'Spots simple tactics. Punishes careless moves.',
      style: HumanizedStyle(
        depth: 5,
        candidates: 4,
        temperature: 45,
        blunderChance: 0.02,
      ),
    ),
    BotProfile(
      id: 'gambit',
      name: 'Sir Gambit',
      level: 'Advanced',
      rating: 1600,
      tagline: 'Loves the initiative. Will sacrifice for an attack.',
      style: EloStyle(elo: 1600, thinkTime: Duration(milliseconds: 600)),
    ),
    BotProfile(
      id: 'duchess',
      name: 'The Duchess',
      level: 'Expert',
      rating: 2000,
      tagline: 'Patient, positional, and very hard to trick.',
      style: EloStyle(elo: 2000, thinkTime: Duration(milliseconds: 900)),
    ),
    BotProfile(
      id: 'knightfall',
      name: 'Knightfall',
      level: 'Master',
      rating: 2500,
      tagline: 'Master strength. Every mistake will be found.',
      style: EloStyle(elo: 2500, thinkTime: Duration(milliseconds: 1200)),
    ),
  ];

  static BotProfile byId(String id) =>
      all.firstWhere((b) => b.id == id, orElse: () => all.first);
}
