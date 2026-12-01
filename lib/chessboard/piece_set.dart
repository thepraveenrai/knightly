import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

/// System fonts known to contain the Unicode chess glyphs (U+2654–265F).
const chessGlyphFonts = [
  'Noto Sans Symbols 2',
  'Apple Symbols',
  'Segoe UI Symbol',
];

/// How chess pieces are drawn.
///
/// The board only ever talks to this interface, so a bespoke illustrated or
/// SVG piece set can replace [GlyphPieceSet] without touching board code.
abstract interface class PieceSet {
  String get name;
  Widget build(Piece piece, double squareSize);
}

/// Renders pieces from Unicode chess glyphs, layered so that white pieces get
/// an ivory body with a navy outline and black pieces a solid navy body.
///
/// This is the Phase 1 placeholder set; it needs no assets and works offline.
class GlyphPieceSet implements PieceSet {
  const GlyphPieceSet({
    this.whiteFill = const Color(0xFFFFFCF4),
    this.whiteLine = const Color(0xFF172638),
    this.blackFill = const Color(0xFF1A2533),
    this.blackLine = const Color(0xFF0B121B),
  });

  final Color whiteFill;
  final Color whiteLine;
  final Color blackFill;
  final Color blackLine;

  @override
  String get name => 'Classic';

  // U+FE0E forces text (not emoji) presentation, notably for the pawn.
  static const _vs = '︎';

  static const _solid = {
    Role.king: '♚',
    Role.queen: '♛',
    Role.rook: '♜',
    Role.bishop: '♝',
    Role.knight: '♞',
    Role.pawn: '♟',
  };

  static const _outline = {
    Role.king: '♔',
    Role.queen: '♕',
    Role.rook: '♖',
    Role.bishop: '♗',
    Role.knight: '♘',
    Role.pawn: '♙',
  };

  @override
  Widget build(Piece piece, double squareSize) {
    final fontSize = squareSize * 0.9;
    TextStyle style(Color color, {List<Shadow>? shadows}) => TextStyle(
      fontSize: fontSize,
      height: 1.0,
      color: color,
      shadows: shadows,
      fontFamilyFallback: chessGlyphFonts,
    );

    final isWhite = piece.color == Side.white;

    // U+265F (black pawn) has emoji presentation, and some vendors (Samsung)
    // render it as a colour emoji regardless of U+FE0E. Draw pawns as vectors.
    if (piece.role == Role.pawn) {
      return SizedBox.square(
        dimension: squareSize,
        child: CustomPaint(
          painter: _PawnPainter(
            fill: isWhite ? whiteFill : blackFill,
            line: isWhite ? whiteLine : blackLine,
          ),
        ),
      );
    }

    final solid = '${_solid[piece.role]}$_vs';
    final outline = '${_outline[piece.role]}$_vs';
    const shadow = [
      Shadow(color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1.5)),
    ];

    return SizedBox.square(
      dimension: squareSize,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              solid,
              style: style(isWhite ? whiteFill : blackFill, shadows: shadow),
              textAlign: TextAlign.center,
            ),
            Text(
              isWhite ? outline : solid,
              style: isWhite
                  ? style(whiteLine)
                  : style(blackFill).copyWith(
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = squareSize * 0.012
                        ..color = blackLine,
                    ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// A classic Staunton-style pawn drawn with vector paths, sized to sit with
/// the glyph pieces (head, collar, flared body, base).
class _PawnPainter extends CustomPainter {
  const _PawnPainter({required this.fill, required this.line});

  final Color fill;
  final Color line;

  /// Pawns are the smallest piece; keep them visibly shorter than the
  /// glyph-rendered pieces.
  static const _scale = 0.84;

  @override
  void paint(Canvas canvas, Size size) {
    // Shrink toward the bottom-centre so the pawn keeps its baseline.
    canvas
      ..translate(
        size.width * (1 - _scale) / 2,
        size.height * (1 - _scale) * 0.8,
      )
      ..scale(_scale);
    final u = size.width / 100;
    Offset p(double x, double y) => Offset(x * u, y * u);

    final body = Path()
      // Head.
      ..addOval(Rect.fromCircle(center: p(50, 33), radius: 11.5 * u))
      // Collar.
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(36 * u, 44 * u, 64 * u, 51 * u),
          Radius.circular(3.5 * u),
        ),
      );
    final stem = Path()
      ..moveTo(42 * u, 51 * u)
      ..cubicTo(42 * u, 63 * u, 36 * u, 70 * u, 30 * u, 76 * u)
      ..lineTo(70 * u, 76 * u)
      ..cubicTo(64 * u, 70 * u, 58 * u, 63 * u, 58 * u, 51 * u)
      ..close();
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(25 * u, 75 * u, 75 * u, 85 * u),
          Radius.circular(4 * u),
        ),
      );

    final shadow = Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.5 * u);
    final fillPaint = Paint()..color = fill;
    final linePaint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * u
      ..strokeJoin = StrokeJoin.round;

    // Draw back to front so outlines between parts stay visible.
    for (final part in [base, stem, body]) {
      canvas.drawPath(part.shift(Offset(0, 1.5 * u)), shadow);
    }
    for (final part in [stem, base, body]) {
      canvas
        ..drawPath(part, fillPaint)
        ..drawPath(part, linePaint);
    }
  }

  @override
  bool shouldRepaint(_PawnPainter old) => old.fill != fill || old.line != line;
}
