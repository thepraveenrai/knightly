import 'package:dartchess/dartchess.dart';

/// A tiny exhaustive mate finder for short mates (1–3 moves).
///
/// Used to accept any correct mating line in puzzles (not just the scripted
/// one) and, in tests, to prove that every mate puzzle is sound.
abstract final class MateSolver {
  /// All legal moves including the four promotion choices.
  static Iterable<NormalMove> moves(Position p) sync* {
    for (final MapEntry(key: from, value: dests) in p.legalMoves.entries) {
      final piece = p.board.pieceAt(from)!;
      for (final to in dests.squares) {
        final lastRank = to.rank == Rank.first || to.rank == Rank.eighth;
        if (piece.role == Role.pawn && lastRank) {
          for (final r in const [
            Role.queen,
            Role.rook,
            Role.bishop,
            Role.knight,
          ]) {
            yield NormalMove(from: from, to: to, promotion: r);
          }
        } else {
          yield NormalMove(from: from, to: to);
        }
      }
    }
  }

  /// Can the side to move in [p] force checkmate within [n] of its moves?
  static bool canMate(Position p, int n) {
    if (n <= 0) return false;
    for (final m in moves(p)) {
      if (p.playUnchecked(m).isCheckmate) return true;
    }
    if (n == 1) return false;
    for (final m in moves(p)) {
      if (defenderLoses(p.playUnchecked(m), n - 1)) return true;
    }
    return false;
  }

  /// With the defender to move in [p], does every reply allow mate within
  /// [n] attacker moves? (Stalemate counts as escaping.)
  static bool defenderLoses(Position p, int n) {
    if (p.isCheckmate) return true;
    final replies = moves(p).toList();
    if (replies.isEmpty) return false;
    return replies.every((r) => canMate(p.playUnchecked(r), n));
  }
}
