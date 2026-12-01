// Builds assets/puzzles/lichess_pack.tsv from the lichess puzzle database
// (https://database.lichess.org/#puzzles, CC0).
//
// Usage:
//   dart run tool/build_puzzle_pack.dart <path/to/lichess_db_puzzle.csv.zst>
//
// Selects well-tested, popular puzzles, balanced across themes and rating
// bands, and converts them to Knightly's format: the lichess FEN is the
// position *before* the opponent's move, so that first move is played here
// and the player starts on move.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:knightly/chess/chess.dart' hide File;

/// Our themes, in priority order: a puzzle tagged with several is filed under
/// the first match.
const themeMap = <(String, String)>[
  ('mateIn1', 'mateIn1'),
  ('mateIn2', 'mateIn2'),
  ('mateIn3', 'mateIn3'),
  ('fork', 'fork'),
  ('pin', 'pinSkewer'),
  ('skewer', 'pinSkewer'),
  ('discoveredAttack', 'discovered'),
  ('sacrifice', 'sacrifice'),
  ('promotion', 'promotion'),
  ('advancedPawn', 'promotion'),
  ('hangingPiece', 'hangingPiece'),
  ('endgame', 'endgame'),
];

const minRating = 400;
const maxRating = 2400;
const bandSize = 200;
const perThemeBand = 45;
const minPopularity = 88;
const minPlays = 1500;
const maxDeviation = 85;

void main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/build_puzzle_pack.dart <db.csv.zst>');
    exit(64);
  }
  final themes = {for (final (_, t) in themeMap) t};
  final bands = (maxRating - minRating) ~/ bandSize;
  final quota = {for (final t in themes) t: List<int>.filled(bands, 0)};
  final capacity = themes.length * bands * perThemeBand;
  final out = <String>[];
  var scanned = 0, skipped = 0;

  final lines = File(args.first)
      .openRead()
      .transform(const ZstdCodec().decoder)
      .transform(utf8.decoder)
      .transform(const LineSplitter());

  await for (final line in lines) {
    scanned++;
    if (scanned == 1 || line.isEmpty) continue; // header
    if (scanned % 500000 == 0) {
      stderr.writeln('scanned $scanned, kept ${out.length}/$capacity');
    }
    // PuzzleId,FEN,Moves,Rating,RatingDeviation,Popularity,NbPlays,Themes,...
    final f = line.split(',');
    if (f.length < 8) continue;
    final rating = int.tryParse(f[3]) ?? 0;
    if (rating < minRating || rating >= maxRating) continue;
    if ((int.tryParse(f[4]) ?? 999) > maxDeviation) continue;
    if ((int.tryParse(f[5]) ?? 0) < minPopularity) continue;
    if ((int.tryParse(f[6]) ?? 0) < minPlays) continue;

    final tags = f[7].split(' ').toSet();
    String? theme;
    for (final (tag, t) in themeMap) {
      if (tags.contains(tag)) {
        theme = t;
        break;
      }
    }
    if (theme == null) continue;
    final band = (rating - minRating) ~/ bandSize;
    if (quota[theme]![band] >= perThemeBand) continue;

    final moves = f[2].split(' ');
    // Opponent's setup move + at most 4 player moves.
    if (moves.length < 2 || moves.length > 8) continue;

    try {
      var g = ChessGame.fromFen(f[1]).playUci(moves.first);
      if (g == null) throw const FormatException('setup move');
      final start = g.fen;
      final solution = <String>[];
      for (final m in moves.skip(1)) {
        g = g!.playUci(m);
        if (g == null) throw FormatException('illegal $m');
        solution.add(g.lastMove!.uci);
      }
      final mateIn = switch (theme) {
        'mateIn1' => 1,
        'mateIn2' => 2,
        'mateIn3' => 3,
        _ => null,
      };
      if (mateIn != null && !g!.position.isCheckmate) continue;
      quota[theme]![band]++;
      out.add(
        [
          'l-${f[0]}',
          start,
          solution.join(' '),
          rating,
          theme,
          mateIn ?? '',
        ].join('\t'),
      );
    } on Object {
      skipped++;
    }
    if (out.length >= capacity) break;
  }

  final file = File('assets/puzzles/lichess_pack.tsv')
    ..createSync(recursive: true)
    ..writeAsStringSync('${out.join('\n')}\n');
  stderr.writeln(
    'scanned $scanned lines, kept ${out.length}, skipped $skipped invalid',
  );
  for (final t in themes) {
    stderr.writeln('  $t: ${quota[t]!.reduce((a, b) => a + b)}');
  }
  stderr.writeln('wrote ${file.path} (${file.lengthSync()} bytes)');
}
