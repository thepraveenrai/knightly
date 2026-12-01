import 'dart:async';
import 'dart:math' as math;

import 'package:sembast/sembast.dart';

/// The player's puzzle profile.
final class PuzzleStats {
  const PuzzleStats({
    this.rating = PuzzleStats.startRating,
    this.attempted = 0,
    this.solved = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.lastSolvedDay,
    this.ratingHistory = const [],
  });

  static const startRating = 800;

  final int rating;

  /// Puzzles attempted / solved cleanly (first try, no hints).
  final int attempted;
  final int solved;

  /// Consecutive days with at least one clean solve.
  final int streak;
  final int bestStreak;

  /// `yyyy-mm-dd` of the last clean solve.
  final String? lastSolvedDay;

  /// Rating after each rated attempt, oldest first (last 60 kept).
  final List<int> ratingHistory;

  double? get accuracy => attempted == 0 ? null : solved / attempted;

  /// Streak as shown today: it lapses after a missed day.
  int streakOn(DateTime now) {
    final last = lastSolvedDay;
    if (last == null) return 0;
    final today = dayKey(now);
    final yesterday = dayKey(now.subtract(const Duration(days: 1)));
    return last == today || last == yesterday ? streak : 0;
  }

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Elo update against a puzzle of [puzzleRating]; K = 32, floor 100.
  static int rate(int rating, int puzzleRating, {required bool won}) {
    final expected = 1 / (1 + math.pow(10, (puzzleRating - rating) / 400));
    final next = rating + 32 * ((won ? 1 : 0) - expected);
    return math.max(100, next.round());
  }

  PuzzleStats afterAttempt({
    required int puzzleRating,
    required bool clean,
    required DateTime now,
  }) {
    final today = dayKey(now);
    var streak = this.streak;
    var last = lastSolvedDay;
    if (clean && last != today) {
      final continues = streakOn(now) > 0;
      streak = continues ? streak + 1 : 1;
      last = today;
    }
    final newRating = rate(rating, puzzleRating, won: clean);
    final history = [...ratingHistory, newRating];
    return PuzzleStats(
      ratingHistory: history.length > 60
          ? history.sublist(history.length - 60)
          : history,
      rating: newRating,
      attempted: attempted + 1,
      solved: solved + (clean ? 1 : 0),
      streak: streak,
      bestStreak: math.max(bestStreak, streak),
      lastSolvedDay: last,
    );
  }

  Map<String, Object?> toJson() => {
    'rating': rating,
    'attempted': attempted,
    'solved': solved,
    'streak': streak,
    'bestStreak': bestStreak,
    'lastSolvedDay': lastSolvedDay,
    'ratingHistory': ratingHistory,
  };

  factory PuzzleStats.fromJson(Map<String, Object?> j) => PuzzleStats(
    rating: j['rating'] as int? ?? startRating,
    attempted: j['attempted'] as int? ?? 0,
    solved: j['solved'] as int? ?? 0,
    streak: j['streak'] as int? ?? 0,
    bestStreak: j['bestStreak'] as int? ?? 0,
    lastSolvedDay: j['lastSolvedDay'] as String?,
    ratingHistory: [
      for (final r in (j['ratingHistory'] as List<Object?>?) ?? const [])
        r! as int,
    ],
  );
}

/// Per-puzzle outcome.
final class PuzzleRecord {
  const PuzzleRecord({required this.solved, required this.at});

  /// Ever solved cleanly.
  final bool solved;
  final DateTime at;
}

abstract interface class PuzzleProgressRepository {
  Future<PuzzleStats> stats();
  Future<Map<String, PuzzleRecord>> records();

  /// Records an attempt. Only the first attempt at a puzzle changes the
  /// rating; later attempts can still mark it solved.
  Future<void> record({
    required String puzzleId,
    required int puzzleRating,
    required bool clean,
    DateTime? now,
  });

  Stream<void> get changes;
}

class SembastPuzzleProgressRepository implements PuzzleProgressRepository {
  SembastPuzzleProgressRepository(this._db);

  final Future<Database> _db;
  final _records = stringMapStoreFactory.store('puzzles');
  final _meta = stringMapStoreFactory.store('puzzleStats');
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<PuzzleStats> stats() async {
    final j = await _meta.record('me').get(await _db);
    return j == null ? const PuzzleStats() : PuzzleStats.fromJson(j);
  }

  @override
  Future<Map<String, PuzzleRecord>> records() async {
    final rs = await _records.find(await _db);
    return {
      for (final r in rs)
        r.key: PuzzleRecord(
          solved: r.value['solved'] == true,
          at: DateTime.fromMillisecondsSinceEpoch(r.value['at']! as int),
        ),
    };
  }

  @override
  Future<void> record({
    required String puzzleId,
    required int puzzleRating,
    required bool clean,
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    final db = await _db;
    await db.transaction((txn) async {
      final existing = await _records.record(puzzleId).get(txn);
      final firstAttempt = existing == null;
      await _records.record(puzzleId).put(txn, {
        'solved': clean || existing?['solved'] == true,
        'at': t.millisecondsSinceEpoch,
      });
      if (firstAttempt) {
        final j = await _meta.record('me').get(txn);
        final current = j == null
            ? const PuzzleStats()
            : PuzzleStats.fromJson(j);
        await _meta
            .record('me')
            .put(
              txn,
              current
                  .afterAttempt(
                    puzzleRating: puzzleRating,
                    clean: clean,
                    now: t,
                  )
                  .toJson(),
            );
      }
    });
    _changes.add(null);
  }
}
