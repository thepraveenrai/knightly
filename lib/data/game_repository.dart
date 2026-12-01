import 'dart:async';

import 'package:sembast/sembast.dart';

import 'saved_game.dart';

/// Stores games on the device.
abstract interface class GameRepository {
  /// Saves [game]. Pass `notify: false` for frequent in-progress saves
  /// (every move) so listeners are not rebuilt each time.
  Future<void> save(SavedGame game, {bool notify = true});

  /// Tells listeners that games changed (e.g. after quiet saves).
  void notifyChanged();
  Future<SavedGame?> byId(String id);

  /// Most recently updated first.
  Future<List<SavedGame>> all({int? limit});

  /// The most recent unfinished game, if any.
  Future<SavedGame?> latestOngoing();

  Future<void> delete(String id);

  /// Permanently deletes every finished game; unfinished games are kept.
  /// Returns the ids that were deleted.
  Future<List<String>> clearFinished();

  /// Emits whenever games change (for live-updating screens).
  Stream<void> get changes;
}

/// [GameRepository] backed by a sembast document store.
class SembastGameRepository implements GameRepository {
  SembastGameRepository(this._db);

  final Future<Database> _db;
  final _store = stringMapStoreFactory.store('games');
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void notifyChanged() => _changes.add(null);

  @override
  Future<void> save(SavedGame game, {bool notify = true}) async {
    await _store.record(game.id).put(await _db, game.toJson());
    if (notify) _changes.add(null);
  }

  @override
  Future<SavedGame?> byId(String id) async {
    final json = await _store.record(id).get(await _db);
    return json == null ? null : SavedGame.fromJson(id, json);
  }

  @override
  Future<List<SavedGame>> all({int? limit}) async {
    final records = await _store.find(
      await _db,
      finder: Finder(sortOrders: [SortOrder('updatedAt', false)], limit: limit),
    );
    return [for (final r in records) SavedGame.fromJson(r.key, r.value)];
  }

  @override
  Future<SavedGame?> latestOngoing() async {
    final r = await _store.findFirst(
      await _db,
      finder: Finder(
        filter: Filter.equals('finished', false),
        sortOrders: [SortOrder('updatedAt', false)],
      ),
    );
    return r == null ? null : SavedGame.fromJson(r.key, r.value);
  }

  @override
  Future<void> delete(String id) async {
    await _store.record(id).delete(await _db);
    _changes.add(null);
  }

  @override
  Future<List<String>> clearFinished() async {
    final db = await _db;
    final finder = Finder(filter: Filter.equals('finished', true));
    final ids = await _store.findKeys(db, finder: finder);
    await _store.delete(db, finder: finder);
    _changes.add(null);
    return ids;
  }
}
