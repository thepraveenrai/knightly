import 'dart:async';

import 'package:sembast/sembast.dart';

/// Best result per lesson.
final class LessonResult {
  const LessonResult({required this.stars, required this.completedAt});
  final int stars;
  final DateTime completedAt;
}

abstract interface class LessonProgressRepository {
  /// Lesson id → best result.
  Future<Map<String, LessonResult>> all();

  /// Records a completion, keeping the best star count.
  Future<void> record(String lessonId, int stars);

  Stream<void> get changes;
}

class SembastLessonProgressRepository implements LessonProgressRepository {
  SembastLessonProgressRepository(this._db);

  final Future<Database> _db;
  final _store = stringMapStoreFactory.store('lessons');
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<Map<String, LessonResult>> all() async {
    final records = await _store.find(await _db);
    return {
      for (final r in records)
        r.key: LessonResult(
          stars: r.value['stars']! as int,
          completedAt: DateTime.fromMillisecondsSinceEpoch(
            r.value['completedAt']! as int,
          ),
        ),
    };
  }

  @override
  Future<void> record(String lessonId, int stars) async {
    final db = await _db;
    final existing = await _store.record(lessonId).get(db);
    final best = existing == null
        ? stars
        : (existing['stars']! as int) > stars
        ? existing['stars']! as int
        : stars;
    await _store.record(lessonId).put(db, {
      'stars': best,
      'completedAt': DateTime.now().millisecondsSinceEpoch,
    });
    _changes.add(null);
  }
}
