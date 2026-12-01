import 'package:dartchess/dartchess.dart';

/// Why a game ended.
enum GameEndReason {
  checkmate,
  stalemate,
  insufficientMaterial,
  threefoldRepetition,
  fiftyMoveRule,
  resignation,
}

/// The current state of a game: still running, or finished with a result.
final class GameStatus {
  const GameStatus._() : reason = null, winner = null;

  static const ongoing = GameStatus._();

  const GameStatus.ended(GameEndReason this.reason, {this.winner});

  /// `null` while the game is in progress.
  final GameEndReason? reason;

  /// The winning side, or `null` for a draw (or an ongoing game).
  final Side? winner;

  bool get isOngoing => reason == null;
  bool get isOver => reason != null;
  bool get isDraw => isOver && winner == null;

  /// Short, human headline, e.g. "Checkmate" or "Draw by repetition".
  String get headline => switch (reason) {
    null => 'In progress',
    GameEndReason.checkmate => 'Checkmate',
    GameEndReason.resignation => 'Resignation',
    GameEndReason.stalemate => 'Stalemate',
    GameEndReason.insufficientMaterial => 'Draw · Insufficient material',
    GameEndReason.threefoldRepetition => 'Draw · Threefold repetition',
    GameEndReason.fiftyMoveRule => 'Draw · Fifty-move rule',
  };

  /// One-line explanation suitable for learners.
  String get explanation => switch (reason) {
    null => '',
    GameEndReason.checkmate =>
      'The king is in check and has no legal way to escape.',
    GameEndReason.resignation => '${_name(winner!.opposite)} resigned.',
    GameEndReason.stalemate =>
      'The side to move has no legal moves but is not in check — '
          "that's a draw.",
    GameEndReason.insufficientMaterial =>
      'Neither side has enough pieces left to deliver checkmate.',
    GameEndReason.threefoldRepetition =>
      'The same position appeared three times.',
    GameEndReason.fiftyMoveRule =>
      'Fifty moves passed with no capture or pawn move.',
  };

  /// PGN-style result string.
  String get result => switch ((isOver, winner)) {
    (false, _) => '*',
    (true, Side.white) => '1-0',
    (true, Side.black) => '0-1',
    (true, null) => '½-½',
  };

  static String _name(Side side) => side == Side.white ? 'White' : 'Black';

  @override
  bool operator ==(Object other) =>
      other is GameStatus && other.reason == reason && other.winner == winner;

  @override
  int get hashCode => Object.hash(reason, winner);

  @override
  String toString() => 'GameStatus($reason, winner: $winner)';
}
