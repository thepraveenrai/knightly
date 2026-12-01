import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

/// An arrow drawn on the board, e.g. to show a suggested move in a lesson.
@immutable
class BoardArrow {
  const BoardArrow(this.from, this.to, {this.color});

  final Square from;
  final Square to;

  /// Defaults to the board theme's arrow colour.
  final Color? color;

  @override
  bool operator ==(Object other) =>
      other is BoardArrow &&
      other.from == from &&
      other.to == to &&
      other.color == color;

  @override
  int get hashCode => Object.hash(from, to, color);
}

/// A from/to pair used for the last-move highlight.
typedef BoardMove = ({Square from, Square to});
