import 'package:dartchess/dartchess.dart';

import 'game_status.dart';
import 'move_record.dart';

/// An immutable chess game: a starting position plus the moves played from it.
///
/// This is Knightly's single source of truth for rules. It wraps `dartchess`
/// so that the rest of the app never touches the rules library directly —
/// swapping or extending the rules engine only changes this file.
///
/// Every mutation returns a new [ChessGame], which makes undo, game review and
/// analysis trivial: they are just different slices of [moves].
final class ChessGame {
  ChessGame._(this.initial, List<MoveRecord> moves, {this.resignedBy})
    : moves = List.unmodifiable(moves);

  /// A new game from the standard starting position.
  factory ChessGame.standard() => ChessGame._(Chess.initial, const []);

  /// A new game from an arbitrary FEN (used by lessons and puzzles).
  ///
  /// Throws a [FormatException] if [fen] is malformed or illegal.
  factory ChessGame.fromFen(String fen) {
    try {
      return ChessGame._(Chess.fromSetup(Setup.parseFen(fen)), const []);
    } on FenException catch (e) {
      throw FormatException('Invalid FEN: ${e.cause.name}', fen);
    } on PositionSetupException catch (e) {
      throw FormatException('Illegal position: ${e.cause.name}', fen);
    }
  }

  /// Position the game started from.
  final Position initial;

  /// Moves played so far, oldest first.
  final List<MoveRecord> moves;

  /// Set when a player resigned.
  final Side? resignedBy;

  /// The current position.
  Position get position => moves.isEmpty ? initial : moves.last.after;

  Side get turn => position.turn;
  String get fen => position.fen;
  MoveRecord? get lastMove => moves.isEmpty ? null : moves.last;
  bool get canUndo => moves.isNotEmpty;
  bool get isCheck => position.isCheck;

  Piece? pieceAt(Square square) => position.board.pieceAt(square);

  /// Square of the king that is currently in check, if any.
  Square? get checkedKingSquare =>
      position.isCheck ? position.board.kingOf(position.turn) : null;

  // ---------------------------------------------------------------------------
  // Legal moves
  // ---------------------------------------------------------------------------

  /// Legal destinations for every movable piece of the side to move.
  ///
  /// Castling is expressed the way humans play it — the king moves two squares
  /// (e.g. e1 → g1) — rather than the internal king-takes-rook encoding.
  late final Map<Square, Set<Square>> legalMoves = _computeLegalMoves();

  Map<Square, Set<Square>> _computeLegalMoves() {
    // Resignation is the only end that freezes the board here. Mate and
    // stalemate have no legal moves anyway, and draw rules are enforced by
    // callers via [status]; not consulting it keeps replays O(n) instead of
    // recomputing repetition history on every move.
    if (resignedBy != null) return const {};
    final pos = position;
    final result = <Square, Set<Square>>{};
    makeLegalMoves(pos).forEach((from, dests) {
      // Drop the king-onto-own-rook castling encoding; keep g1/c1 style.
      final humanDests = {
        for (final to in dests)
          if (pos.board.pieceAt(to)?.color != pos.turn) to,
      };
      if (humanDests.isNotEmpty) result[from] = humanDests;
    });
    return Map.unmodifiable(result);
  }

  Set<Square> legalDestinationsFrom(Square from) =>
      legalMoves[from] ?? const {};

  bool isLegal(Square from, Square to) =>
      legalDestinationsFrom(from).contains(to);

  /// Whether moving [from] → [to] would be a pawn promotion (so the UI must
  /// ask which piece to promote to).
  bool isPromotion(Square from, Square to) {
    final piece = pieceAt(from);
    if (piece == null || piece.role != Role.pawn) return false;
    return to.rank == Rank.first || to.rank == Rank.eighth;
  }

  // ---------------------------------------------------------------------------
  // Playing moves
  // ---------------------------------------------------------------------------

  /// Plays [from] → [to]. Returns `null` if the move is illegal or the game is
  /// already over. [promotion] defaults to a queen when required.
  ChessGame? play(Square from, Square to, {Role? promotion}) {
    if (!isLegal(from, to)) return null;

    final pos = position;
    final piece = pos.board.pieceAt(from)!;
    final needsPromotion = isPromotion(from, to);
    final promo = needsPromotion ? (promotion ?? Role.queen) : null;
    if (promo == Role.pawn || promo == Role.king) return null;

    final move = pos.normalizeMove(
      NormalMove(from: from, to: to, promotion: promo),
    ) as NormalMove;

    final CastlingSide? castling = _castlingSide(piece, from, move.to);
    final target = pos.board.pieceAt(to);
    final isEnPassant =
        piece.role == Role.pawn && from.file != to.file && target == null;

    final Piece? captured = switch ((castling, isEnPassant)) {
      (CastlingSide _, _) => null,
      (_, true) => Piece(color: piece.color.opposite, role: Role.pawn),
      _ => target,
    };

    final (after, san) = pos.makeSan(move);

    return ChessGame._(initial, [
      ...moves,
      MoveRecord(
        from: from,
        to: to,
        san: san,
        piece: piece,
        captured: captured,
        promotion: promo,
        castling: castling,
        isEnPassant: isEnPassant,
        before: pos,
        after: after,
      ),
    ]);
  }

  /// Plays a move given in SAN (e.g. `Nf3`, `O-O`, `exd8=Q+`).
  /// Returns `null` if it can't be parsed or is illegal.
  ChessGame? playSan(String san) {
    final move = position.parseSan(san);
    if (move is! NormalMove) return null;
    final piece = pieceAt(move.from);
    var to = move.to;
    // Translate king-takes-rook castling back to the king's destination.
    if (piece?.role == Role.king && pieceAt(to)?.color == piece?.color) {
      final kingside = to.file > move.from.file;
      to = Square.fromCoords(kingside ? File.g : File.c, move.from.rank);
    }
    return play(move.from, to, promotion: move.promotion);
  }

  /// Plays a sequence of SAN moves; throws if any is illegal (handy for tests,
  /// lessons and opening books).
  ChessGame playSanLine(Iterable<String> sans) {
    var game = this;
    for (final san in sans) {
      final next = game.playSan(san);
      if (next == null) {
        throw ArgumentError.value(san, 'san', 'Illegal move in ${game.fen}');
      }
      game = next;
    }
    return game;
  }

  /// Plays a move in UCI notation (`e2e4`, `e7e8q`, castling as `e1g1`).
  /// Returns `null` if it is malformed or illegal.
  ChessGame? playUci(String uci) {
    if (uci.length < 4) return null;
    final from = Square.parse(uci.substring(0, 2));
    var to = Square.parse(uci.substring(2, 4));
    if (from == null || to == null) return null;
    final promotion = uci.length > 4 ? Role.fromChar(uci[4]) : null;
    // Accept the king-takes-rook castling encoding too.
    final piece = pieceAt(from);
    if (piece?.role == Role.king && pieceAt(to)?.color == piece?.color) {
      to = Square.fromCoords(to.file > from.file ? File.g : File.c, from.rank);
    }
    return play(from, to, promotion: promotion);
  }

  /// Replays [uciMoves] from [startFen]; stops at the first illegal move.
  factory ChessGame.fromUciMoves(String startFen, Iterable<String> uciMoves) {
    var game = startFen == Chess.initial.fen
        ? ChessGame.standard()
        : ChessGame.fromFen(startFen);
    for (final m in uciMoves) {
      final next = game.playUci(m);
      if (next == null) break;
      game = next;
    }
    return game;
  }

  /// FEN of the starting position.
  String get startFen => initial.fen;

  /// Played moves in UCI notation (castling as king-two-squares).
  List<String> get uciMoves => [for (final m in moves) m.uci];

  /// Every legal move for the side to move, in UCI notation.
  List<String> get legalUciMoves => [
    for (final MapEntry(key: from, value: dests) in legalMoves.entries)
      for (final to in dests)
        if (isPromotion(from, to))
          for (final r in const ['q', 'r', 'b', 'n']) '${from.name}${to.name}$r'
        else
          '${from.name}${to.name}',
  ];

  /// The game as PGN text.
  String toPgn({
    String white = 'White',
    String black = 'Black',
    DateTime? date,
    String event = 'Knightly game',
  }) {
    final d = date ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final headers = {
      'Event': event,
      'Site': 'Knightly',
      'Date': '${d.year}.${two(d.month)}.${two(d.day)}',
      'White': white,
      'Black': black,
      'Result': status.result == '½-½' ? '1/2-1/2' : status.result,
      if (startFen != Chess.initial.fen) ...{'SetUp': '1', 'FEN': startFen},
    };
    final head = headers.entries
        .map((e) => '[${e.key} "${e.value}"]')
        .join('\n');
    return '$head\n\n$sanLine ${headers['Result']}'.trim();
  }

  /// Takes back the last move. Returns this game unchanged if there is none.
  ChessGame undo() {
    if (resignedBy != null) return ChessGame._(initial, moves);
    if (moves.isEmpty) return this;
    return ChessGame._(initial, moves.sublist(0, moves.length - 1));
  }

  /// The game as it was after [ply] half-moves (0 = starting position).
  ChessGame truncate(int ply) =>
      ChessGame._(initial, moves.sublist(0, ply.clamp(0, moves.length)));

  ChessGame resign(Side side) {
    if (status.isOver) return this;
    return ChessGame._(initial, moves, resignedBy: side);
  }

  CastlingSide? _castlingSide(Piece piece, Square from, Square normalizedTo) {
    if (piece.role != Role.king) return null;
    final rook = position.board.pieceAt(normalizedTo);
    if (rook == null || rook.color != piece.color || rook.role != Role.rook) {
      return null;
    }
    return normalizedTo.file > from.file
        ? CastlingSide.king
        : CastlingSide.queen;
  }

  // ---------------------------------------------------------------------------
  // Game status
  // ---------------------------------------------------------------------------

  late final GameStatus status = _computeStatus();

  GameStatus _computeStatus() {
    if (resignedBy != null) {
      return GameStatus.ended(
        GameEndReason.resignation,
        winner: resignedBy!.opposite,
      );
    }
    final pos = position;
    if (pos.isCheckmate) {
      return GameStatus.ended(
        GameEndReason.checkmate,
        winner: pos.turn.opposite,
      );
    }
    if (pos.isStalemate) return const GameStatus.ended(GameEndReason.stalemate);
    if (pos.isInsufficientMaterial) {
      return const GameStatus.ended(GameEndReason.insufficientMaterial);
    }
    if (_isThreefoldRepetition()) {
      return const GameStatus.ended(GameEndReason.threefoldRepetition);
    }
    if (pos.halfmoves >= 100) {
      return const GameStatus.ended(GameEndReason.fiftyMoveRule);
    }
    return GameStatus.ongoing;
  }

  bool _isThreefoldRepetition() {
    // A repetition needs at least 8 reversible plies (no captures or pawn
    // moves), and positions before the last irreversible move can never
    // recur, so only that window is scanned.
    final window = position.halfmoves;
    if (window < 8) return false;
    final current = _repetitionKey(position);
    var count = 1;
    // Same side to move only: step back two plies at a time.
    for (var back = 2; back <= window; back += 2) {
      final i = moves.length - 1 - back;
      final pos = i >= 0 ? moves[i].after : (i == -1 ? initial : null);
      if (pos == null) break;
      if (_repetitionKey(pos) == current && ++count >= 3) return true;
    }
    return false;
  }

  /// Positions are "the same" for repetition when piece placement, side to
  /// move, castling rights and en-passant square all match.
  static String _repetitionKey(Position p) =>
      p.fen.split(' ').take(4).join(' ');

  // ---------------------------------------------------------------------------
  // Material
  // ---------------------------------------------------------------------------

  static const pieceValues = {
    Role.pawn: 1,
    Role.knight: 3,
    Role.bishop: 3,
    Role.rook: 5,
    Role.queen: 9,
    Role.king: 0,
  };

  /// Pieces captured *by* [side], in the order they were taken.
  List<Piece> capturedBy(Side side) => [
    for (final m in moves)
      if (m.side == side && m.captured != null) m.captured!,
  ];

  /// Material balance from White's point of view (positive = White ahead).
  int get materialBalance {
    var total = 0;
    for (final (_, piece) in position.board.pieces) {
      final v = pieceValues[piece.role]!;
      total += piece.color == Side.white ? v : -v;
    }
    return total;
  }

  /// Moves formatted for display: `["1. e4 e5", "2. Nf3 Nc6", ...]`.
  String get sanLine {
    final buf = StringBuffer();
    for (final m in moves) {
      if (m.side == Side.white) {
        buf.write('${m.moveNumber}. ');
      } else if (identical(m, moves.first)) {
        buf.write('${m.moveNumber}... ');
      }
      buf.write('${m.san} ');
    }
    return buf.toString().trim();
  }
}
