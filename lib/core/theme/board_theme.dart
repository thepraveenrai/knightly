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

  static const all = [ivorySlate, walnut, emerald, midnight, marble, rosewood];

  static BoardTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => ivorySlate);
}
