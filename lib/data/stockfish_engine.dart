import 'dart:async';

import 'package:multistockfish/multistockfish.dart';

import '../chess/engine/chess_engine.dart';
import '../chess/engine/uci_engine.dart';

/// Creates Knightly's on-device Stockfish 19 engine.
///
/// Uses the NNUE-embedded flavor so the engine works fully offline from first
/// launch. Swapping in the full-size network later is a one-line change here
/// (`StockfishFlavor.latestNoNNUE` + a bundled `.nnue` asset).
ChessEngine createStockfishEngine() => UciEngine(_StockfishTransport.start);

class _StockfishTransport implements UciTransport {
  _StockfishTransport._(this._stockfish);

  final Stockfish _stockfish;

  static Future<UciTransport> start() async {
    try {
      final sf = await Stockfish.create(flavor: StockfishFlavor.light);
      return _StockfishTransport._(sf);
    } on Object catch (e) {
      throw EngineUnavailableException('Stockfish failed to start: $e');
    }
  }

  @override
  Stream<String> get output => _stockfish.stdout;

  @override
  void send(String command) => _stockfish.stdin = command;

  @override
  Future<void> close() => _stockfish.dispose();
}
