import 'dart:async';

import 'package:dartchess/dartchess.dart';

import 'chess_engine.dart';
import 'engine_models.dart';
import 'uci_parser.dart';

/// The raw text pipe to a UCI engine.
abstract interface class UciTransport {
  /// Lines written by the engine.
  Stream<String> get output;

  /// Sends one command line to the engine.
  void send(String command);

  Future<void> close();
}

/// Drives any UCI engine through a [UciTransport].
///
/// Serialises searches, applies strength options per request, and collects
/// MultiPV info lines until `bestmove`.
class UciEngine implements ChessEngine {
  UciEngine(Future<UciTransport> Function() connect) : _connect = connect;

  final Future<UciTransport> Function() _connect;
  Future<UciTransport>? _transport;
  StreamSubscription<String>? _sub;

  /// Chain that serialises requests.
  Future<void> _queue = Future.value();

  _ActiveSearch? _active;
  Completer<void>? _ready;
  bool _disposed = false;

  // Last options sent, so we only resend on change.
  int? _multiPv;
  String? _strengthKey;

  Future<UciTransport> _ensureTransport() {
    if (_disposed) {
      return Future.error(const EngineUnavailableException('disposed'));
    }
    return _transport ??= _connect().then((t) {
      _sub = t.output.listen(_onLine);
      t
        ..send('setoption name Hash value 64')
        ..send('setoption name Threads value 2');
      return t;
    });
  }

  void _onLine(String line) {
    if (line == 'readyok') {
      _ready?.complete();
      _ready = null;
      return;
    }
    final active = _active;
    if (active == null) return;

    final best = UciParser.parseBestMove(line);
    if (best != null) {
      _active = null;
      final lines = active.lines.values.toList()
        ..sort((a, b) => a.multiPv.compareTo(b.multiPv));
      active.completer.complete(
        EngineResult(bestMove: best.isEmpty ? null : best, lines: lines),
      );
      return;
    }

    final info = UciParser.parseInfo(line, active.sideToMove);
    if (info != null) active.lines[info.multiPv] = info;
  }

  Future<void> _isReady(UciTransport t) {
    final ready = _ready ??= Completer<void>();
    t.send('isready');
    return ready.future;
  }

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<void> newGame() => _enqueue(() async {
    final t = await _ensureTransport();
    t.send('ucinewgame');
    await _isReady(t);
  });

  @override
  Future<EngineResult> search(EngineRequest request) => _enqueue(() async {
    final t = await _ensureTransport();
    _applyOptions(t, request);
    await _isReady(t);

    final moves = request.uciMoves.isEmpty
        ? ''
        : ' moves ${request.uciMoves.join(' ')}';
    final side = _sideToMove(request);

    final active = _ActiveSearch(side);
    _active = active;
    t
      ..send('position fen ${request.startFen}$moves')
      ..send('go ${request.limit.uci}');
    return active.completer.future;
  });

  void _applyOptions(UciTransport t, EngineRequest request) {
    if (_multiPv != request.multiPv) {
      _multiPv = request.multiPv;
      t.send('setoption name MultiPV value ${request.multiPv}');
    }
    final key = switch (request.strength) {
      FullStrength() => 'full',
      EloStrength(:final elo) => 'elo:$elo',
    };
    if (_strengthKey == key) return;
    _strengthKey = key;
    switch (request.strength) {
      case FullStrength():
        t.send('setoption name UCI_LimitStrength value false');
      case EloStrength(:final elo):
        t
          ..send('setoption name UCI_LimitStrength value true')
          ..send('setoption name UCI_Elo value ${elo.clamp(1320, 3190)}');
    }
  }

  static Side _sideToMove(EngineRequest request) {
    final startTurn = request.startFen.split(' ').elementAtOrNull(1) == 'b'
        ? Side.black
        : Side.white;
    return request.uciMoves.length.isEven ? startTurn : startTurn.opposite;
  }

  @override
  void stop() {
    if (_active == null) return;
    _transport?.then((t) => t.send('stop'));
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final active = _active;
    _active = null;
    if (active != null && !active.completer.isCompleted) {
      active.completer.completeError(
        const EngineUnavailableException('disposed'),
      );
    }
    await _sub?.cancel();
    final transport = _transport;
    if (transport != null) {
      try {
        await (await transport).close();
      } catch (_) {
        // Engine failed to start; nothing to close.
      }
    }
  }
}

class _ActiveSearch {
  _ActiveSearch(this.sideToMove);
  final Side sideToMove;
  final Map<int, EngineLine> lines = {};
  final Completer<EngineResult> completer = Completer();
}
