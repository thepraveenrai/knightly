import 'package:material_ui/material_ui.dart';

import '../../core/theme/knightly_colors.dart';

/// White's winning chances across the game; tap or drag to jump to a move.
class EvalGraph extends StatelessWidget {
  const EvalGraph({
    super.key,
    required this.series,
    required this.cursor,
    required this.onSeek,
    this.markers = const {},
    this.height = 96,
  });

  /// White win chance (0–100) per position.
  final List<double> series;
  final int cursor;
  final ValueChanged<int> onSeek;

  /// Position index → marker colour (errors).
  final Map<int, Color> markers;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        void seek(Offset p) {
          if (series.length < 2) return;
          final i = (p.dx / c.maxWidth * (series.length - 1)).round();
          onSeek(i.clamp(0, series.length - 1));
        }

        return Semantics(
          label: 'Evaluation graph',
          child: GestureDetector(
            onTapDown: (d) => seek(d.localPosition),
            onHorizontalDragUpdate: (d) => seek(d.localPosition),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _GraphPainter(series, cursor, markers),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(this.series, this.cursor, this.markers);

  final List<double> series;
  final int cursor;
  final Map<int, Color> markers;

  @override
  void paint(Canvas canvas, Size size) {
    // Black's share is the dark background; White's area is filled ivory.
    canvas.drawRect(Offset.zero & size, Paint()..color = KnightlyColors.navy);
    if (series.length < 2) return;

    double x(int i) => i / (series.length - 1) * size.width;
    double y(double w) => size.height * (1 - w / 100);

    final area = Path()..moveTo(0, size.height);
    for (var i = 0; i < series.length; i++) {
      area.lineTo(x(i), y(series[i]));
    }
    area
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = KnightlyColors.ivory);

    // Midline (equal position).
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      Paint()
        ..color = KnightlyColors.gold.withValues(alpha: 0.6)
        ..strokeWidth = 1,
    );

    markers.forEach((i, color) {
      if (i < 0 || i >= series.length) return;
      canvas.drawCircle(
        Offset(x(i), y(series[i])),
        3.5,
        Paint()..color = color,
      );
    });

    final cx = x(cursor.clamp(0, series.length - 1));
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, size.height),
      Paint()
        ..color = KnightlyColors.gold
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      old.cursor != cursor || old.series != series || old.markers != markers;
}
