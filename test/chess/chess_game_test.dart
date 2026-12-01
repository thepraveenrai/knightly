import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';

Square sq(String name) => Square.fromName(name);

void main() {
  group('starting position', () {
    final game = ChessGame.standard();

    test('white to move with 20 legal moves', () {
      expect(game.turn, Side.white);
      final total = game.legalMoves.values.fold<int>(
        0,
        (n, dests) => n + dests.length,
      );
      expect(total, 20);
      expect(game.status, GameStatus.ongoing);
    });

    test('knight on g1 can reach f3 and h3 only', () {
      expect(game.legalDestinationsFrom(sq('g1')), {sq('f3'), sq('h3')});
    });

    test('illegal moves are rejected', () {
      expect(game.play(sq('e2'), sq('e5')), isNull);
      expect(game.play(sq('e7'), sq('e5')), isNull, reason: 'not black turn');
      expect(game.play(sq('d1'), sq('d4')), isNull, reason: 'blocked queen');
    });
  });

  group('playing and undoing', () {
    test('records SAN, turn and last move', () {
      final g = ChessGame.standard().play(sq('e2'), sq('e4'))!;
      expect(g.lastMove!.san, 'e4');
      expect(g.turn, Side.black);
      expect(g.lastMove!.from, sq('e2'));
      expect(g.lastMove!.to, sq('e4'));
    });

    test('undo restores the previous position', () {
      final start = ChessGame.standard();
      final g = start.playSanLine(['e4', 'e5', 'Nf3']).undo();
      expect(g.moves.map((m) => m.san), ['e4', 'e5']);
      expect(g.turn, Side.white);
      expect(start.undo(), same(start));
    });

    test('captures are tracked with material balance', () {
      final g = ChessGame.standard().playSanLine(['e4', 'd5', 'exd5']);
      expect(g.lastMove!.isCapture, isTrue);
      expect(g.capturedBy(Side.white).single.role, Role.pawn);
      expect(g.materialBalance, 1);
    });

    test('sanLine numbers moves', () {
      final g = ChessGame.standard().playSanLine(['e4', 'e5', 'Nf3']);
      expect(g.sanLine, '1. e4 e5 2. Nf3');
    });
  });

  group('castling', () {
    const fen = 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1';

    test('king shows g1 and c1 as destinations, not rook squares', () {
      final dests = ChessGame.fromFen(fen).legalDestinationsFrom(sq('e1'));
      expect(dests, containsAll([sq('g1'), sq('c1'), sq('f1'), sq('d1')]));
      expect(dests, isNot(contains(sq('h1'))));
      expect(dests, isNot(contains(sq('a1'))));
    });

    test('kingside castling moves king and rook', () {
      final g = ChessGame.fromFen(fen).play(sq('e1'), sq('g1'))!;
      expect(g.lastMove!.san, 'O-O');
      expect(g.lastMove!.castling, CastlingSide.king);
      expect(g.lastMove!.to, sq('g1'));
      expect(g.pieceAt(sq('g1'))?.role, Role.king);
      expect(g.pieceAt(sq('f1'))?.role, Role.rook);
      expect(g.pieceAt(sq('h1')), isNull);
    });

    test('queenside castling via SAN', () {
      final g = ChessGame.fromFen(fen).playSan('O-O-O')!;
      expect(g.lastMove!.castling, CastlingSide.queen);
      expect(g.pieceAt(sq('c1'))?.role, Role.king);
      expect(g.pieceAt(sq('d1'))?.role, Role.rook);
    });

    test('cannot castle through check', () {
      // Black rook on f8 attacks f1.
      final g = ChessGame.fromFen('4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      expect(g.isLegal(sq('e1'), sq('g1')), isFalse);
      expect(g.isLegal(sq('e1'), sq('c1')), isTrue);
    });

    test('castling rights are lost after the king moves', () {
      final g = ChessGame.fromFen(fen).playSanLine(['Kd1', 'a6', 'Ke1', 'a5']);
      expect(g.isLegal(sq('e1'), sq('g1')), isFalse);
    });
  });

  group('en passant', () {
    test('is legal right after the double step and removes the pawn', () {
      final g = ChessGame.standard().playSanLine(['e4', 'a6', 'e5', 'd5']);
      expect(g.isLegal(sq('e5'), sq('d6')), isTrue);
      final after = g.play(sq('e5'), sq('d6'))!;
      expect(after.lastMove!.isEnPassant, isTrue);
      expect(after.lastMove!.captured?.role, Role.pawn);
      expect(after.pieceAt(sq('d5')), isNull);
      expect(after.lastMove!.san, 'exd6');
    });

    test('expires if not taken immediately', () {
      final g = ChessGame.standard().playSanLine([
        'e4',
        'a6',
        'e5',
        'd5',
        'h3',
        'h6',
      ]);
      expect(g.isLegal(sq('e5'), sq('d6')), isFalse);
    });
  });

  group('promotion', () {
    const fen = '8/P6k/8/8/8/8/8/K7 w - - 0 1';

    test('is detected and defaults to a queen', () {
      final g = ChessGame.fromFen(fen);
      expect(g.isPromotion(sq('a7'), sq('a8')), isTrue);
      final after = g.play(sq('a7'), sq('a8'))!;
      expect(after.pieceAt(sq('a8'))?.role, Role.queen);
      expect(after.lastMove!.san, 'a8=Q');
    });

    test('underpromotion to a knight', () {
      final after = ChessGame.fromFen(fen)
          .play(sq('a7'), sq('a8'), promotion: Role.knight)!;
      expect(after.pieceAt(sq('a8'))?.role, Role.knight);
      expect(after.lastMove!.promotion, Role.knight);
    });

    test('cannot promote to a king', () {
      expect(
        ChessGame.fromFen(fen).play(sq('a7'), sq('a8'), promotion: Role.king),
        isNull,
      );
    });
  });

  group('game end', () {
    test("fool's mate is checkmate for black", () {
      final g = ChessGame.standard().playSanLine(['f3', 'e5', 'g4', 'Qh4#']);
      expect(g.status.reason, GameEndReason.checkmate);
      expect(g.status.winner, Side.black);
      expect(g.status.result, '0-1');
      expect(g.lastMove!.san, 'Qh4#');
      expect(g.legalMoves, isEmpty);
    });

    test('check highlights the king in check', () {
      final g = ChessGame.standard().playSanLine(['e4', 'f6', 'Qh5+']);
      expect(g.isCheck, isTrue);
      expect(g.checkedKingSquare, sq('e8'));
      expect(g.status.isOngoing, isTrue);
    });

    test('stalemate is a draw', () {
      final g = ChessGame.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1');
      expect(g.status.reason, GameEndReason.stalemate);
      expect(g.status.isDraw, isTrue);
    });

    test('insufficient material is a draw', () {
      final g = ChessGame.fromFen('8/8/4k3/8/8/3NK3/8/8 w - - 0 1');
      expect(g.status.reason, GameEndReason.insufficientMaterial);
    });

    test('threefold repetition is a draw', () {
      final g = ChessGame.standard().playSanLine([
        'Nf3',
        'Nf6',
        'Ng1',
        'Ng8',
        'Nf3',
        'Nf6',
        'Ng1',
        'Ng8',
      ]);
      expect(g.status.reason, GameEndReason.threefoldRepetition);
    });

    test('fifty-move rule is a draw', () {
      final g = ChessGame.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 99 80')
          .playSan('Ra2')!;
      expect(g.status.reason, GameEndReason.fiftyMoveRule);
    });

    test('resignation ends the game and undo revives it', () {
      final g = ChessGame.standard().playSan('e4')!.resign(Side.black);
      expect(g.status.reason, GameEndReason.resignation);
      expect(g.status.winner, Side.white);
      expect(g.play(sq('e7'), sq('e5')), isNull);
      expect(g.undo().status.isOngoing, isTrue);
      expect(g.undo().moves, hasLength(1));
    });

    test('rejects malformed FEN', () {
      expect(() => ChessGame.fromFen('not a fen'), throwsFormatException);
    });
  });
}
