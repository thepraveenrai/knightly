import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show immutable;

/// A colour scheme for recolourable piece sets (Knightly and Classic).
///
/// White pieces have a body, an outline and an accent (the logo's stripes);
/// black pieces have a body and an accent used for both edge and stripes.
@immutable
final class PieceColors {
  const PieceColors({
    required this.id,
    required this.name,
    required this.whiteFill,
    required this.whiteLine,
    required this.whiteAccent,
    required this.blackFill,
    required this.blackAccent,
  });

  final String id;
  final String name;
  final Color whiteFill;
  final Color whiteLine;
  final Color whiteAccent;
  final Color blackFill;
  final Color blackAccent;

  /// Each set's own artwork colours (no recolouring).
  static const original = PieceColors(
    id: 'original',
    name: 'Original',
    whiteFill: Color(0xFFF6F0E3),
    whiteLine: Color(0xFF2F363E),
    whiteAccent: Color(0xFFA8864A),
    blackFill: Color(0xFF2F363E),
    blackAccent: Color(0xFFC8A96B),
  );

  static const royal = PieceColors(
    id: 'royal',
    name: 'Royal',
    whiteFill: Color(0xFFFBF7EE),
    whiteLine: Color(0xFF172638),
    whiteAccent: Color(0xFFB8933F),
    blackFill: Color(0xFF172638),
    blackAccent: Color(0xFFE0C27E),
  );

  static const onyx = PieceColors(
    id: 'onyx',
    name: 'Onyx & Pearl',
    whiteFill: Color(0xFFFFFFFF),
    whiteLine: Color(0xFF2A2C30),
    whiteAccent: Color(0xFF8E98A4),
    blackFill: Color(0xFF1C1D20),
    blackAccent: Color(0xFFC9CED6),
  );

  static const emerald = PieceColors(
    id: 'emerald',
    name: 'Emerald',
    whiteFill: Color(0xFFF4F1E6),
    whiteLine: Color(0xFF1F3B2D),
    whiteAccent: Color(0xFF4C9B75),
    blackFill: Color(0xFF1F4D3A),
    blackAccent: Color(0xFFE3D3A8),
  );

  static const burgundy = PieceColors(
    id: 'burgundy',
    name: 'Burgundy',
    whiteFill: Color(0xFFFBF3EE),
    whiteLine: Color(0xFF4A1F24),
    whiteAccent: Color(0xFFB5524A),
    blackFill: Color(0xFF5A1F2A),
    blackAccent: Color(0xFFE6C38A),
  );

  static const ocean = PieceColors(
    id: 'ocean',
    name: 'Ocean',
    whiteFill: Color(0xFFF1F6FA),
    whiteLine: Color(0xFF1D3B5A),
    whiteAccent: Color(0xFF3C86C4),
    blackFill: Color(0xFF1D3B5A),
    blackAccent: Color(0xFFA9D1F0),
  );

  static const all = [original, royal, onyx, emerald, burgundy, ocean];

  static PieceColors byId(String? id) =>
      all.firstWhere((c) => c.id == id, orElse: () => original);

  @override
  bool operator ==(Object other) => other is PieceColors && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
