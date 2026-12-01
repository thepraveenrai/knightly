import 'package:dartchess/dartchess.dart';

import '../chess_game.dart';
import '../move_record.dart';
import 'engine_models.dart';

/// Explains, in plain language, why a suggested move is good.
///
/// Phase 2 uses fast heuristics over the move itself plus the engine's
/// evaluation; Phase 4 deepens this with full game analysis.
abstract final class MoveExplainer {
  static String explain({
    required ChessGame game,
    required MoveRecord move,
    Eval? evaluation,
  }) {
    final reasons = <String>[];
    final side = move.side;
    final after = move.after;

    if (after.isCheckmate) return 'This is checkmate — the game ends here.';

    if (evaluation != null && evaluation.isMate) {
      final m = evaluation.mate!;
      final forUs = (m > 0) == (side == Side.white);
      if (forUs) {
        reasons.add('It starts a forced checkmate in ${m.abs()}.');
      }
    }

    if (move.captured != null) {
      final gained = ChessGame.pieceValues[move.captured!.role]!;
      final risked = ChessGame.pieceValues[move.piece.role]!;
      final name = _roleName(move.captured!.role);
      if (!_isAttacked(after, move.to, by: side.opposite) || gained > risked) {
        reasons.add('It wins the $name.');
      } else {
        reasons.add('It trades for the $name.');
      }
    }

    if (move.castling != null) {
      reasons.add('Castling tucks your king to safety and activates a rook.');
    }

    if (move.promotion != null) {
      reasons.add('Promoting gives you a new ${_roleName(move.promotion!)}.');
    }

    if (move.givesCheck && reasons.isEmpty) {
      reasons.add('It checks the king and keeps the initiative.');
    }

    // Escaping a threat: the moved piece was attacked and is now safe.
    if (move.captured == null &&
        _isAttacked(move.before, move.from, by: side.opposite) &&
        !_isAttacked(after, move.to, by: side.opposite) &&
        move.piece.role != Role.pawn) {
      reasons.add('It moves your ${_roleName(move.piece.role)} out of danger.');
    }

    final target = _newlyAttacked(move);
    if (target != null && move.captured == null) {
      final (role, square, attackers, defenders) = target;
      final name = role == Role.pawn
          ? 'the pawn on ${square.name}'
          : 'the ${_roleName(role)}';
      if (attackers >= 2 && attackers > defenders) {
        reasons.add(
          'It piles pressure on $name — now attacked $attackers times but '
          'defended only ${defenders == 0
              ? 'zero times'
              : defenders == 1
              ? 'once'
              : '$defenders times'}.',
        );
      } else if (role != Role.pawn) {
        reasons.add('It attacks $name.');
      }
    }

    final opening = move.before.fullmoves <= 10;
    final homeRank = side == Side.white ? Rank.first : Rank.eighth;
    if (opening &&
        reasons.isEmpty &&
        (move.piece.role == Role.knight || move.piece.role == Role.bishop) &&
        move.from.rank == homeRank) {
      reasons.add('It develops a piece toward the centre.');
    }

    const centre = {'d4', 'e4', 'd5', 'e5'};
    if (reasons.isEmpty && centre.contains(move.to.name)) {
      reasons.add('It claims space in the centre.');
    }

    if (reasons.isEmpty) {
      reasons.add('It improves your position without creating weaknesses.');
    }

    final evalText = evaluation == null || evaluation.isMate
        ? ''
        : ' Engine evaluation after this move: ${evaluation.display}.';
    return '${reasons.take(2).join(' ')}$evalText';
  }

  static bool _isAttacked(Position pos, Square square, {required Side by}) =>
      pos.kingAttackers(square, by).isNotEmpty;

  /// The most significant enemy piece the moved piece newly attacks, with how
  /// many of our pieces attack it and how many of theirs defend it.
  ///
  /// Under-defended targets rank first, then higher-value pieces.
  static (Role, Square, int, int)? _newlyAttacked(MoveRecord move) {
    final after = move.after;
    (Role, Square, int, int)? best;
    var bestScore = -1;
    for (final (sq, piece) in after.board.pieces) {
      if (piece.color == move.side || piece.role == Role.king) continue;
      final attackers = after.kingAttackers(sq, move.side);
      if (!attackers.has(move.to)) continue;
      final wasAttacked = move.before
          .kingAttackers(sq, move.side)
          .has(move.from);
      if (wasAttacked) continue;
      final defenders = after.kingAttackers(sq, piece.color).size;
      final underDefended = attackers.size > defenders;
      final score =
          ChessGame.pieceValues[piece.role]! + (underDefended ? 20 : 0);
      if (score > bestScore) {
        bestScore = score;
        best = (piece.role, sq, attackers.size, defenders);
      }
    }
    return best;
  }

  static String _roleName(Role role) => switch (role) {
    Role.pawn => 'pawn',
    Role.knight => 'knight',
    Role.bishop => 'bishop',
    Role.rook => 'rook',
    Role.queen => 'queen',
    Role.king => 'king',
  };
}
