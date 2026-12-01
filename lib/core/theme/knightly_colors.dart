import 'dart:ui' show Color;

/// The Knightly brand palette.
///
/// Every colour used in the app should come from here so the visual identity
/// stays consistent and can be re-tuned in one place.
abstract final class KnightlyColors {
  // Brand core
  static const navy = Color(0xFF172638);
  static const navyDeep = Color(0xFF0F1A27);
  static const navySoft = Color(0xFF22344A);
  static const ivory = Color(0xFFF7F3EA);
  static const gold = Color(0xFFC8A96B);
  static const goldSoft = Color(0xFFE6D6B2);
  static const goldDeep = Color(0xFFA88A4E);
  static const slate = Color(0xFF536477);
  static const success = Color(0xFF4C9B75);

  // Neutrals
  static const surface = Color(0xFFFFFDF8);
  static const surfaceMuted = Color(0xFFF0EADD);
  static const outline = Color(0xFFE4DCCB);
  static const ink = navy;
  static const inkMuted = slate;
  static const inkFaint = Color(0xFF8C98A6);

  // Feedback
  static const danger = Color(0xFFB5524A);
  static const warning = Color(0xFFD69A3C);
}
