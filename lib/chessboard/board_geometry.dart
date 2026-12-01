import 'dart:ui';

import 'package:dartchess/dartchess.dart';

/// Converts between board squares and pixel coordinates for a given
/// orientation. Shared by the painter, piece layout and gesture handling.
class BoardGeometry {
  const BoardGeometry({required this.size, required this.orientation});

  /// Side length of the whole board in logical pixels.
  final double size;

  /// The side shown at the bottom of the board.
  final Side orientation;

  double get squareSize => size / 8;

  /// Column (0 = left) and row (0 = top) of [square] on screen.
  (int col, int row) cell(Square square) => orientation == Side.white
      ? (square.file, 7 - square.rank)
      : (7 - square.file, square.rank);

  Offset topLeft(Square square) {
    final (col, row) = cell(square);
    return Offset(col * squareSize, row * squareSize);
  }

  Offset center(Square square) =>
      topLeft(square) + Offset(squareSize / 2, squareSize / 2);

  Rect rect(Square square) => topLeft(square) & Size.square(squareSize);

  /// Square under a local pixel position, or `null` if outside the board.
  Square? squareAt(Offset local) {
    if (local.dx < 0 || local.dy < 0 || local.dx >= size || local.dy >= size) {
      return null;
    }
    final col = (local.dx / squareSize).floor();
    final row = (local.dy / squareSize).floor();
    final file = orientation == Side.white ? col : 7 - col;
    final rank = orientation == Side.white ? 7 - row : row;
    return Square.fromCoords(File(file), Rank(rank));
  }
}
