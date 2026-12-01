import 'engine_models.dart';

/// Anything that can search a chess position.
///
/// The production implementation is Stockfish over UCI; tests use fakes. The
/// bot, hint and analysis features all depend only on this contract.
abstract interface class ChessEngine {
  /// Searches [request]. Requests are processed one at a time, in order.
  Future<EngineResult> search(EngineRequest request);

  /// Tells the engine a new game is starting (clears its hash).
  Future<void> newGame();

  /// Aborts the current search; its future completes with whatever the engine
  /// had found so far.
  void stop();

  Future<void> dispose();
}

/// Thrown when the engine could not be started or died.
class EngineUnavailableException implements Exception {
  const EngineUnavailableException(this.message);
  final String message;
  @override
  String toString() => 'EngineUnavailableException: $message';
}
