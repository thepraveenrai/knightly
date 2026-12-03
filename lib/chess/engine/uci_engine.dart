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

  /// Shutdown of a dropped connection; a new engine starts only after it,
  /// since the device allows one engine instance at a time.
  Future<void> _closing = Future.value();
  StreamSubscription<String>? _sub;

  /// Chain that serialises requests.
  Future<void> _queue = Future.value();

  _ActiveSearch? _active;
  Completer<void>? _ready;
  bool _disposed = false;

  // Last options sent, so we only resend on change.
  int? _multiPv;
  String? _strengthKey;

  /// Longest we wait for `readyok`.
  static const readyTimeout = Duration(seconds: 10);

  /// Grace period on top of a search's own limit before we assume the engine
  /// is stuck or dead.
  static const searchGrace = Duration(seconds: 20);

  Future<UciTransport> _ensureTransport() {
    if (_disposed) {
      return Future.error(const EngineUnavailableException('disposed'));
    }
    return _transport ??= _closing
        .then((_) => _connect())
        .then(
          (t) {
            _sub = t.output.listen(
              _onLine,
              onDone: () => _reset('engine exited'),
              onError: (Object _) => _reset('engine output failed'),
            );
            _send(t, 'setoption name Hash value 64');
            _send(t, 'setoption name Threads value 2');
            return t;
          },
          onError: (Object e) {
            // Don't cache a failed start: the next request retries.
            _transport = null;
            throw e is EngineUnavailableException
                ? e
                : EngineUnavailableException('$e');
          },
        );
  }

  /// Drops the current connection so the next request starts a fresh engine,
  /// failing any search in flight.
  void _reset(String reason) {
    final transport = _transport;
    _transport = null;
    _multiPv = null;
    _strengthKey = null;
    unawaited(_sub?.cancel());
    _sub = null;
    final active = _active;
    _active = null;
    if (active != null && !active.completer.isCompleted) {
      active.completer.completeError(EngineUnavailableException(reason));
    }
    final ready = _ready;
    _ready = null;
    if (ready != null && !ready.isCompleted) {
      ready.completeError(EngineUnavailableException(reason));
    }
    if (transport != null) {
      _closing = transport
          .then((t) => t.close())
          .timeout(const Duration(seconds: 6))
          .catchError((Object _) {});
    }
  }

  /// Sends [command]; a write the engine can't take drops the connection so
  /// the next request starts a fresh engine instead of failing forever.
  void _send(UciTransport t, String command) {
    try {
      t.send(command);
    } on Object catch (e) {
      _reset('engine write failed');
      throw EngineUnavailableException('engine write failed: $e');
    }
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
    _send(t, 'isready');
    return ready.future.timeout(
      readyTimeout,
      onTimeout: () {
        _reset('engine not responding');
        throw const EngineUnavailableException('engine not responding');
      },
    );
  }

  static Duration _searchBudget(SearchLimit limit) => switch (limit) {
    MoveTimeLimit(:final duration) => duration + searchGrace,
    DepthTimeLimit(:final duration) => duration + searchGrace,
    _ => searchGrace + searchGrace,
  };

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<void> newGame() => _enqueue(() async {
    final t = await _ensureTransport();
    _send(t, 'ucinewgame');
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
    _send(t, 'position fen ${request.startFen}$moves');
    _send(t, 'go ${request.limit.uci}');
    return active.completer.future.timeout(
      _searchBudget(request.limit),
      onTimeout: () {
        _reset('search timed out');
        throw const EngineUnavailableException('search timed out');
      },
    );
  });

  void _applyOptions(UciTransport t, EngineRequest request) {
    if (_multiPv != request.multiPv) {
      _multiPv = request.multiPv;
      _send(t, 'setoption name MultiPV value ${request.multiPv}');
    }
    final key = switch (request.strength) {
      FullStrength() => 'full',
      EloStrength(:final elo) => 'elo:$elo',
    };
    if (_strengthKey == key) return;
    _strengthKey = key;
    switch (request.strength) {
      case FullStrength():
        _send(t, 'setoption name UCI_LimitStrength value false');
      case EloStrength(:final elo):
        _send(t, 'setoption name UCI_LimitStrength value true');
        _send(t, 'setoption name UCI_Elo value ${elo.clamp(1320, 3190)}');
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
    unawaited(
      _transport?.then((t) => _send(t, 'stop')).catchError((Object _) {}),
    );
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
