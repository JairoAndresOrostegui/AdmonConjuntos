import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF0A3D62);
  static const Color primaryBright = Color(0xFF1E90FF);
  static const Color accent = Color(0xFFFFC300);
  static const Color accentSoft = Color(0xFFFFD966);
  static const Color neutral900 = Color(0xFF121212);
  static const Color neutral800 = Color(0xFF2C2C2C);
  static const Color neutral100 = Color(0xFFF5F5F5);
  static const Color white = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE0E0E0);
  static const Color textPrimary = neutral900;
  static const Color textSecondary = neutral800;
  static const Color textMuted = Color(0xFF5E5E5E);
  static const Color panel = white;
  static const Color inputFill = Color(0xFFFAFAFA);
  static const Color transparent = Color(0x00000000);
  static const Color heroOverlay = Color(0x260A3D62);
  static const Color primarySoft = Color(0x140A3D62);
  static const Color primarySurface = Color(0x140A3D62);
  static const Color primaryShadow = Color(0x120A3D62);
  static const Color neutral100Strong = Color(0xFFF8F8F8);
  static const Color whiteStrong = Color(0xFFFFFFFF);
  static const Color whiteSoft = Color(0xFFEDEDED);
  static const Color whiteMuted = Color(0xCCFFFFFF);
  static const Color whiteFaint = Color(0x1FFFFFFF);
  static const Color whiteLine = Color(0x3DFFFFFF);
  static const Color accentMild = Color(0x2EFFFFC3);
  static const Color inkMuted = Color(0xC7121212);

  static const Color midnight = primary;
  static const Color slate = neutral800;
  static const Color sky = primaryBright;
  static const Color aqua = accentSoft;
  static const Color mist = neutral100;
  static const Color ink = textPrimary;

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: accent,
      surface: white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: mist,
      canvasColor: mist,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 56,
          fontWeight: FontWeight.w800,
          height: 1.05,
          color: white,
        ),
        displayMedium: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w800,
          height: 1.1,
          color: white,
        ),
        headlineMedium: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, height: 1.6, color: textSecondary),
        bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: textMuted),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: primaryBright, width: 1.4),
        ),
      ),
    );
  }
}
