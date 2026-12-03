import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chess/chess.dart';

/// A scripted UCI engine: answers `isready`, and for each `go` replies with
/// the info lines and bestmove queued in [replies].
class ScriptedTransport implements UciTransport {
  final sent = <String>[];
  final replies = <List<String>>[];
  final _out = StreamController<String>.broadcast();
  bool closed = false;

  @override
  Stream<String> get output => _out.stream;

  @override
  void send(String command) {
    if (broken) throw StateError('Stockfish is not ready');
    sent.add(command);
    if (command == 'isready') scheduleMicrotask(() => _out.add('readyok'));
    if (command.startsWith('go') && replies.isNotEmpty) {
      final lines = replies.removeAt(0);
      scheduleMicrotask(() => lines.forEach(_out.add));
    }
    if (command == 'stop') {
      scheduleMicrotask(() => _out.add('bestmove e2e4'));
    }
  }

  /// When set, every write fails (an engine that has died natively).
  bool broken = false;

  /// Completes the close; lets tests hold a shutdown open.
  Completer<void>? closeGate;

  @override
  Future<void> close() async {
    await closeGate?.future;
    closed = true;
  }

  /// Simulates the engine process exiting.
  Future<void> die() => _out.close();
}

void main() {
  group('UciParser', () {
    test('parses multipv cp score from the side to move', () {
      final l = UciParser.parseInfo(
        'info depth 12 seldepth 18 multipv 2 score cp 35 nodes 1000 nps 1 '
        'time 3 pv g1f3 d7d5 d2d4',
        Side.black,
      )!;
      expect(l.depth, 12);
      expect(l.multiPv, 2);
      expect(l.evaluation, const Eval.cp(-35), reason: 'White POV');
      expect(l.pv, ['g1f3', 'd7d5', 'd2d4']);
    });

    test('parses mate scores', () {
      final l = UciParser.parseInfo(
        'info depth 5 score mate 2 pv d1h5 g7g6',
        Side.white,
      )!;
      expect(l.evaluation.mate, 2);
      expect(l.evaluation.display, 'M2');
    });

    test('ignores bounds, strings and lines without pv', () {
      expect(
        UciParser.parseInfo(
          'info depth 9 score cp 10 lowerbound pv e2e4',
          Side.white,
        ),
        isNull,
      );
      expect(
        UciParser.parseInfo('info string NNUE enabled', Side.white),
        isNull,
      );
      expect(
        UciParser.parseInfo('info depth 3 currmove e2e4', Side.white),
        isNull,
      );
    });

    test('parses bestmove', () {
      expect(UciParser.parseBestMove('bestmove e7e8q ponder a1a2'), 'e7e8q');
      expect(UciParser.parseBestMove('bestmove (none)'), '');
      expect(UciParser.parseBestMove('info depth 1'), isNull);
    });
  });

  group('Eval', () {
    test('display and ordering', () {
      expect(const Eval.cp(140).display, '+1.4');
      expect(const Eval.cp(-30).display, '-0.3');
      expect(const Eval.mate(-3).display, '-M3');
      expect(const Eval.mate(1).score > const Eval.mate(5).score, isTrue);
      expect(const Eval.mate(9).score > const Eval.cp(2000).score, isTrue);
      expect(const Eval.cp(50).scoreFor(Side.black), -50);
    });
  });

  group('UciEngine', () {
    late ScriptedTransport transport;
    late UciEngine engine;

    setUp(() {
      transport = ScriptedTransport();
      engine = UciEngine(() async => transport);
    });

    test(
      'sends position with move history and collects multipv lines',
      () async {
        transport.replies.add([
          'info depth 4 multipv 1 score cp 20 pv e7e5 g1f3',
          'info depth 4 multipv 2 score cp 10 pv c7c5',
          'bestmove e7e5 ponder g1f3',
        ]);
        final result = await engine.search(
          EngineRequest(
            startFen: ChessGame.standard().startFen,
            uciMoves: const ['e2e4'],
            limit: const DepthLimit(4),
            multiPv: 2,
          ),
        );
        expect(result.bestMove, 'e7e5');
        expect(result.lines.map((l) => l.move), ['e7e5', 'c7c5']);
        // Black to move: engine's +20 for Black is -20 from White's view.
        expect(result.evaluation, const Eval.cp(-20));
        expect(
          transport.sent,
          containsAllInOrder([
            'setoption name MultiPV value 2',
            'isready',
            'position fen ${ChessGame.standard().startFen} moves e2e4',
            'go depth 4',
          ]),
        );
      },
    );

    test('applies Elo limiter only when it changes', () async {
      transport.replies
        ..add(['bestmove e2e4'])
        ..add(['bestmove d2d4']);
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const MoveTimeLimit(Duration(milliseconds: 100)),
        strength: const EloStrength(1600),
      );
      await engine.search(req);
      await engine.search(req);
      expect(
        transport.sent.where((c) => c.contains('UCI_Elo value 1600')),
        hasLength(1),
      );
      expect(transport.sent, contains('go movetime 100'));
    });

    test('serialises concurrent searches', () async {
      transport.replies
        ..add(['bestmove e2e4'])
        ..add(['bestmove g1f3']);
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const DepthLimit(1),
      );
      final results = await Future.wait([
        engine.search(req),
        engine.search(req),
      ]);
      expect(results.map((r) => r.bestMove), ['e2e4', 'g1f3']);
    });

    test('a failed start is retried on the next request', () async {
      var attempts = 0;
      final t = ScriptedTransport()..replies.add(['bestmove e2e4']);
      final e = UciEngine(() async {
        attempts++;
        if (attempts == 1) throw StateError('no engine');
        return t;
      });
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const DepthLimit(1),
      );
      await expectLater(
        e.search(req),
        throwsA(isA<EngineUnavailableException>()),
      );
      expect((await e.search(req)).bestMove, 'e2e4');
      expect(attempts, 2);
    });

    test('engine dying mid-search fails it, then reconnects', () async {
      final first = ScriptedTransport();
      final second = ScriptedTransport()..replies.add(['bestmove d2d4']);
      var n = 0;
      final e = UciEngine(() async => ++n == 1 ? first : second);
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const DepthLimit(1),
      );
      final pending = e.search(req); // no scripted reply: stays pending
      await pumpEventQueue();
      await first.die();
      await expectLater(pending, throwsA(isA<EngineUnavailableException>()));
      expect((await e.search(req)).bestMove, 'd2d4');
      expect(n, 2);
    });

    test('an engine that rejects writes is replaced, not reused', () async {
      final first = ScriptedTransport();
      final second = ScriptedTransport()..replies.add(['bestmove g1f3']);
      var n = 0;
      final e = UciEngine(() async => ++n == 1 ? first : second);
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const DepthLimit(1),
      );
      await e.newGame();
      first.broken = true;
      await expectLater(
        e.search(req),
        throwsA(isA<EngineUnavailableException>()),
      );
      expect((await e.search(req)).bestMove, 'g1f3');
      expect(n, 2);
    });

    test('a new engine starts only after the old one has closed', () async {
      final first = ScriptedTransport()..closeGate = Completer();
      final second = ScriptedTransport()..replies.add(['bestmove e2e4']);
      var n = 0;
      final e = UciEngine(() async {
        n++;
        if (n == 2) expect(first.closed, isTrue);
        return n == 1 ? first : second;
      });
      final req = EngineRequest(
        startFen: ChessGame.standard().startFen,
        limit: const DepthLimit(1),
      );
      await e.newGame();
      await first.die();
      final next = e.search(req);
      await pumpEventQueue();
      expect(n, 1, reason: 'waits for the old engine to shut down');
      first.closeGate!.complete();
      expect((await next).bestMove, 'e2e4');
      expect(n, 2);
    });

    test('bestmove (none) yields null', () async {
      transport.replies.add(['bestmove (none)']);
      final r = await engine.search(
        EngineRequest(
          startFen: '7k/5Q2/6K1/8/8/8/8/8 b - - 0 1',
          limit: const DepthLimit(1),
        ),
      );
      expect(r.bestMove, isNull);
    });

    test('dispose closes the transport and fails later searches', () async {
      transport.replies.add(['bestmove e2e4']);
      await engine.newGame();
      expect(transport.sent, contains('ucinewgame'));
      await engine.dispose();
      expect(transport.closed, isTrue);
      expect(
        engine.search(
          EngineRequest(
            startFen: ChessGame.standard().startFen,
            limit: const DepthLimit(1),
          ),
        ),
        throwsA(isA<EngineUnavailableException>()),
      );
    });
  });

  group('MoveSelector', () {
    EngineResult resultWith(List<(String, int)> moves) => EngineResult(
      bestMove: moves.first.$1,
      lines: [
        for (var i = 0; i < moves.length; i++)
          EngineLine(
            multiPv: i + 1,
            depth: 2,
            evaluation: Eval.cp(moves[i].$2),
            pv: [moves[i].$1],
          ),
      ],
    );

    test('Elo bots play the engine move', () {
      final m = MoveSelector().choose(
        style: const EloStyle(elo: 2000, thinkTime: Duration.zero),
        result: resultWith([('e2e4', 30)]),
        sideToMove: Side.white,
        legalUciMoves: const ['e2e4', 'd2d4'],
      );
      expect(m, 'e2e4');
    });

    test('humanized bots prefer better moves but vary', () {
      final selector = MoveSelector(math.Random(7));
      const style = HumanizedStyle(
        depth: 1,
        candidates: 3,
        temperature: 100,
        blunderChance: 0,
      );
      final counts = <String, int>{};
      for (var i = 0; i < 2000; i++) {
        final m = selector.choose(
          style: style,
          result: resultWith([('a', 100), ('b', 0), ('c', -500)]),
          sideToMove: Side.white,
          legalUciMoves: const ['a', 'b', 'c'],
        )!;
        counts[m] = (counts[m] ?? 0) + 1;
      }
      expect(counts['a']! > counts['b']!, isTrue);
      expect(counts['b']! > 0, isTrue, reason: 'sometimes plays 2nd best');
      expect(counts['c'] ?? 0, lessThan(20), reason: 'rarely a blunder');
    });

    test('evaluations are read from the bot side', () {
      final selector = MoveSelector(math.Random(1));
      const style = HumanizedStyle(
        depth: 1,
        candidates: 2,
        temperature: 1,
        blunderChance: 0,
      );
      // White-POV: 'x' is -300 (great for Black), 'y' is +300.
      final m = selector.choose(
        style: style,
        result: resultWith([('x', -300), ('y', 300)]),
        sideToMove: Side.black,
        legalUciMoves: const ['x', 'y'],
      );
      expect(m, 'x');
    });

    test('never blunders away a mate in one', () {
      final selector = MoveSelector(math.Random(3));
      const style = HumanizedStyle(
        depth: 1,
        candidates: 1,
        temperature: 1,
        blunderChance: 1,
      );
      final m = selector.choose(
        style: style,
        result: const EngineResult(
          bestMove: 'd1d8',
          lines: [
            EngineLine(
              multiPv: 1,
              depth: 1,
              evaluation: Eval.mate(1),
              pv: ['d1d8'],
            ),
          ],
        ),
        sideToMove: Side.white,
        legalUciMoves: const ['d1d8', 'g1h1', 'h2h3'],
      );
      expect(m, 'd1d8');
    });
  });

  group('Bots', () {
    test('ladder is ordered by rating with unique ids', () {
      final ratings = Bots.all.map((b) => b.rating).toList();
      expect(ratings, [...ratings]..sort());
      expect(Bots.all.map((b) => b.id).toSet(), hasLength(Bots.all.length));
      expect(Bots.byId('nope'), Bots.all.first);
    });

    test('ladder includes the 1000, 1400, 1800 and 2200 bots', () {
      final ratings = Bots.all.map((b) => b.rating).toSet();
      expect(ratings, containsAll([1000, 1400, 1800, 2200]));
    });

    test('custom bot keeps its rating in the id', () {
      final bot = Bots.custom(1650);
      expect(bot.id, 'custom-1650');
      expect(Bots.isCustom(bot.id), isTrue);
      final back = Bots.byId(bot.id);
      expect((back.name, back.rating), ('Knightly Engine', 1650));
      // Out-of-range and off-step ratings are clamped and rounded.
      expect(Bots.custom(10).rating, Bots.customMin);
      expect(Bots.custom(9999).rating, Bots.customMax);
      expect(Bots.custom(1623).rating, 1600);
      expect(Bots.byId('custom-junk').rating, Bots.customDefault);
    });

    test('custom style: human-like when weak, Elo limiter when strong', () {
      expect(Bots.styleFor(600), isA<HumanizedStyle>());
      final strong = Bots.styleFor(2400) as EloStyle;
      expect(strong.elo, 2400);
      final weak = Bots.styleFor(400) as HumanizedStyle;
      final better = Bots.styleFor(1200) as HumanizedStyle;
      expect(better.blunderChance, lessThan(weak.blunderChance));
      expect(better.depth, greaterThan(weak.depth));
    });
  });

  group('ChessGame UCI helpers', () {
    test('playUci handles castling, promotion and history replay', () {
      final g = ChessGame.standard().playSanLine([
        'e4',
        'e5',
        'Nf3',
        'Nc6',
        'Bc4',
        'Nf6',
      ]);
      expect(g.playUci('e1g1')!.lastMove!.san, 'O-O');
      expect(g.playUci('e1h1')!.lastMove!.san, 'O-O');
      expect(g.playUci('e2e5'), isNull);

      final replay = ChessGame.fromUciMoves(g.startFen, g.uciMoves);
      expect(replay.fen, g.fen);

      final promo = ChessGame.fromFen('8/P6k/8/8/8/8/8/K7 w - - 0 1');
      expect(promo.legalUciMoves, containsAll(['a7a8q', 'a7a8n']));
      expect(
        promo.playUci('a7a8n')!.pieceAt(Square.fromName('a8'))!.role,
        Role.knight,
      );
    });

    test('toPgn has headers and result', () {
      final g = ChessGame.standard().playSanLine(['f3', 'e5', 'g4', 'Qh4#']);
      final pgn = g.toPgn(
        white: 'You',
        black: 'Pip',
        date: DateTime(2026, 12, 1),
      );
      expect(pgn, contains('[White "You"]'));
      expect(pgn, contains('[Date "2026.12.01"]'));
      expect(pgn, endsWith('1. f3 e5 2. g4 Qh4# 0-1'));
    });
  });

  group('MoveExplainer', () {
    test('explains a winning capture', () {
      final g = ChessGame.standard().playSanLine(['e4', 'd5']);
      final next = g.playSan('exd5')!;
      final text = MoveExplainer.explain(game: g, move: next.lastMove!);
      expect(text, contains('pawn'));
    });

    test('explains castling and checkmate', () {
      final g = ChessGame.fromFen(
        'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
      );
      final castled = g.playSan('O-O')!;
      expect(
        MoveExplainer.explain(game: g, move: castled.lastMove!),
        contains('king to safety'),
      );
      final pre = ChessGame.standard().playSanLine(['f3', 'e5', 'g4']);
      final mate = pre.playSan('Qh4#')!;
      expect(
        MoveExplainer.explain(game: pre, move: mate.lastMove!),
        contains('checkmate'),
      );
    });

    test('explains piling pressure on a weak square (Ng5 vs f7)', () {
      final g = ChessGame.standard().playSanLine([
        'e4',
        'e5',
        'Nf3',
        'Nc6',
        'Bc4',
        'Nf6',
      ]);
      final next = g.playSan('Ng5')!;
      final text = MoveExplainer.explain(game: g, move: next.lastMove!);
      expect(text, contains('the pawn on f7'));
      expect(text, contains('attacked 2 times but defended only once'));
    });

    test('explains development in the opening', () {
      final g = ChessGame.standard().playSanLine(['e4', 'e5']);
      final next = g.playSan('Nf3')!;
      final text = MoveExplainer.explain(game: g, move: next.lastMove!);
      expect(text, anyOf(contains('develops'), contains('attacks')));
    });
  });
}
