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
      id: 'pawnelope',
      name: 'Pawnelope',
      level: 'Improver',
      rating: 1000,
      tagline: 'Loves pushing pawns. Solid, but misses the odd tactic.',
      style: HumanizedStyle(
        depth: 3,
        candidates: 5,
        temperature: 80,
        blunderChance: 0.05,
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
      id: 'fork',
      name: 'Professor Fork',
      level: 'Intermediate',
      rating: 1400,
      tagline: 'Always hunting for forks and double attacks.',
      style: EloStyle(elo: 1400, thinkTime: Duration(milliseconds: 300)),
    ),
    BotProfile(
      id: 'gambit',
      name: 'Sir Gambit',
      level: 'Advanced',
      rating: 1600,
      tagline: 'Loves the initiative. Will sacrifice for an attack.',
      style: EloStyle(elo: 1600, thinkTime: Duration(milliseconds: 350)),
    ),
    BotProfile(
      id: 'castellan',
      name: 'Castellan',
      level: 'Strong club',
      rating: 1800,
      tagline: 'Rock-solid defence. Waits for you to overreach.',
      style: EloStyle(elo: 1800, thinkTime: Duration(milliseconds: 420)),
    ),
    BotProfile(
      id: 'duchess',
      name: 'The Duchess',
      level: 'Expert',
      rating: 2000,
      tagline: 'Patient, positional, and very hard to trick.',
      style: EloStyle(elo: 2000, thinkTime: Duration(milliseconds: 500)),
    ),
    BotProfile(
      id: 'baron',
      name: 'Baron Zugzwang',
      level: 'Candidate Master',
      rating: 2200,
      tagline: 'Squeezes every endgame until you run out of good moves.',
      style: EloStyle(elo: 2200, thinkTime: Duration(milliseconds: 600)),
    ),
    BotProfile(
      id: 'knightfall',
      name: 'Knightfall',
      level: 'Master',
      rating: 2500,
      tagline: 'Master strength. Every mistake will be found.',
      style: EloStyle(elo: 2500, thinkTime: Duration(milliseconds: 750)),
    ),
  ];

  // ── Custom bot ─────────────────────────────────────────────────────────

  /// Ratings the custom bot can be set to.
  static const customMin = 400;
  static const customMax = 2800;
  static const customStep = 50;
  static const customDefault = 1500;

  static const _customPrefix = 'custom-';

  static bool isCustom(String id) => id.startsWith(_customPrefix);

  /// Knightly Engine: plays at any rating the player picks. The rating
  /// lives in the id (`custom-1650`), so saved games keep their strength.
  static BotProfile custom(int rating) {
    final r = clampCustom(rating);
    return BotProfile(
      id: '$_customPrefix$r',
      name: 'Knightly Engine',
      level: 'Any rating',
      rating: r,
      tagline:
          'Set any rating from $customMin to $customMax and play at '
          'exactly your level.',
      style: styleFor(r),
    );
  }

  static int clampCustom(int rating) =>
      (rating.clamp(customMin, customMax) / customStep).round() * customStep;

  /// Playing style for any rating: human-like sampling below Stockfish's
  /// limiter floor (~1320), the Elo limiter above it.
  static BotStyle styleFor(int rating) {
    if (rating >= 1320) {
      final ms = (250 + (rating - 1320) * 0.35).round().clamp(250, 900);
      return EloStyle(
        elo: rating,
        thinkTime: Duration(milliseconds: ms),
      );
    }
    // 400 → Pip-like, 1300 → a little stronger than Bishop Ada.
    final t = ((rating - 400) / 900).clamp(0.0, 1.0);
    return HumanizedStyle(
      depth: (1 + t * 4).round(),
      candidates: (8 - t * 4).round(),
      temperature: 260 - t * 215,
      blunderChance: 0.22 - t * 0.20,
    );
  }

  static BotProfile byId(String id) {
    if (isCustom(id)) {
      final rating = int.tryParse(id.substring(_customPrefix.length));
      return custom(rating ?? customDefault);
    }
    return all.firstWhere((b) => b.id == id, orElse: () => all.first);
  }
}
