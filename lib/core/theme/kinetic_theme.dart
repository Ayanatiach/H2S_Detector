import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'kinetic_colors.dart';

/// The app's dark and light [ThemeData] (Kinetic Hazard Protocol).
///
/// Single source of truth: `app.dart` used to build its own copies while
/// tests checked this class, so the two could drift apart (OPEN-10).
class KineticTheme {
  KineticTheme._();

  // ── Dark Theme (OLED Kinetic Hazard Protocol) ─────────────────────────────
  static ThemeData get darkTheme {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: KineticColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: KineticColors.blazeOrange,
        secondary: KineticColors.electricCyan,
        surface: KineticColors.darkCard,
        error: KineticColors.dangerRed,
        onPrimary: Colors.white,
        onSurface: KineticColors.darkTextPrimary,
        outline: KineticColors.darkBorder,
      ),
      textTheme: _interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.barlowCondensed(
            color: KineticColors.darkTextPrimary, fontWeight: FontWeight.w900),
        headlineLarge: GoogleFonts.barlowCondensed(
            color: KineticColors.darkTextPrimary, fontWeight: FontWeight.w800),
        headlineMedium: GoogleFonts.barlowCondensed(
            color: KineticColors.darkTextPrimary, fontWeight: FontWeight.w700),
        labelLarge: GoogleFonts.jetBrainsMono(
            color: KineticColors.darkTextPrimary, letterSpacing: 1.5),
        bodyLarge: GoogleFonts.inter(color: KineticColors.darkTextPrimary),
        bodyMedium: GoogleFonts.inter(color: KineticColors.darkTextSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: KineticColors.darkBg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.barlowCondensed(
          color: KineticColors.darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        iconTheme: const IconThemeData(color: KineticColors.darkTextPrimary),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: KineticColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
              color: KineticColors.darkBorderSubtle, width: 0.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KineticColors.darkCard,
        contentTextStyle: GoogleFonts.inter(
            color: KineticColors.darkTextPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KineticColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: KineticColors.darkBorderSubtle,
        thickness: 0.5,
      ),
    );
  }

  // ── Light Theme (Industrial High-Contrast) ────────────────────────────────
  static ThemeData get lightTheme {
    final base = ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: KineticColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: KineticColors.blazeOrange,
        secondary: KineticColors.electricCyan,
        surface: KineticColors.lightCard,
        error: KineticColors.dangerRed,
        onPrimary: Colors.white,
        onSurface: KineticColors.lightTextPrimary,
        outline: KineticColors.lightBorder,
      ),
      textTheme: _interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.barlowCondensed(
            color: KineticColors.lightTextPrimary, fontWeight: FontWeight.w900),
        headlineLarge: GoogleFonts.barlowCondensed(
            color: KineticColors.lightTextPrimary, fontWeight: FontWeight.w800),
        headlineMedium: GoogleFonts.barlowCondensed(
            color: KineticColors.lightTextPrimary, fontWeight: FontWeight.w700),
        labelLarge: GoogleFonts.jetBrainsMono(
            color: KineticColors.lightTextPrimary, letterSpacing: 1.5),
        bodyLarge: GoogleFonts.inter(color: KineticColors.lightTextPrimary),
        bodyMedium: GoogleFonts.inter(color: KineticColors.lightTextSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: KineticColors.lightCanvas,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.barlowCondensed(
          color: KineticColors.lightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        iconTheme: const IconThemeData(color: KineticColors.lightTextPrimary),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: KineticColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
              color: KineticColors.lightBorderSubtle, width: 0.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KineticColors.lightCard,
        contentTextStyle: GoogleFonts.inter(
            color: KineticColors.lightTextPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KineticColors.lightCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: KineticColors.lightBorderSubtle,
        thickness: 0.5,
      ),
    );
  }
}

/// Applies Inter to every style of [t].
///
/// `GoogleFonts.interTextTheme` returns Flutter's `material.dart` TextTheme,
/// which is a different type from material_ui's TextTheme, so it can't be
/// passed to material_ui's ThemeData. Mapping each TextStyle keeps the type.
TextTheme _interTextTheme(TextTheme t) {
  TextStyle? f(TextStyle? s) => GoogleFonts.inter(textStyle: s);
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}
