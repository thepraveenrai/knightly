import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'knightly_colors.dart';
import 'knightly_spacing.dart';

/// Builds the Knightly [ThemeData].
///
/// Typography pairs **Fraunces** (an elegant display serif, used for headlines)
/// with **Inter** (a clean UI sans, used for everything else).
abstract final class KnightlyTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: KnightlyColors.navy,
      onPrimary: KnightlyColors.ivory,
      primaryContainer: KnightlyColors.navySoft,
      onPrimaryContainer: KnightlyColors.ivory,
      secondary: KnightlyColors.gold,
      onSecondary: KnightlyColors.navy,
      secondaryContainer: KnightlyColors.goldSoft,
      onSecondaryContainer: KnightlyColors.navy,
      tertiary: KnightlyColors.success,
      onTertiary: Colors.white,
      error: KnightlyColors.danger,
      onError: Colors.white,
      surface: KnightlyColors.ivory,
      onSurface: KnightlyColors.ink,
      onSurfaceVariant: KnightlyColors.inkMuted,
      surfaceContainerLowest: KnightlyColors.surface,
      surfaceContainerLow: KnightlyColors.surface,
      surfaceContainer: KnightlyColors.surfaceMuted,
      surfaceContainerHigh: KnightlyColors.surfaceMuted,
      outline: KnightlyColors.outline,
      outlineVariant: KnightlyColors.outline,
    );

    final textTheme = _textTheme();

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KnightlyColors.ivory,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: KnightlyColors.ivory,
        foregroundColor: KnightlyColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: const CardThemeData(
        color: KnightlyColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.card,
          side: BorderSide(color: KnightlyColors.outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KnightlyColors.navy,
          foregroundColor: KnightlyColors.ivory,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          shape: const RoundedRectangleBorder(borderRadius: Radii.tile),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KnightlyColors.navy,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: KnightlyColors.outline, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          shape: const RoundedRectangleBorder(borderRadius: Radii.tile),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KnightlyColors.goldDeep,
          textStyle: textTheme.labelLarge,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: KnightlyColors.outline,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KnightlyColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.card),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KnightlyColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KnightlyColors.navy,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: KnightlyColors.ivory,
        ),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: Radii.tile),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  static TextTheme _textTheme() {
    TextStyle display(double size, FontWeight weight, {double height = 1.15}) =>
        GoogleFonts.fraunces(
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: -0.4,
          color: KnightlyColors.ink,
        );
    TextStyle ui(
      double size,
      FontWeight weight, {
      Color color = KnightlyColors.ink,
      double height = 1.4,
      double spacing = 0,
    }) => GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );

    return TextTheme(
      displayLarge: display(44, FontWeight.w600),
      displayMedium: display(36, FontWeight.w600),
      displaySmall: display(30, FontWeight.w600),
      headlineLarge: display(28, FontWeight.w600),
      headlineMedium: display(24, FontWeight.w600),
      headlineSmall: display(21, FontWeight.w600, height: 1.2),
      titleLarge: ui(18, FontWeight.w600, height: 1.3),
      titleMedium: ui(16, FontWeight.w600, height: 1.3),
      titleSmall: ui(14, FontWeight.w600, height: 1.3),
      bodyLarge: ui(16, FontWeight.w400, height: 1.5),
      bodyMedium: ui(14, FontWeight.w400, color: KnightlyColors.inkMuted),
      bodySmall: ui(12.5, FontWeight.w400, color: KnightlyColors.inkMuted),
      labelLarge: ui(15, FontWeight.w600, spacing: 0.1),
      labelMedium: ui(13, FontWeight.w600, spacing: 0.2),
      labelSmall: ui(11, FontWeight.w700, spacing: 1.1),
    );
  }
}
