import 'package:dartchess/dartchess.dart' show NormalMove;

import '../chess/chess.dart';
import 'mate_solver.dart';
import 'puzzle.dart';

enum PuzzleState { playing, solved, revealed }

enum PuzzleFeedback { none, correct, wrong }

/// A puzzle attempt. Immutable; every action returns a new session.
final class PuzzleSession {
  const PuzzleSession._({
    required this.puzzle,
    required this.game,
    required this.index,
    required this.state,
    this.feedback = PuzzleFeedback.none,
    this.mistakes = 0,
    this.hintsUsed = 0,
    this.hintShown = false,
    this.pendingReply,
    this.offScript = false,
  });

  factory PuzzleSession.start(Puzzle puzzle) => PuzzleSession._(
    puzzle: puzzle,
    game: ChessGame.fromFen(puzzle.fen),
    index: 0,
    state: PuzzleState.playing,
  );

  final Puzzle puzzle;
  final ChessGame game;

  /// Index into [Puzzle.moves] of the player's next expected move.
  final int index;
  final PuzzleState state;
  final PuzzleFeedback feedback;
  final int mistakes;
  final int hintsUsed;
  final bool hintShown;

  /// Opponent reply waiting to be played.
  final String? pendingReply;

  /// The player found an alternative mating line; the script no longer
  /// applies and any mating continuation is accepted.
  final bool offScript;

  /// The player's colour (the side to move at the start).
  Side get playerSide => ChessGame.fromFen(puzzle.fen).turn;

  bool get isOver => state != PuzzleState.playing;

  /// Solved on the first try without hints — what counts for rating.
  bool get cleanSolve =>
      state == PuzzleState.solved && mistakes == 0 && hintsUsed == 0;

  bool get canMove =>
      state == PuzzleState.playing &&
      pendingReply == null &&
      game.turn == playerSide;

  /// Player moves still to find (for mate puzzles: mate within this many).
  int get movesLeft => (puzzle.moves.length - index + 1) ~/ 2;

  String? get expectedMove =>
      !offScript && index < puzzle.moves.length ? puzzle.moves[index] : null;

  /// Square of the piece the hint points at.
  Square? get hintSquare {
    final m = expectedMove;
    return m == null ? null : Square.fromName(m.substring(0, 2));
  }

  (Square, Square)? get solutionArrow {
    final m = expectedMove;
    if (m == null) return null;
    return (
      Square.fromName(m.substring(0, 2)),
      Square.fromName(m.substring(2, 4)),
    );
  }

  PuzzleSession _copy({
    ChessGame? game,
    int? index,
    PuzzleState? state,
    PuzzleFeedback? feedback,
    int? mistakes,
    int? hintsUsed,
    bool? hintShown,
    String? Function()? pendingReply,
    bool? offScript,
  }) => PuzzleSession._(
    puzzle: puzzle,
    game: game ?? this.game,
    index: index ?? this.index,
    state: state ?? this.state,
    feedback: feedback ?? this.feedback,
    mistakes: mistakes ?? this.mistakes,
    hintsUsed: hintsUsed ?? this.hintsUsed,
    hintShown: hintShown ?? this.hintShown,
    pendingReply: pendingReply != null ? pendingReply() : this.pendingReply,
    offScript: offScript ?? this.offScript,
  );

  /// The player plays [from]→[to]. Illegal moves are ignored; wrong moves are
  /// not played (the player may try again).
  PuzzleSession tryMove(Square from, Square to, {Role? promotion}) {
    if (!canMove) return this;
    final next = game.play(from, to, promotion: promotion);
    if (next == null) return this;
    final uci = next.lastMove!.uci;
    final mateIn = puzzle.mateIn;

    final scripted = uci == expectedMove;
    final mates = next.position.isCheckmate;
    // For mate puzzles, any move that keeps a forced mate within the moves
    // left is also correct.
    final altMate =
        !scripted &&
        !mates &&
        mateIn != null &&
        movesLeft > 1 &&
        MateSolver.defenderLoses(next.position, movesLeft - 1);

    // Checkmate always solves a puzzle (the lichess convention).
    if (!scripted && !mates && !altMate) {
      return _copy(feedback: PuzzleFeedback.wrong, mistakes: mistakes + 1);
    }

    final finished = mates || (scripted && index + 1 >= puzzle.moves.length);
    if (finished) {
      return _copy(
        game: next,
        state: PuzzleState.solved,
        feedback: PuzzleFeedback.correct,
        hintShown: false,
      );
    }

    final reply = scripted && !offScript
        ? puzzle.moves[index + 1]
        : _bestDefence(next.position, movesLeft - 1);
    return _copy(
      game: next,
      feedback: PuzzleFeedback.correct,
      hintShown: false,
      offScript: offScript || !scripted,
      pendingReply: () => reply,
    );
  }

  /// Off-script defence: prefer a reply that is legal and avoids immediate
  /// mate, so the player still has to find the finish.
  static String _bestDefence(Position p, int movesLeft) {
    String uci(NormalMove m) =>
        '${m.from.name}${m.to.name}${m.promotion?.letter ?? ''}';
    final replies = MateSolver.moves(p).toList();
    for (final r in replies) {
      final after = p.playUnchecked(r);
      if (!MateSolver.canMate(after, 1)) return _kingDest(p, r, uci(r));
    }
    return _kingDest(p, replies.first, uci(replies.first));
  }

  /// Converts king-takes-rook castling into the king's destination.
  static String _kingDest(Position p, NormalMove m, String uci) {
    final piece = p.board.pieceAt(m.from);
    final target = p.board.pieceAt(m.to);
    if (piece?.role == Role.king && target?.color == piece?.color) {
      final file = m.to.file > m.from.file ? File.g : File.c;
      return '${m.from.name}${Square.fromCoords(file, m.from.rank).name}';
    }
    return uci;
  }

  /// Plays the queued opponent reply.
  PuzzleSession applyReply() {
    final reply = pendingReply;
    if (reply == null) return this;
    final next = game.playUci(reply);
    if (next == null) throw StateError('Illegal reply $reply in ${puzzle.id}');
    return _copy(
      game: next,
      index: index + 2,
      pendingReply: () => null,
      feedback: PuzzleFeedback.none,
    );
  }

  /// Highlights the piece to move (once per move; counts as assisted).
  PuzzleSession revealHint() {
    if (!canMove || hintShown || expectedMove == null) return this;
    return _copy(hintShown: true, hintsUsed: hintsUsed + 1);
  }

  /// Gives up: plays out the rest of the scripted solution.
  PuzzleSession revealSolution() {
    if (isOver) return this;
    if (pendingReply != null) return applyReply().revealSolution();
    var g = game;
    if (!offScript) {
      for (var i = index; i < puzzle.moves.length; i++) {
        g = g.playUci(puzzle.moves[i]) ?? g;
      }
    }
    return _copy(
      game: g,
      state: PuzzleState.revealed,
      pendingReply: () => null,
      feedback: PuzzleFeedback.none,
    );
  }
}
