import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/board_theme.dart';
import 'board_annotations.dart';
import 'board_geometry.dart';

/// Paints everything *underneath* the pieces: squares, coordinates,
/// last-move / selection / check highlights and legal-move hints.
class BoardBackgroundPainter extends CustomPainter {
  BoardBackgroundPainter({
    required this.geometry,
    required this.theme,
    required this.showCoordinates,
    required this.coordinateStyle,
    this.lastMove,
    this.selected,
    this.checkSquare,
    this.dragTarget,
    this.legalTargets = const {},
    this.occupied = const {},
    this.highlights = const {},
  });

  final BoardGeometry geometry;
  final BoardTheme theme;
  final bool showCoordinates;
  final TextStyle coordinateStyle;
  final BoardMove? lastMove;
  final Square? selected;
  final Square? checkSquare;
  final Square? dragTarget;
  final Set<Square> legalTargets;
  final Set<Square> occupied;
  final Map<Square, Color> highlights;

  @override
  void paint(Canvas canvas, Size size) {
    final s = geometry.squareSize;
    final light = Paint()..color = theme.lightSquare;
    final dark = Paint()..color = theme.darkSquare;

    // Squares.
    canvas.drawRect(Offset.zero & size, light);
    for (var i = 0; i < 64; i++) {
      final square = Square(i);
      if ((square.file + square.rank).isEven) {
        canvas.drawRect(geometry.rect(square), dark);
      }
    }

    // Highlights.
    void fill(Square? square, Color color) {
      if (square == null) return;
      canvas.drawRect(geometry.rect(square), Paint()..color = color);
    }

    if (lastMove != null) {
      fill(lastMove!.from, theme.lastMove);
      fill(lastMove!.to, theme.lastMove);
    }
    highlights.forEach(fill);
    fill(selected, theme.selected);

    if (checkSquare != null) {
      final rect = geometry.rect(checkSquare!);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [theme.check, theme.check.withValues(alpha: 0)],
            stops: const [0.25, 1],
          ).createShader(rect),
      );
    }

    if (dragTarget != null) {
      final rect = geometry.rect(dragTarget!);
      canvas.drawRect(rect, Paint()..color = theme.dragTarget);
    }

    // Coordinates, drawn inside the edge squares.
    if (showCoordinates) _paintCoordinates(canvas, s);

    // Legal-move hints: dots on empty squares, rings on captures.
    final hint = Paint()..color = theme.moveHint;
    for (final target in legalTargets) {
      final c = geometry.center(target);
      if (occupied.contains(target)) {
        final ring = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(geometry.rect(target))
          ..addOval(Rect.fromCircle(center: c, radius: s * 0.5));
        canvas.drawPath(ring, hint);
      } else {
        canvas.drawCircle(c, s * 0.16, hint);
      }
    }
  }

  void _paintCoordinates(Canvas canvas, double s) {
    final pad = s * 0.06;
    for (var i = 0; i < 8; i++) {
      // Rank numbers along the left edge.
      final rankSquare = geometry.squareAt(Offset(1, i * s + 1))!;
      _drawLabel(
        canvas,
        rankSquare.rank.name,
        geometry.topLeft(rankSquare) + Offset(pad, pad * 0.6),
        rankSquare,
      );
      // File letters along the bottom edge.
      final fileSquare = geometry.squareAt(Offset(i * s + 1, 7 * s + 1))!;
      final tp = _layout(fileSquare.file.name, fileSquare);
      final origin =
          geometry.topLeft(fileSquare) +
          Offset(s - tp.width - pad, s - tp.height - pad * 0.4);
      tp.paint(canvas, origin);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset at, Square square) =>
      _layout(text, square).paint(canvas, at);

  TextPainter _layout(String text, Square square) {
    final onDark = (square.file + square.rank).isEven;
    return TextPainter(
      text: TextSpan(
        text: text,
        style: coordinateStyle.copyWith(
          color: onDark ? theme.lightSquare : theme.darkSquare,
          fontSize: geometry.squareSize * 0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  bool shouldRepaint(BoardBackgroundPainter old) =>
      old.geometry.size != geometry.size ||
      old.geometry.orientation != geometry.orientation ||
      old.theme != theme ||
      old.showCoordinates != showCoordinates ||
      old.lastMove != lastMove ||
      old.selected != selected ||
      old.checkSquare != checkSquare ||
      old.dragTarget != dragTarget ||
      !_setEquals(old.legalTargets, legalTargets) ||
      !_setEquals(old.occupied, occupied) ||
      !_mapEquals(old.highlights, highlights);
}

/// Paints arrows *over* the pieces.
class BoardArrowPainter extends CustomPainter {
  BoardArrowPainter({
    required this.geometry,
    required this.arrows,
    required this.defaultColor,
  });

  final BoardGeometry geometry;
  final List<BoardArrow> arrows;
  final Color defaultColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = geometry.squareSize;
    for (final arrow in arrows) {
      final from = geometry.center(arrow.from);
      final to = geometry.center(arrow.to);
      final delta = to - from;
      final length = delta.distance;
      if (length == 0) continue;
      final angle = math.atan2(delta.dy, delta.dx);
      final headLength = s * 0.42;
      final headWidth = s * 0.5;
      final shaftWidth = s * 0.17;
      final start = s * 0.22;
      final shaftEnd = length - headLength;

      final path = Path()
        ..moveTo(start, -shaftWidth / 2)
        ..lineTo(shaftEnd, -shaftWidth / 2)
        ..lineTo(shaftEnd, -headWidth / 2)
        ..lineTo(length, 0)
        ..lineTo(shaftEnd, headWidth / 2)
        ..lineTo(shaftEnd, shaftWidth / 2)
        ..lineTo(start, shaftWidth / 2)
        ..close();

      canvas
        ..save()
        ..translate(from.dx, from.dy)
        ..rotate(angle)
        ..drawPath(path, Paint()..color = arrow.color ?? defaultColor)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(BoardArrowPainter old) =>
      old.geometry.size != geometry.size ||
      old.geometry.orientation != geometry.orientation ||
      old.defaultColor != defaultColor ||
      !_listEquals(old.arrows, arrows);
}

bool _setEquals<T>(Set<T> a, Set<T> b) =>
    identical(a, b) || (a.length == b.length && a.containsAll(b));

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    if (b[e.key] != e.value) return false;
  }
  return true;
}
