import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/data/game_repository.dart';
import 'package:knightly/data/providers.dart';
import 'package:knightly/data/saved_game.dart';
import 'package:knightly/features/game/game_controller.dart';
import 'package:sembast/sembast_memory.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.fromName(name);

/// Lets queued microtasks and async engine replies run.
Future<void> settle() => pumpEventQueue();

void main() {
  late FakeEngine engine;
  late GameRepository repo;
  late ProviderContainer container;

  ProviderContainer makeContainer() {
    final c = ProviderContainer(
      overrides: testOverrides(engine: engine, repository: repo),
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    engine = FakeEngine();
    repo = SembastGameRepository(
      newDatabaseFactoryMemory().openDatabase('t.db'),
    );
    container = makeContainer();
  });

  (GameController, GameViewState Function()) open(GameSetup setup) {
    final provider = gameControllerProvider(setup);
    container.listen(provider, (_, _) {});
    return (container.read(provider.notifier), () => container.read(provider));
  }

  group('Pass & Play', () {
    late GameController c;
    late GameViewState Function() state;

    setUp(() => (c, state) = open(const GameSetup.local()));

    test('tap selects own piece and shows its legal targets', () {
      c.tapSquare(sq('e2'));
      expect(state().selected, sq('e2'));
      expect(state().legalTargets, {sq('e3'), sq('e4')});
    });

    test('tapping an opponent piece or empty square does not select', () {
      c
        ..tapSquare(sq('e7'))
        ..tapSquare(sq('e4'));
      expect(state().selected, isNull);
    });

    test('tap a piece then a legal target plays the move', () {
      c
        ..tapSquare(sq('g1'))
        ..tapSquare(sq('f3'));
      expect(state().game.lastMove!.san, 'Nf3');
      expect(state().game.turn, Side.black);
    });

    test('tapping again deselects; another own piece switches', () {
      c
        ..tapSquare(sq('e2'))
        ..tapSquare(sq('e2'));
      expect(state().selected, isNull);
      c
        ..tapSquare(sq('e2'))
        ..tapSquare(sq('d2'));
      expect(state().selected, sq('d2'));
    });

    test('illegal drop is ignored and clears selection', () {
      c
        ..select(sq('e2'))
        ..dropPiece(sq('e2'), sq('e5'));
      expect(state().game.moves, isEmpty);
      expect(state().selected, isNull);
    });

    test('undo, flip, auto-rotate and restart', () {
      c
        ..dropPiece(sq('e2'), sq('e4'))
        ..undo();
      expect(state().game.moves, isEmpty);

      c.flipBoard();
      expect(state().orientation, Side.black);

      c.setAutoRotate(true);
      expect(state().orientation, Side.white);
      c.dropPiece(sq('e2'), sq('e4'));
      expect(state().orientation, Side.black);

      c.restart();
      expect(state().game.moves, isEmpty);
      expect(state().autoRotate, isTrue);
    });

    test('no moves accepted after checkmate', () {
      for (final (f, t) in [
        ('f2', 'f3'),
        ('e7', 'e5'),
        ('g2', 'g4'),
        ('d8', 'h4'),
      ]) {
        c.dropPiece(sq(f), sq(t));
      }
      expect(state().game.status.reason, GameEndReason.checkmate);
      c.tapSquare(sq('a2'));
      expect(state().selected, isNull);
    });

    test('resign ends the game for the side to move; undo revives it', () {
      c
        ..dropPiece(sq('e2'), sq('e4'))
        ..resign();
      expect(state().game.status.winner, Side.white);
      c.undo();
      expect(state().game.status.isOngoing, isTrue);
    });

    test('hint shows best move with an explanation', () async {
      engine.scripted.add('g1f3');
      await c.requestHint();
      final hint = state().hint!;
      expect(hint.san, 'Nf3');
      expect(hint.from, sq('g1'));
      expect(hint.explanation, isNotEmpty);
      // Playing a move clears the hint.
      c.dropPiece(sq('e2'), sq('e4'));
      expect(state().hint, isNull);
    });

    test('engine failure on hint shows an error instead of crashing', () async {
      engine.failing = true;
      await c.requestHint();
      expect(state().hint, isNull);
      expect(state().engineError, isNotNull);
    });

    test('promotion waits for a piece choice; cancel keeps the board', () {
      // Walk a pawn to the 7th rank quickly using a custom position: reuse
      // the domain directly through dropPiece on a FEN game is not possible,
      // so verify via the resume path.
      final saved = SavedGame.fromGame(
        id: 'promo',
        mode: GameMode.local,
        game: ChessGame.fromFen('8/P6k/8/8/8/8/8/K7 w - - 0 1'),
        createdAt: DateTime(2026),
      );
      final (pc, ps) = open(GameSetup.local(resume: saved));
      pc.dropPiece(sq('a7'), sq('a8'));
      expect(ps().pendingPromotion, (from: sq('a7'), to: sq('a8')));
      pc.cancelPromotion();
      expect(ps().game.moves, isEmpty);
      pc
        ..dropPiece(sq('a7'), sq('a8'))
        ..completePromotion(Role.knight);
      expect(ps().game.pieceAt(sq('a8'))?.role, Role.knight);
    });
  });

  group('vs Computer', () {
    test('bot replies after the player moves', () async {
      engine.scripted.add('e7e5');
      final (c, state) = open(
        const GameSetup.computer(botId: 'duchess', playerSide: Side.white),
      );
      await settle();
      expect(engine.newGames, 1);
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      expect(state().game.moves.map((m) => m.san), ['e4', 'e5']);
      expect(state().game.turn, Side.white);
      expect(state().isThinking, isFalse);
      // The request carries the full move history.
      expect(engine.requests.last.uciMoves, ['e2e4']);
    });

    test('bot moves first when the player is Black', () async {
      engine.scripted.add('d2d4');
      final (_, state) = open(
        const GameSetup.computer(botId: 'duchess', playerSide: Side.black),
      );
      expect(state().orientation, Side.black);
      await settle();
      expect(state().game.lastMove!.san, 'd4');
      expect(engine.requests.single.strength, isA<EloStrength>());
    });

    test('player cannot move while the bot is thinking', () async {
      engine.hold = true;
      final (c, state) = open(
        const GameSetup.computer(botId: 'pip', playerSide: Side.white),
      );
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      expect(state().isThinking, isTrue);
      expect(c.canPlayerMove, isFalse);
      c.tapSquare(sq('d2'));
      expect(state().selected, isNull);
      engine.release();
      await settle();
      expect(state().isThinking, isFalse);
      expect(state().game.moves, hasLength(2));
    });

    test(
      'takeback rewinds to the player and discards a pending reply',
      () async {
        final (c, state) = open(
          const GameSetup.computer(botId: 'pip', playerSide: Side.white),
        );
        c.dropPiece(sq('e2'), sq('e4'));
        await settle();
        expect(state().game.moves, hasLength(2));
        c.undo();
        expect(state().game.moves, isEmpty);
        expect(state().game.turn, Side.white);

        engine.hold = true;
        c.dropPiece(sq('d2'), sq('d4'));
        await settle();
        c.undo();
        engine.release();
        await settle();
        expect(state().game.moves, isEmpty, reason: 'stale reply ignored');
        expect(engine.stops, greaterThan(0));
      },
    );

    test('cannot take back the bot opening move as Black', () async {
      final (c, _) = open(
        const GameSetup.computer(botId: 'pip', playerSide: Side.black),
      );
      await settle();
      expect(c.canUndo, isFalse);
    });

    test('resign awards the bot the win', () async {
      final (c, state) = open(
        const GameSetup.computer(botId: 'pip', playerSide: Side.white),
      );
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      c.resign();
      expect(state().game.status.winner, Side.black);
    });

    test('engine failure surfaces an error with retry', () async {
      engine.failing = true;
      final (c, state) = open(
        const GameSetup.computer(botId: 'pip', playerSide: Side.white),
      );
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      expect(state().engineError, isNotNull);
      engine.failing = false;
      c.retryBot();
      await settle();
      expect(state().game.moves, hasLength(2));
      expect(state().engineError, isNull);
    });
  });

  group('persistence', () {
    test('games autosave and resume exactly', () async {
      final (c, _) = open(
        const GameSetup.computer(botId: 'ada', playerSide: Side.white),
      );
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      await settle();

      final saved = await repo.latestOngoing();
      expect(saved, isNotNull);
      expect(saved!.botId, 'ada');
      expect(saved.uciMoves, hasLength(2));

      final (_, resumed) = open(GameSetup.resume(saved));
      await settle();
      expect(resumed().game.fen, saved.toGame().fen);
    });

    test('finished games record the result and update stats', () async {
      final (c, _) = open(const GameSetup.local());
      for (final (f, t) in [
        ('f2', 'f3'),
        ('e7', 'e5'),
        ('g2', 'g4'),
        ('d8', 'h4'),
      ]) {
        c.dropPiece(sq(f), sq(t));
      }
      await settle();
      final all = await repo.all();
      expect(all.single.result, '0-1');
      expect(all.single.endReason, GameEndReason.checkmate);
      expect(await repo.latestOngoing(), isNull);

      container.listen(savedGamesProvider, (_, _) {});
      await settle();
      expect(container.read(playerStatsProvider).games, 1);
    });

    test(
      'mid-game saves are quiet; start, finish and leaving notify',
      () async {
        var events = 0;
        final sub = repo.changes.listen((_) => events++);
        addTearDown(sub.cancel);
        final (c, _) = open(const GameSetup.local());
        for (final (f, t) in [('e2', 'e4'), ('e7', 'e5'), ('g1', 'f3')]) {
          c.dropPiece(sq(f), sq(t));
          await settle();
        }
        expect(events, 1, reason: 'only the first save announces the game');
        expect(
          (await repo.latestOngoing())!.uciMoves,
          hasLength(3),
          reason: 'every move is still saved',
        );

        container.dispose(); // leaving the game screen
        await settle();
        expect(events, 2);
      },
    );

    test('restarting an unfinished game discards it', () async {
      final (c, _) = open(const GameSetup.local());
      c.dropPiece(sq('e2'), sq('e4'));
      await settle();
      expect(await repo.all(), hasLength(1));
      c.restart();
      await settle();
      expect(await repo.all(), isEmpty);
    });

    test('SavedGame JSON round-trips including resignation', () {
      final game = ChessGame.standard()
          .playSanLine(['e4', 'e5'])
          .resign(Side.black);
      final saved = SavedGame.fromGame(
        id: 'x',
        mode: GameMode.computer,
        game: game,
        createdAt: DateTime(2026, 12, 1),
        botId: 'pip',
        playerSide: Side.black,
      );
      final back = SavedGame.fromJson('x', saved.toJson());
      expect(back.result, '1-0');
      expect(back.playerWon, isFalse);
      expect(back.resignedBy, Side.black);
      expect(back.toGame().status.reason, GameEndReason.resignation);
      expect(PlayerStats.from([back]).losses, 1);
    });
  });
}
