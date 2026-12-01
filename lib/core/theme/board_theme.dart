import 'package:material_ui/material_ui.dart';

import 'knightly_colors.dart';

/// Colours used to paint the chessboard.
///
/// Kept separate from the app theme so users can pick board styles later
/// without touching the rest of the UI.
@immutable
class BoardTheme {
  const BoardTheme({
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
}
