import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF16324F);
  static const Color primaryDark = Color(0xFF0B1F33);
  static const Color primaryBright = Color(0xFF2563A6);
  static const Color accent = Color(0xFF0F766E);
  static const Color accentSoft = Color(0xFFDDF3EF);
  static const Color warning = Color(0xFFD99A25);
  static const Color danger = Color(0xFFB42318);
  static const Color neutral900 = Color(0xFF17212B);
  static const Color neutral800 = Color(0xFF263442);
  static const Color neutral700 = Color(0xFF445568);
  static const Color neutral500 = Color(0xFF718096);
  static const Color neutral200 = Color(0xFFDCE3EA);
  static const Color neutral100 = Color(0xFFF2F5F8);
  static const Color canvas = Color(0xFFF6F8FB);
  static const Color white = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = neutral900;
  static const Color textSecondary = neutral700;
  static const Color textMuted = neutral500;
  static const Color panel = white;
  static const Color inputFill = Color(0xFFF8FAFC);
  static const Color transparent = Color(0x00000000);
  static const Color heroOverlay = Color(0x2616324F);
  static const Color primarySoft = Color(0xFFE8EFF7);
  static const Color primarySurface = Color(0xFFF0F5FA);
  static const Color primaryShadow = Color(0x1416324F);
  static const Color neutral100Strong = Color(0xFFF8FAFC);
  static const Color whiteStrong = white;
  static const Color whiteSoft = Color(0xFFEAF0F5);
  static const Color whiteMuted = Color(0xD9FFFFFF);
  static const Color whiteFaint = Color(0x1FFFFFFF);
  static const Color whiteLine = Color(0x33FFFFFF);
  static const Color accentMild = Color(0x2E0F766E);
  static const Color inkMuted = Color(0xC717212B);

  static const Color midnight = primary;
  static const Color slate = neutral700;
  static const Color sky = primaryBright;
  static const Color aqua = accent;
  static const Color mist = canvas;
  static const Color ink = textPrimary;

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: primary,
      onPrimary: white,
      primaryContainer: primarySoft,
      onPrimaryContainer: primaryDark,
      secondary: accent,
      onSecondary: white,
      secondaryContainer: accentSoft,
      onSecondaryContainer: Color(0xFF064E48),
      error: danger,
      surface: white,
      onSurface: textPrimary,
      outline: border,
      outlineVariant: neutral200,
      shadow: primaryShadow,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      visualDensity: VisualDensity.standard,
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displayLarge: const TextStyle(
          fontSize: 52,
          fontWeight: FontWeight.w700,
          height: 1.08,
          letterSpacing: -1.4,
          color: white,
        ),
        displayMedium: const TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w700,
          height: 1.12,
          letterSpacing: -1,
          color: white,
        ),
        headlineMedium: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: -0.5,
          color: textPrimary,
        ),
        headlineSmall: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        titleLarge: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          height: 1.3,
          color: textPrimary,
        ),
        titleMedium: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          height: 1.55,
          color: textSecondary,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: textSecondary,
        ),
        labelLarge: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
        labelMedium: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textMuted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: white,
        foregroundColor: textPrimary,
        surfaceTintColor: transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        shape: Border(bottom: BorderSide(color: border)),
      ),
      cardTheme: CardThemeData(
        color: panel,
        surfaceTintColor: transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: const TextStyle(color: textMuted),
        hintStyle: const TextStyle(color: textMuted),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryBright, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: const BorderSide(color: neutral200),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: primarySurface,
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: white,
        surfaceTintColor: transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: primaryDark,
        contentTextStyle: const TextStyle(color: white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
    );
  }
}
