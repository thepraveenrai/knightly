import 'package:dartchess/dartchess.dart';

/// A move that has been played, with everything the UI, analysis and lessons
/// need to know about it without recomputing.
final class MoveRecord {
  const MoveRecord({
    required this.from,
    required this.to,
    required this.san,
    required this.piece,
    required this.before,
    required this.after,
    this.captured,
    this.promotion,
    this.castling,
    this.isEnPassant = false,
  });

  /// Origin square.
  final Square from;

  /// Destination square of the moving piece as players think of it
  /// (for castling this is the king's destination, e.g. g1 — not the rook).
  final Square to;

  /// Standard Algebraic Notation including check/mate suffix (e.g. `Nxf7+`).
  final String san;

  /// The piece that moved (before any promotion).
  final Piece piece;

  /// Piece removed from the board by this move, if any.
  final Piece? captured;

  /// Promotion role chosen, if this was a promotion.
  final Role? promotion;

  /// Castling side, if this was castling.
  final CastlingSide? castling;

  final bool isEnPassant;

  /// Position before and after the move.
  final Position before;
  final Position after;

  Side get side => piece.color;
  bool get isCapture => captured != null;
  bool get givesCheck => after.isCheck;
  bool get isCheckmate => after.isCheckmate;

  /// UCI notation using the king's destination for castling (e.g. `e1g1`).
  String get uci =>
      '${from.name}${to.name}${promotion != null ? promotion!.letter : ''}';

  /// The 1-based full-move number this move belongs to.
  int get moveNumber => before.fullmoves;

  @override
  String toString() => 'MoveRecord($san)';
}
