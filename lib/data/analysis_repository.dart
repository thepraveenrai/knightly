import 'package:sembast/sembast.dart';

import '../analysis/game_analysis.dart';

/// Caches engine evaluations per saved game, so a review opens instantly the
/// second time. Classification is recomputed from these (it is cheap).
abstract interface class AnalysisRepository {
  Future<List<PositionEval>?> evals(String gameId);
  Future<void> save(String gameId, List<PositionEval> evals);
}

class SembastAnalysisRepository implements AnalysisRepository {
  SembastAnalysisRepository(this._db);

  /// Bump when the analysis method changes to invalidate old caches.
  static const version = 1;

  final Future<Database> _db;
  final _store = stringMapStoreFactory.store('analysis');

  @override
  Future<List<PositionEval>?> evals(String gameId) async {
    final j = await _store.record(gameId).get(await _db);
    if (j == null || j['v'] != version) return null;
    return [
      for (final e in j['evals']! as List<Object?>)
        PositionEval.fromJson((e! as Map).cast<String, Object?>()),
    ];
  }

  @override
  Future<void> save(String gameId, List<PositionEval> evals) async {
    await _store.record(gameId).put(await _db, {
      'v': version,
      'evals': [for (final e in evals) e.toJson()],
    });
  }
}
