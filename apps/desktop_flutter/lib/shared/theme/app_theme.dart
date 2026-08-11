import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const background = Color(0xFFF5F0E3);
  static const backgroundAlt = Color(0xFFE8DFC7);
  static const card = Color(0xFFFFFBF3);
  static const cardAlt = Color(0xFFF6EEDC);
  static const foreground = Color(0xFF243126);
  static const muted = Color(0xFF68735F);
  static const accent = Color(0xFF355C3A);
  static const accentStrong = Color(0xFF24452A);
  static const accentSoft = Color(0xFFD9E5D3);
  static const soil = Color(0xFF866247);
  static const soilSoft = Color(0xFFE8D7C8);
  static const line = Color(0x3A355C3A);

  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        primary: accent,
        secondary: accentStrong,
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
        selectedIconTheme: IconThemeData(color: accent),
        selectedLabelTextStyle: TextStyle(
          color: accent,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        unselectedIconTheme: IconThemeData(color: muted),
        unselectedLabelTextStyle: TextStyle(color: muted, letterSpacing: 0),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFFFBF7EE),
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
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: muted,
          side: const BorderSide(color: line),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      tabBarTheme: const TabBarTheme(
        labelColor: accent,
        unselectedLabelColor: muted,
        indicatorColor: accent,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
        unselectedLabelStyle: TextStyle(letterSpacing: 0),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(Color(0xFFF3EAD7)),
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
