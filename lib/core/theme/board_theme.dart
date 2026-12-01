import 'package:material_ui/material_ui.dart';

import 'knightly_colors.dart';

/// Colours used to paint the chessboard.
///
/// Kept separate from the app theme so users can pick board styles later
/// without touching the rest of the UI.
@immutable
class BoardTheme {
  const BoardTheme({
    required this.id,
    required this.name,
    required this.lightSquare,
    required this.darkSquare,
    required this.lastMove,
    required this.selected,
    required this.moveHint,
    required this.check,
    required this.dragTarget,
    required this.arrow,
    required this.frame,
  });

  final String id;
  final String name;
  final Color lightSquare;
  final Color darkSquare;
  final Color lastMove;
  final Color selected;
  final Color moveHint;
  final Color check;
  final Color dragTarget;
  final Color arrow;
  final Color frame;

  /// Ivory and slate-blue: calm, low-contrast enough for long sessions,
  /// and on-brand with the navy and gold identity.
  static const ivorySlate = BoardTheme(
    id: 'ivory',
    name: 'Ivory & Slate',
    lightSquare: Color(0xFFEEE6D4),
    darkSquare: Color(0xFF7F8FA1),
    lastMove: Color(0x80D9BC7C),
    selected: Color(0x99C8A96B),
    moveHint: Color(0x47172638),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: KnightlyColors.navy,
  );

  /// A warmer, classic wood-toned alternative.
  static const walnut = BoardTheme(
    id: 'walnut',
    name: 'Walnut',
    lightSquare: Color(0xFFEFDDBE),
    darkSquare: Color(0xFFB08861),
    lastMove: Color(0x80E3C46A),
    selected: Color(0x99C8A96B),
    moveHint: Color(0x40301A08),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF3B2A1C),
  );

  /// The classic tournament green — familiar and easy on the eyes.
  static const emerald = BoardTheme(
    id: 'emerald',
    name: 'Emerald',
    lightSquare: Color(0xFFEDEED6),
    darkSquare: Color(0xFF6F955B),
    lastMove: Color(0x99E6D46A),
    selected: Color(0x99D9C25A),
    moveHint: Color(0x40142A10),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCCC8A96B),
    frame: Color(0xFF2F4226),
  );

  /// Deep navy and stone with gold accents — Knightly after dark.
  static const midnight = BoardTheme(
    id: 'midnight',
    name: 'Midnight',
    lightSquare: Color(0xFFC9C3B3),
    darkSquare: Color(0xFF33465C),
    lastMove: Color(0x99C8A96B),
    selected: Color(0xB3C8A96B),
    moveHint: Color(0x59101A26),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x55FFFFFF),
    arrow: Color(0xCCE6D6B2),
    frame: KnightlyColors.navyDeep,
  );

  /// Cool greys like polished stone; minimal and modern.
  static const marble = BoardTheme(
    id: 'marble',
    name: 'Marble',
    lightSquare: Color(0xFFEDEDEA),
    darkSquare: Color(0xFFA7ACB4),
    lastMove: Color(0x80C8A96B),
    selected: Color(0x99C8A96B),
    moveHint: Color(0x40202833),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF59606B),
  );

  /// Warm blush and rosewood — rich and distinctive.
  static const rosewood = BoardTheme(
    id: 'rosewood',
    name: 'Rosewood',
    lightSquare: Color(0xFFF1DDCB),
    darkSquare: Color(0xFFA6685D),
    lastMove: Color(0x80E8C47A),
    selected: Color(0x99E0B86A),
    moveHint: Color(0x40381612),
    check: Color(0xCCB83B32),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF4A231E),
  );

  /// Sea-glass blues; cool and calm.
  static const ocean = BoardTheme(
    id: 'ocean',
    name: 'Ocean',
    lightSquare: Color(0xFFE1EBF2),
    darkSquare: Color(0xFF5F8BAA),
    lastMove: Color(0x80E7CF86),
    selected: Color(0x99D9BC6A),
    moveHint: Color(0x40102236),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF1D3B5A),
  );

  /// Neutral greys with strong contrast; crisp and modern.
  static const graphite = BoardTheme(
    id: 'graphite',
    name: 'Graphite',
    lightSquare: Color(0xFFDCDCDA),
    darkSquare: Color(0xFF6C7076),
    lastMove: Color(0x80C8A96B),
    selected: Color(0xA6C8A96B),
    moveHint: Color(0x47141518),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF2A2C30),
  );

  /// Warm desert tones, softer than walnut.
  static const sand = BoardTheme(
    id: 'sand',
    name: 'Sand',
    lightSquare: Color(0xFFF4E8CC),
    darkSquare: Color(0xFFCBA96F),
    lastMove: Color(0x8099C46A),
    selected: Color(0x99B8C46A),
    moveHint: Color(0x40382810),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF5A4220),
  );

  /// Soft lilac; gentle on the eyes at night.
  static const lavender = BoardTheme(
    id: 'lavender',
    name: 'Lavender',
    lightSquare: Color(0xFFEDE7F3),
    darkSquare: Color(0xFF9787B2),
    lastMove: Color(0x80E7CF86),
    selected: Color(0x99D9BC6A),
    moveHint: Color(0x40231A36),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF3B2F52),
  );

  /// Deep woodland green with parchment squares.
  static const forest = BoardTheme(
    id: 'forest',
    name: 'Forest',
    lightSquare: Color(0xFFE8E3CA),
    darkSquare: Color(0xFF52704C),
    lastMove: Color(0x99E6D46A),
    selected: Color(0x99D9C25A),
    moveHint: Color(0x4010200E),
    check: Color(0xCCD0584E),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCCC8A96B),
    frame: Color(0xFF26381F),
  );

  /// Peach and coral; bright and cheerful.
  static const coral = BoardTheme(
    id: 'coral',
    name: 'Coral',
    lightSquare: Color(0xFFF8E7DD),
    darkSquare: Color(0xFFD98F79),
    lastMove: Color(0x80E7CF86),
    selected: Color(0x99D9BC6A),
    moveHint: Color(0x40401A10),
    check: Color(0xCCB83B32),
    dragTarget: Color(0x66FFFFFF),
    arrow: Color(0xCC4C9B75),
    frame: Color(0xFF6A2E22),
  );

  static const all = [
    ivorySlate,
    walnut,
    emerald,
    midnight,
    marble,
    rosewood,
    ocean,
    graphite,
    sand,
    lavender,
    forest,
    coral,
  ];

  static BoardTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => ivorySlate);
}
