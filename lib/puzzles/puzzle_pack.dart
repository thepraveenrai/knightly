import 'dart:convert';

import 'puzzle.dart';

/// Knightly's curated starter pack. Every puzzle is verified by tests: moves
/// are legal, mates are forced in exactly the stated number of moves, and
/// tactics win material.
abstract final class PuzzlePack {
  /// Knightly's own hand-checked starter puzzles.
  static const curated = <Puzzle>[
    // ---------------------------------------------------------------- Mate in 1
    Puzzle(
      id: 'm1-back-rank',
      fen: '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1',
      moves: ['e1e8'],
      theme: PuzzleTheme.mateIn1,
      rating: 500,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-rook-corner',
      fen: 'k7/2K5/8/8/8/8/8/1R6 w - - 0 1',
      moves: ['b1a1'],
      theme: PuzzleTheme.mateIn1,
      rating: 550,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-rook-edge',
      fen: 'k7/8/K7/8/8/8/8/7R w - - 0 1',
      moves: ['h1h8'],
      theme: PuzzleTheme.mateIn1,
      rating: 500,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-king-and-rook',
      fen: '7k/8/6K1/8/8/8/8/R7 w - - 0 1',
      moves: ['a1a8'],
      theme: PuzzleTheme.mateIn1,
      rating: 520,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-queen-kiss',
      fen: '7k/Q7/6K1/8/8/8/8/8 w - - 0 1',
      moves: ['a7g7'],
      theme: PuzzleTheme.mateIn1,
      rating: 600,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-arabian',
      fen: '7k/8/5N2/8/8/8/8/6RK w - - 0 1',
      moves: ['g1g8'],
      theme: PuzzleTheme.mateIn1,
      rating: 750,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-two-bishops',
      fen: '7k/8/6K1/8/8/8/B7/2B5 w - - 0 1',
      moves: ['c1b2'],
      theme: PuzzleTheme.mateIn1,
      rating: 850,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-knight-guard',
      fen: '5rk1/5ppp/8/6NQ/8/8/8/6K1 w - - 0 1',
      moves: ['h5h7'],
      theme: PuzzleTheme.mateIn1,
      rating: 800,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-bishop-cover',
      fen: '6k1/5p1p/5Bp1/8/8/8/8/3R2K1 w - - 0 1',
      moves: ['d1d8'],
      theme: PuzzleTheme.mateIn1,
      rating: 700,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-promotion',
      fen: 'k7/2P5/1K6/8/8/8/8/8 w - - 0 1',
      moves: ['c7c8q'],
      theme: PuzzleTheme.mateIn1,
      rating: 650,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-smothered',
      fen: '6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1',
      moves: ['g5f7'],
      theme: PuzzleTheme.mateIn1,
      rating: 900,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-black-back-rank',
      fen: '3r2k1/8/8/8/8/8/5PPP/6K1 b - - 0 1',
      moves: ['d8d1'],
      theme: PuzzleTheme.mateIn1,
      rating: 550,
      mateIn: 1,
    ),
    Puzzle(
      id: 'm1-black-queen',
      fen: '6k1/8/8/8/8/8/1q3PPP/6K1 b - - 0 1',
      moves: ['b2b1'],
      theme: PuzzleTheme.mateIn1,
      rating: 600,
      mateIn: 1,
    ),

    // ---------------------------------------------------------------- Mate in 2
    Puzzle(
      id: 'm2-ladder',
      fen: '6k1/8/8/8/8/8/R7/1R4K1 w - - 0 1',
      moves: ['a2a7', 'g8f8', 'b1b8'],
      theme: PuzzleTheme.mateIn2,
      rating: 900,
      mateIn: 2,
    ),
    Puzzle(
      id: 'm2-king-approach',
      fen: 'k7/8/2K5/8/8/8/8/6Q1 w - - 0 1',
      moves: ['c6b6', 'a8b8', 'g1g8'],
      theme: PuzzleTheme.mateIn2,
      rating: 1000,
      mateIn: 2,
    ),
    Puzzle(
      id: 'm2-doubled-rooks',
      fen: 'r5k1/5ppp/8/8/8/8/3R1PPP/3R2K1 w - - 0 1',
      moves: ['d2d8', 'a8d8', 'd1d8'],
      theme: PuzzleTheme.mateIn2,
      rating: 1100,
      mateIn: 2,
    ),
    Puzzle(
      id: 'm2-philidor',
      fen: '3r3k/6pp/7N/8/2Q5/8/8/6K1 w - - 0 1',
      moves: ['c4g8', 'd8g8', 'h6f7'],
      theme: PuzzleTheme.mateIn2,
      rating: 1300,
      mateIn: 2,
    ),

    // ------------------------------------------------------------------ Tactics
    Puzzle(
      id: 't-knight-fork',
      fen: '2q3k1/5ppp/8/3N4/8/8/5PPP/6K1 w - - 0 1',
      moves: ['d5e7', 'g8h8', 'e7c8'],
      theme: PuzzleTheme.fork,
      rating: 900,
    ),
    Puzzle(
      id: 't-pawn-fork',
      fen: '4k3/8/8/2n1b3/8/2PP4/8/4K3 w - - 0 1',
      moves: ['d3d4', 'c5e6', 'd4e5'],
      theme: PuzzleTheme.fork,
      rating: 800,
    ),
    Puzzle(
      id: 't-royal-fork',
      fen: 'r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1',
      moves: ['b5c7', 'e8e7', 'c7a8'],
      theme: PuzzleTheme.fork,
      rating: 700,
    ),
    Puzzle(
      id: 't-skewer',
      fen: '4q3/8/4k3/8/8/R7/8/6K1 w - - 0 1',
      moves: ['a3e3', 'e6d5', 'e3e8'],
      theme: PuzzleTheme.pinSkewer,
      rating: 950,
    ),
    Puzzle(
      id: 't-pin',
      fen: '4k3/8/2n5/1B6/3P4/8/8/4K3 w - - 0 1',
      moves: ['d4d5', 'e8e7', 'd5c6'],
      theme: PuzzleTheme.pinSkewer,
      rating: 1000,
    ),
    Puzzle(
      id: 't-discovered-check',
      fen: '4k3/8/8/8/q3N3/8/8/4R1K1 w - - 0 1',
      moves: ['e4c5', 'e8f7', 'c5a4'],
      theme: PuzzleTheme.discovered,
      rating: 1100,
    ),
  ];

  /// Every puzzle: [curated] plus the bundled lichess pack once loaded.
  static List<Puzzle> all = curated;

  static Map<String, Puzzle> _byId = {for (final p in curated) p.id: p};
  static Map<PuzzleTheme, List<Puzzle>> _byTheme = _group(curated);

  static Map<PuzzleTheme, List<Puzzle>> _group(List<Puzzle> puzzles) {
    final map = <PuzzleTheme, List<Puzzle>>{};
    for (final p in puzzles) {
      (map[p.theme] ??= []).add(p);
    }
    return map;
  }

  /// Adds the bundled pack (`assets/puzzles/lichess_pack.tsv`): one puzzle
  /// per line — id, FEN, UCI moves, rating, theme, mate-in (may be empty).
  /// Malformed lines are skipped. Returns how many were added.
  static int loadBundled(String tsv) {
    final themes = {for (final t in PuzzleTheme.values) t.name: t};
    final loaded = <Puzzle>[];
    for (final line in const LineSplitter().convert(tsv)) {
      final f = line.split('\t');
      if (f.length < 5) continue;
      final theme = themes[f[4]];
      final rating = int.tryParse(f[3]);
      if (theme == null || rating == null || f[2].isEmpty) continue;
      loaded.add(
        Puzzle(
          id: f[0],
          fen: f[1],
          moves: f[2].split(' '),
          theme: theme,
          rating: rating,
          mateIn: f.length > 5 ? int.tryParse(f[5]) : null,
        ),
      );
    }
    all = [...curated, ...loaded];
    _byId = {for (final p in all) p.id: p};
    _byTheme = _group(all);
    return loaded.length;
  }

  static Puzzle? byId(String id) => _byId[id];

  static List<Puzzle> ofTheme(PuzzleTheme theme) => _byTheme[theme] ?? const [];

  /// Today's puzzle: stable for the whole calendar day.
  static Puzzle daily(DateTime day) {
    final days = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2026)).inDays;
    // A stride coprime with the pack size walks every puzzle before
    // repeating (years of distinct daily puzzles).
    var stride = 7919;
    while (_gcd(stride, all.length) != 1) {
      stride++;
    }
    return all[(days * stride) % all.length];
  }

  static int _gcd(int a, int b) {
    while (b != 0) {
      (a, b) = (b, a % b);
    }
    return a;
  }

  /// Next puzzle to offer: unseen first, closest to the player's rating;
  /// then previously failed ones; then anything.
  static Puzzle next({
    PuzzleTheme? theme,
    required Set<String> attempted,
    required Set<String> solved,
    required int rating,
    String? excluding,
  }) {
    final pool = [
      for (final p in theme == null ? all : ofTheme(theme))
        if (p.id != excluding) p,
    ];
    int closeness(Puzzle p) => (p.rating - rating).abs();
    final unseen = pool.where((p) => !attempted.contains(p.id)).toList()
      ..sort((a, b) => closeness(a).compareTo(closeness(b)));
    if (unseen.isNotEmpty) return unseen.first;
    final failed = pool.where((p) => !solved.contains(p.id)).toList()
      ..sort((a, b) => closeness(a).compareTo(closeness(b)));
    if (failed.isNotEmpty) return failed.first;
    return pool.isEmpty ? all.first : pool[rating % pool.length];
  }
}
