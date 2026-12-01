import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/features/game/game_controller.dart';

Square sq(String name) => Square.fromName(name);

void main() {
  late ProviderContainer container;
  late GameController controller;
  GameViewState state() => container.read(localGameProvider);

  setUp(() {
    container = ProviderContainer();
    // Keep the autoDispose provider alive for the duration of the test.
    container.listen(localGameProvider, (_, _) {});
    controller = container.read(localGameProvider.notifier);
  });

  tearDown(() => container.dispose());

  test('tap selects own piece and shows its legal targets', () {
    controller.tapSquare(sq('e2'));
    expect(state().selected, sq('e2'));
    expect(state().legalTargets, {sq('e3'), sq('e4')});
  });

  test('tapping an opponent piece or empty square does not select', () {
    controller.tapSquare(sq('e7'));
    expect(state().selected, isNull);
    controller.tapSquare(sq('e4'));
    expect(state().selected, isNull);
  });

  test('tap a piece then a legal target plays the move', () {
    controller
      ..tapSquare(sq('g1'))
      ..tapSquare(sq('f3'));
    expect(state().game.lastMove!.san, 'Nf3');
    expect(state().selected, isNull);
    expect(state().game.turn, Side.black);
  });

  test('tapping the selected piece again deselects it', () {
    controller
      ..tapSquare(sq('e2'))
      ..tapSquare(sq('e2'));
    expect(state().selected, isNull);
  });

  test('tapping another own piece switches selection', () {
    controller
      ..tapSquare(sq('e2'))
      ..tapSquare(sq('d2'));
    expect(state().selected, sq('d2'));
  });

  test('illegal drop is ignored and clears selection', () {
    controller
      ..select(sq('e2'))
      ..dropPiece(sq('e2'), sq('e5'));
    expect(state().game.moves, isEmpty);
    expect(state().selected, isNull);
  });

  test('promotion waits for a piece choice', () {
    container.dispose();
    container = ProviderContainer(
      overrides: [localGameProvider.overrideWith(_PromotionFixture.new)],
    );
    container.listen(localGameProvider, (_, _) {});
    controller = container.read(localGameProvider.notifier);

    controller.dropPiece(sq('a7'), sq('a8'));
    expect(state().pendingPromotion, (from: sq('a7'), to: sq('a8')));
    expect(state().game.moves, isEmpty);

    controller.completePromotion(Role.knight);
    expect(state().pendingPromotion, isNull);
    expect(state().game.pieceAt(sq('a8'))?.role, Role.knight);
  });

  test('cancelled promotion leaves the board unchanged', () {
    container.dispose();
    container = ProviderContainer(
      overrides: [localGameProvider.overrideWith(_PromotionFixture.new)],
    );
    container.listen(localGameProvider, (_, _) {});
    controller = container.read(localGameProvider.notifier);

    controller
      ..dropPiece(sq('a7'), sq('a8'))
      ..cancelPromotion();
    expect(state().pendingPromotion, isNull);
    expect(state().game.moves, isEmpty);
  });

  test('undo, flip, auto-rotate and restart', () {
    controller.dropPiece(sq('e2'), sq('e4'));
    controller.undo();
    expect(state().game.moves, isEmpty);

    controller.flipBoard();
    expect(state().orientation, Side.black);

    controller.setAutoRotate(true);
    expect(state().orientation, Side.white, reason: 'white to move');
    controller.dropPiece(sq('e2'), sq('e4'));
    expect(state().orientation, Side.black);

    controller.restart();
    expect(state().game.moves, isEmpty);
    expect(state().autoRotate, isTrue, reason: 'preference survives restart');
  });

  test('no moves accepted after the game ends', () {
    for (final (from, to) in [
      ('f2', 'f3'),
      ('e7', 'e5'),
      ('g2', 'g4'),
      ('d8', 'h4'),
    ]) {
      controller.dropPiece(sq(from), sq(to));
    }
    expect(state().game.status.reason, GameEndReason.checkmate);
    controller.tapSquare(sq('a2'));
    expect(state().selected, isNull);
  });

  test('resign ends the game for the side to move', () {
    controller
      ..dropPiece(sq('e2'), sq('e4'))
      ..resign();
    expect(state().game.status.winner, Side.white);
    controller.undo();
    expect(state().game.status.isOngoing, isTrue);
  });
}

class _PromotionFixture extends GameController {
  @override
  GameViewState build() =>
      GameViewState(game: ChessGame.fromFen('8/P6k/8/8/8/8/8/K7 w - - 0 1'));
}
