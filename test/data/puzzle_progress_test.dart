import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/data/puzzle_progress.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test('rating rises on a clean solve and falls on a miss', () {
    expect(PuzzleStats.rate(800, 800, won: true), 816);
    expect(PuzzleStats.rate(800, 800, won: false), 784);
    // Beating a much harder puzzle earns more than an easy one.
    expect(
      PuzzleStats.rate(800, 1200, won: true) - 800,
      greaterThan(PuzzleStats.rate(800, 400, won: true) - 800),
    );
    expect(PuzzleStats.rate(105, 105, won: false), 100, reason: 'floor');
  });

  test('day streak grows on consecutive days and lapses after a gap', () {
    var s = const PuzzleStats();
    final d1 = DateTime(2026, 12, 1, 9);
    s = s.afterAttempt(puzzleRating: 800, clean: true, now: d1);
    expect(s.streakOn(d1), 1);
    // Second solve the same day doesn't double count.
    s = s.afterAttempt(puzzleRating: 800, clean: true, now: d1);
    expect(s.streakOn(d1), 1);
    final d2 = DateTime(2026, 12, 2, 20);
    s = s.afterAttempt(puzzleRating: 800, clean: true, now: d2);
    expect(s.streakOn(d2), 2);
    // A miss doesn't extend the streak.
    final d3 = DateTime(2026, 12, 3);
    s = s.afterAttempt(puzzleRating: 800, clean: false, now: d3);
    expect(s.streakOn(d3), 2, reason: 'still alive until the day is missed');
    expect(s.streakOn(DateTime(2026, 12, 4)), 0, reason: 'lapsed');
    expect(s.bestStreak, 2);
    expect(s.accuracy, 3 / 4);
  });

  test('repository: only the first attempt moves the rating', () async {
    final repo = SembastPuzzleProgressRepository(
      newDatabaseFactoryMemory().openDatabase('p.db'),
    );
    await repo.record(puzzleId: 'a', puzzleRating: 800, clean: false);
    final afterMiss = await repo.stats();
    expect(afterMiss.rating, 784);
    await repo.record(puzzleId: 'a', puzzleRating: 800, clean: true);
    final again = await repo.stats();
    expect(again.rating, 784, reason: 'retry does not farm rating');
    expect(again.attempted, 1);
    expect((await repo.records())['a']!.solved, isTrue);
  });
}
