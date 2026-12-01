// Generates the "Knightly" piece set (assets/pieces/knightly/*.svg), drawn in
// the style of the Knightly logo: solid silhouettes on a stepped two-bar base
// with parallel gold stripes echoing the logo's concentric lines.
//
// Run: dart run tool/gen_knightly_pieces.dart
import 'dart:io';

const charcoal = '#2F363E';
const gold = '#C8A96B';
const ivory = '#F6F0E3';

class Palette {
  const Palette(this.fill, this.outline, this.stripe);
  final String fill;
  final String outline;
  final String stripe;
}

// White pieces use a deeper gold so the stripes read clearly on ivory.
const white = Palette(ivory, charcoal, '#A8864A');
const black = Palette(charcoal, gold, gold);

/// The stepped pedestal from the logo: two bars, the lower one wider.
String base(Palette p) =>
    '''
  <rect x="27" y="79" width="46" height="6" rx="1.5" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6"/>
  <rect x="21" y="88" width="58" height="6" rx="1.5" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6"/>''';

String body(String d, Palette p) =>
    '<path d="$d" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6" stroke-linejoin="round"/>';

String stripe(String d, Palette p, {double w = 2.8}) =>
    '<path d="$d" fill="none" stroke="${p.stripe}" stroke-width="$w" stroke-linecap="round" stroke-linejoin="round"/>';

String circle(
  double cx,
  double cy,
  double r,
  Palette p, {
  bool filled = true,
}) =>
    '<circle cx="$cx" cy="$cy" r="$r" fill="${filled ? p.fill : 'none'}" stroke="${p.outline}" stroke-width="2.6"/>';

String ring(double cx, double cy, double r, Palette p, {double w = 2.8}) =>
    '<circle cx="$cx" cy="$cy" r="$r" fill="none" stroke="${p.stripe}" stroke-width="$w"/>';

String pawn(Palette p) => [
  body('M36 79 C40 68 44 60 44 52 L56 52 C56 60 60 68 64 79 Z', p),
  '<rect x="37" y="46" width="26" height="6" rx="2" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6"/>',
  circle(50, 33, 12, p),
  ring(50, 33, 6, p),
  stripe('M41 75 L47 62', p),
  stripe('M47 76 L52 66', p),
  base(p),
].join('\n  ');

String rook(Palette p) => [
  body('M33 79 L37 46 L63 46 L67 79 Z', p),
  body(
    'M30 46 L30 22 L38 22 L38 29 L46 29 L46 22 L54 22 L54 29 L62 29 L62 22 L70 22 L70 46 Z',
    p,
  ),
  stripe('M44 52 L43 74', p),
  stripe('M50 52 L50 74', p),
  stripe('M56 52 L57 74', p),
  stripe('M34 39 L66 39', p, w: 2.4),
  base(p),
].join('\n  ');

String bishop(Palette p) => [
  body('M38 79 C40 70 42 64 41 58 L59 58 C58 64 60 70 62 79 Z', p),
  '<rect x="36" y="52" width="28" height="6" rx="2" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6"/>',
  body('M50 16 C63 26 67 40 60 52 L40 52 C33 40 37 26 50 16 Z', p),
  circle(50, 12, 4.2, p),
  stripe('M45 27 L57 40', p),
  stripe('M43 44 C41 36 43 30 46 26', p, w: 2.4),
  stripe('M46 64 L44 75', p, w: 2.4),
  stripe('M54 64 L56 75', p, w: 2.4),
  base(p),
].join('\n  ');

String queen(Palette p) => [
  body('M32 79 C36 68 38 60 36 52 L64 52 C62 60 64 68 68 79 Z', p),
  body(
    'M33 52 L25 30 L37 41 L40 21 L47 38 L50 16 L53 38 L60 21 L63 41 L75 30 L67 52 Z',
    p,
  ),
  circle(25, 28, 3.4, p),
  circle(40, 19, 3.4, p),
  circle(50, 14, 3.4, p),
  circle(60, 19, 3.4, p),
  circle(75, 28, 3.4, p),
  stripe('M36 47 L64 47', p, w: 2.4),
  stripe('M43 58 C42 64 41 70 39 75', p),
  stripe('M50 58 L50 75', p),
  stripe('M57 58 C58 64 59 70 61 75', p),
  base(p),
].join('\n  ');

/// A regal flared crown with an arched top, its inner gold arcs echoing the
/// logo's concentric lines, a jewelled band and a slender cross.
String king(Palette p) => [
  body('M33 79 C37 69 39 62 38 56 L62 56 C61 62 63 69 67 79 Z', p),
  '<rect x="34" y="50" width="32" height="6" rx="2" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.6"/>',
  body('M36 50 L31 29 C43 22 57 22 69 29 L64 50 Z', p),
  '<rect x="47.5" y="4" width="5" height="21" rx="1.2" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.4"/>',
  '<rect x="42" y="9.5" width="16" height="5" rx="1.2" fill="${p.fill}" stroke="${p.outline}" stroke-width="2.4"/>',
  stripe('M36 33 C45 28 55 28 64 33', p, w: 2.6),
  stripe('M37.5 39.5 C46 35 54 35 62.5 39.5', p, w: 2.6),
  stripe('M39 45.5 L61 45.5', p, w: 2.2),
  '<circle cx="50" cy="53" r="1.8" fill="${p.stripe}"/>',
  stripe('M44 61 C43 66 42 71 40 75', p),
  stripe('M50 61 L50 75', p),
  stripe('M56 61 C57 66 58 71 60 75', p),
  base(p),
].join('\n  ');

/// The knight follows the logo: a head made of nested arcs that open toward
/// the snout, an eye ring, and diagonal stripes at the base of the neck.
String knight(Palette p) => [
  body(
    // Back of neck, round crown, ear, forehead, snout, jaw, throat.
    'M31 79 L35 60 C24 46 27 22 48 17 L52 10 L57 18 '
    'C68 22 76 33 77 44 L76 52 L66 55 L58 50 '
    'C55 58 61 68 69 79 Z',
    p,
  ),
  // Nested arcs (the logo's mane).
  stripe('M40 68 C30 56 30 34 46 27 C55 23 63 27 67 33', p, w: 3),
  stripe('M47 63 C38 54 38 39 49 34 C55 31 60 33 63 37', p, w: 3),
  // Eye ring.
  ring(57, 40, 4.6, p, w: 2.8),
  // Diagonal neck stripes, like the logo's lower hatch.
  stripe('M39 76 L45 69', p, w: 2.8),
  stripe('M46 77 L52 70', p, w: 2.8),
  base(p),
].join('\n  ');

/// Per-piece size, scaled toward the centre of the base so every piece keeps
/// its footing on the square. Pawns are clearly the smallest piece.
const scales = {
  'K': 0.95,
  'Q': 0.95,
  'R': 0.93,
  'B': 0.95,
  'N': 0.95,
  'P': 0.85,
};

String svg(String inner, double scale) {
  // Anchor point: centre of the base (50, 94).
  final dx = (50 * (1 - scale)).toStringAsFixed(2);
  final dy = (94 * (1 - scale)).toStringAsFixed(2);
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">\n'
      '  <g transform="translate($dx $dy) scale($scale)">\n  $inner\n  </g>\n'
      '</svg>\n';
}

void main() {
  final out = Directory('assets/pieces/knightly')..createSync(recursive: true);
  final pieces = {
    'K': king,
    'Q': queen,
    'R': rook,
    'B': bishop,
    'N': knight,
    'P': pawn,
  };
  for (final MapEntry(key: code, value: draw) in pieces.entries) {
    File('${out.path}/w$code.svg')
        .writeAsStringSync(svg(draw(white), scales[code]!));
    File('${out.path}/b$code.svg')
        .writeAsStringSync(svg(draw(black), scales[code]!));
  }
  stdout.writeln('Wrote 12 pieces to ${out.path}');
}
