import 'dart:async';

import 'package:sembast/sembast.dart';

import 'saved_game.dart';

/// Stores games on the device.
abstract interface class GameRepository {
  Future<void> save(SavedGame game);
  Future<SavedGame?> byId(String id);

  /// Most recently updated first.
  Future<List<SavedGame>> all({int? limit});

  /// The most recent unfinished game, if any.
  Future<SavedGame?> latestOngoing();

  Future<void> delete(String id);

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
  Future<void> save(SavedGame game) async {
    await _store.record(game.id).put(await _db, game.toJson());
    _changes.add(null);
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
}
