import 'package:sembast/sembast.dart';

import '../analysis/game_analysis.dart';

/// Accuracy summary of a reviewed game (for progress tracking).
final class AnalysisSummary {
  const AnalysisSummary({
    required this.gameId,
    required this.at,
    this.white,
    this.black,
  });

  final String gameId;
  final DateTime at;
  final double? white;
  final double? black;
}

/// Caches engine evaluations per saved game, so a review opens instantly the
/// second time. Classification is recomputed from these (it is cheap).
abstract interface class AnalysisRepository {
  Future<List<PositionEval>?> evals(String gameId);

  /// Saves evaluations plus each side's accuracy.
  Future<void> save(
    String gameId,
    List<PositionEval> evals, {
    double? whiteAccuracy,
    double? blackAccuracy,
  });

  /// Accuracy summaries of all reviewed games, oldest first.
  Future<List<AnalysisSummary>> summaries();

  /// Deletes the cached reviews of [gameIds].
  Future<void> deleteFor(Iterable<String> gameIds);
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
  Future<void> save(
    String gameId,
    List<PositionEval> evals, {
    double? whiteAccuracy,
    double? blackAccuracy,
  }) async {
    await _store.record(gameId).put(await _db, {
      'v': version,
      'evals': [for (final e in evals) e.toJson()],
      'accW': whiteAccuracy,
      'accB': blackAccuracy,
      'at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> deleteFor(Iterable<String> gameIds) async {
    final ids = gameIds.toList();
    if (ids.isEmpty) return;
    await _store.records(ids).delete(await _db);
  }

  @override
  Future<List<AnalysisSummary>> summaries() async {
    final records = await _store.find(
      await _db,
      finder: Finder(sortOrders: [SortOrder('at'), SortOrder(Field.key)]),
    );
    return [
      for (final r in records)
        if (r.value['at'] != null)
          AnalysisSummary(
            gameId: r.key,
            at: DateTime.fromMillisecondsSinceEpoch(r.value['at']! as int),
            white: (r.value['accW'] as num?)?.toDouble(),
            black: (r.value['accB'] as num?)?.toDouble(),
          ),
    ];
  }
}
