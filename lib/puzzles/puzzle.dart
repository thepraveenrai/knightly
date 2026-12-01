/// Puzzle content model — pure Dart.
library;

enum PuzzleTheme {
  mateIn1('Mate in 1', 'Find the finishing blow'),
  mateIn2('Mate in 2', 'Plan two moves ahead'),
  mateIn3('Mate in 3', 'Long forcing lines'),
  fork('Forks', 'Attack two pieces at once'),
  pinSkewer('Pins & Skewers', 'Exploit pieces on a line'),
  discovered('Discovered Attacks', 'Unleash a hidden attacker'),
  sacrifice('Sacrifices', 'Give material, win more'),
  promotion('Promotion', 'Queen your pawns'),
  hangingPiece('Hanging Pieces', 'Punish loose pieces'),
  endgame('Endgames', 'Precise technique');

  const PuzzleTheme(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

final class Puzzle {
  const Puzzle({
    required this.id,
    required this.fen,
    required this.moves,
    required this.theme,
    required this.rating,
    this.mateIn,
  });

  final String id;

  /// Start position, with the solver (the player) to move.
  final String fen;

  /// Solution in UCI: the player's moves at even indices, the opponent's
  /// scripted replies at odd indices.
  final List<String> moves;
  final PuzzleTheme theme;

  /// Difficulty on the same scale as the player's puzzle rating.
  final int rating;

  /// Set for checkmate puzzles: any move that still forces mate in the
  /// remaining moves is accepted, not only the listed one.
  final int? mateIn;

  /// Number of moves the player must find.
  int get playerMoves => (moves.length + 1) ~/ 2;

  String get goal => switch (mateIn) {
    1 => 'Checkmate in one move.',
    final n? => 'Find a forced checkmate in $n moves.',
    null => switch (theme) {
      PuzzleTheme.fork => 'Find the fork and win material.',
      PuzzleTheme.pinSkewer => 'Exploit the line and win material.',
      PuzzleTheme.discovered => 'Uncover an attack and win material.',
      PuzzleTheme.sacrifice => 'Find the sacrifice that wins.',
      PuzzleTheme.promotion => 'Push through and promote.',
      PuzzleTheme.hangingPiece => 'Something is undefended. Win it.',
      PuzzleTheme.endgame => 'Find the precise endgame move.',
      _ => 'Find the best move.',
    },
  };
}
