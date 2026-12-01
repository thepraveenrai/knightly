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
    final fontSize = squareSize * 0.82;
    TextStyle style(Color color, {List<Shadow>? shadows}) => TextStyle(
      fontSize: fontSize,
      height: 1.0,
      color: color,
      shadows: shadows,
      fontFamilyFallback: chessGlyphFonts,
    );

    final isWhite = piece.color == Side.white;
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
