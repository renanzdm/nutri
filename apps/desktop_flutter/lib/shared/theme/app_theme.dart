import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  // Brand palette inspired by the reference: forest green, black and antique gold.
  static const background = Color(0xFF080B08);
  static const backgroundAlt = Color(0xFF101A12);
  static const card = Color(0xFF122017);
  static const cardAlt = Color(0xFF1C2D1E);
  static const foreground = Color(0xFFF4E8CD);
  static const muted = Color(0xFFB9AD91);
  static const accent = Color(0xFFB88A2C);
  static const accentStrong = Color(0xFFD3A849);
  static const accentSoft = Color(0xFF3A321D);
  static const gold = Color(0xFFC69A3B);
  static const goldStrong = Color(0xFFE0B75B);
  static const goldSoft = Color(0xFF3A3019);
  static const soil = Color(0xFF756044);
  static const soilSoft = Color(0xFF30291B);
  static const line = Color(0x665D713F);

  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        primary: gold,
        onPrimary: Color(0xFF181207),
        secondary: accent,
        onSecondary: Color(0xFF181207),
        tertiary: accentStrong,
        surface: card,
      ),
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        titleLarge: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        titleMedium: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        bodyLarge: TextStyle(color: muted, height: 1.45, letterSpacing: 0),
        bodyMedium: TextStyle(color: muted, height: 1.4, letterSpacing: 0),
        bodySmall: TextStyle(color: muted, height: 1.35, letterSpacing: 0),
        labelSmall: TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        labelMedium: TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
      cardTheme: const CardTheme(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
          side: BorderSide(color: line),
        ),
        color: card,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: accentSoft,
        selectedIconTheme: IconThemeData(color: goldStrong),
        selectedLabelTextStyle: TextStyle(
          color: goldStrong,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        unselectedIconTheme: IconThemeData(color: muted),
        unselectedLabelTextStyle: TextStyle(color: muted, letterSpacing: 0),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFF0F1811),
        isDense: true,
        labelStyle: TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: Color(0xFF181207),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: goldStrong,
          side: const BorderSide(color: gold),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      tabBarTheme: const TabBarTheme(
        labelColor: goldStrong,
        unselectedLabelColor: muted,
        indicatorColor: gold,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          fontSize: 14,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          fontSize: 14,
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(cardAlt),
        dataRowColor: WidgetStatePropertyAll(card),
        headingTextStyle: TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
        dataTextStyle: TextStyle(color: foreground, fontSize: 13),
        dividerThickness: 0.6,
      ),
    );
  }
}
