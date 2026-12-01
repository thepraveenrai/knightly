import 'package:dartchess/dartchess.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'piece_colors.dart';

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
  String get id;
  String get name;
  Widget build(Piece piece, double squareSize);

  /// Whether [withColors] can recolour this set.
  bool get supportsColors;

  /// This set in [colors] ([PieceColors.original] keeps its own colours).
  PieceSet withColors(PieceColors colors);
}

/// Renders pieces from Unicode chess glyphs (pawns as vectors), layered so
/// that white pieces get a filled body with outline detail and black pieces a
/// solid body with an edge stroke. Colours, edge and shadow define the style.
class GlyphPieceSet implements PieceSet {
  const GlyphPieceSet({
    this.id = 'classic',
    this.name = 'Classic',
    this.whiteFill = const Color(0xFFFFFCF4),
    this.whiteLine = const Color(0xFF172638),
    this.blackFill = const Color(0xFF1A2533),
    this.blackLine = const Color(0xFF0B121B),
    this.blackEdge = 0.012,
    this.shadow = true,
  });

  @override
  final String id;
  @override
  final String name;

  final Color whiteFill;
  final Color whiteLine;
  final Color blackFill;
  final Color blackLine;

  /// Width of the edge stroke on black pieces, as a fraction of the square.
  final double blackEdge;

  /// Soft drop shadow under pieces.
  final bool shadow;

  @override
  bool get supportsColors => true;

  @override
  PieceSet withColors(PieceColors colors) => colors == PieceColors.original
      ? this
      : GlyphPieceSet(
          id: id,
          name: name,
          whiteFill: colors.whiteFill,
          whiteLine: colors.whiteLine,
          blackFill: colors.blackFill,
          blackLine: colors.blackAccent,
          blackEdge: 0.016,
          shadow: shadow,
        );

  // U+FE0E forces text (not emoji) presentation where vendors honour it.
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
            shadow: shadow,
            lineWidth: isWhite ? 3.2 : (blackEdge / 0.012) * 3.2,
          ),
        ),
      );
    }

    final solid = '${_solid[piece.role]}$_vs';
    final outline = '${_outline[piece.role]}$_vs';
    final shadows = shadow
        ? const [
            Shadow(
              color: Color(0x40000000),
              blurRadius: 3,
              offset: Offset(0, 1.5),
            ),
          ]
        : null;

    return SizedBox.square(
      dimension: squareSize,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              solid,
              style: style(isWhite ? whiteFill : blackFill, shadows: shadows),
              textAlign: TextAlign.center,
            ),
            Text(
              isWhite ? outline : solid,
              style: isWhite
                  ? style(whiteLine)
                  : style(blackFill).copyWith(
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = squareSize * blackEdge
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

/// Pieces drawn from bundled SVG artwork (`assets/pieces/<folder>/wK.svg` …).
class SvgPieceSet implements PieceSet {
  const SvgPieceSet({
    required this.id,
    required this.name,
    required this.folder,
    this.scale = 0.92,
    this.recolorable = false,
    this.colors = PieceColors.original,
  });

  @override
  final String id;
  @override
  final String name;
  final String folder;

  /// Fraction of the square the artwork fills.
  final double scale;

  /// The artwork uses the Knightly palette and can be recoloured.
  final bool recolorable;
  final PieceColors colors;

  @override
  bool get supportsColors => recolorable;

  @override
  PieceSet withColors(PieceColors colors) => !recolorable
      ? this
      : SvgPieceSet(
          id: id,
          name: name,
          folder: folder,
          scale: scale,
          recolorable: true,
          colors: colors,
        );

  ColorMapper? _mapper(Side side) =>
      recolorable && colors != PieceColors.original
      ? _KnightlyColorMapper(colors, side)
      : null;

  SvgAssetLoader _loader(Piece piece) =>
      SvgAssetLoader(assetFor(piece), colorMapper: _mapper(piece.color));

  static String _code(Piece p) =>
      '${p.color == Side.white ? 'w' : 'b'}${p.role.uppercaseLetter}';

  String assetFor(Piece piece) => 'assets/pieces/$folder/${_code(piece)}.svg';

  Iterable<String> get assets => [
    for (final side in Side.values)
      for (final role in Role.values) assetFor(Piece(color: side, role: role)),
  ];

  @override
  Widget build(Piece piece, double squareSize) {
    final size = squareSize * scale;
    return SizedBox.square(
      dimension: squareSize,
      child: Center(
        child: SvgPicture(
          _loader(piece),
          width: size,
          height: size,
          // Keep the previous frame while loading to avoid flicker.
          placeholderBuilder: (_) => SizedBox.square(dimension: size),
        ),
      ),
    );
  }

  /// Loads and caches all 12 pieces so boards render without a blank frame.
  Future<void> precache() => Future.wait([
    for (final side in Side.values)
      for (final role in Role.values)
        () {
          final loader = _loader(Piece(color: side, role: role));
          return svg.cache.putIfAbsent(
            loader.cacheKey(null),
            () => loader.loadBytes(null),
          );
        }(),
  ]);
}

/// Swaps the Knightly artwork's palette for [colors] while the SVG is parsed.
/// Immutable with value equality, as flutter_svg caches by mapper.
@immutable
class _KnightlyColorMapper extends ColorMapper {
  const _KnightlyColorMapper(this.colors, this.side);

  final PieceColors colors;
  final Side side;

  static const _ivory = 0xFFF6F0E3;
  static const _charcoal = 0xFF2F363E;
  static const _deepGold = 0xFFA8864A;
  static const _gold = 0xFFC8A96B;

  @override
  Color substitute(String? id, String element, String attribute, Color color) {
    final argb = color.toARGB32();
    if (side == Side.white) {
      return switch (argb) {
        _ivory => colors.whiteFill,
        _charcoal => colors.whiteLine,
        _deepGold => colors.whiteAccent,
        _ => color,
      };
    }
    return switch (argb) {
      _charcoal => colors.blackFill,
      _gold => colors.blackAccent,
      _ => color,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is _KnightlyColorMapper &&
      other.colors == colors &&
      other.side == side;

  @override
  int get hashCode => Object.hash(colors, side);
}

/// The piece styles offered in Settings.
abstract final class PieceSets {
  /// Knightly's own set: ivory and deep navy.
  static const classic = GlyphPieceSet();

  /// Knightly's signature set, drawn from the logo (original artwork).
  static const knightly = SvgPieceSet(
    id: 'knightly',
    name: 'Knightly',
    folder: 'knightly',
    scale: 0.94,
    recolorable: true,
  );

  static const chessnut = SvgPieceSet(
    id: 'chessnut',
    name: 'Chessnut',
    folder: 'chessnut',
  );
  static const fantasy = SvgPieceSet(
    id: 'fantasy',
    name: 'Fantasy',
    folder: 'fantasy',
  );
  static const spatial = SvgPieceSet(
    id: 'spatial',
    name: 'Spatial',
    folder: 'spatial',
  );
  static const celtic = SvgPieceSet(
    id: 'celtic',
    name: 'Celtic',
    folder: 'celtic',
  );
  static const papercut = SvgPieceSet(
    id: 'papercut',
    name: 'Papercut',
    folder: 'papercut',
  );
  static const firi = SvgPieceSet(id: 'firi', name: 'Firi', folder: 'firi');

  static const all = <PieceSet>[
    knightly,
    classic,
    chessnut,
    fantasy,
    spatial,
    celtic,
    papercut,
    firi,
  ];

  static PieceSet byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => knightly);

  /// Warms the SVG cache for [set] (no-op for glyph sets).
  static Future<void> precache(PieceSet set) async {
    if (set is SvgPieceSet) {
      try {
        await set.precache();
      } catch (_) {
        // Rendering falls back to loading on demand.
      }
    }
  }
}

/// A classic Staunton-style pawn drawn with vector paths, sized to sit with
/// the glyph pieces (head, collar, flared body, base).
class _PawnPainter extends CustomPainter {
  const _PawnPainter({
    required this.fill,
    required this.line,
    this.shadow = true,
    this.lineWidth = 3.2,
  });

  final Color fill;
  final Color line;
  final bool shadow;
  final double lineWidth;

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

    final shadowPaint = Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.5 * u);
    final fillPaint = Paint()..color = fill;
    final linePaint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth * u
      ..strokeJoin = StrokeJoin.round;

    // Draw back to front so outlines between parts stay visible.
    for (final part in shadow ? [base, stem, body] : const <Path>[]) {
      canvas.drawPath(part.shift(Offset(0, 1.5 * u)), shadowPaint);
    }
    for (final part in [stem, base, body]) {
      canvas
        ..drawPath(part, fillPaint)
        ..drawPath(part, linePaint);
    }
  }

  @override
  bool shouldRepaint(_PawnPainter old) =>
      old.fill != fill ||
      old.line != line ||
      old.shadow != shadow ||
      old.lineWidth != lineWidth;
}
