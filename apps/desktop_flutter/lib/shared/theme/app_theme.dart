import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  // Brand palette inspired by the reference: forest green, black and antique gold.
  static const background = Color(0xFFF5F1E8);
  static const backgroundAlt = Color(0xFFEEE8D9);
  static const card = Color(0xFFFFFCF5);
  static const cardAlt = Color(0xFFE9E2D3);
  static const foreground = Color(0xFF123E34);
  static const muted = Color(0xFF64716D);
  static const accent = Color(0xFFB8872A);
  static const accentStrong = Color(0xFFCB982F);
  static const accentSoft = Color(0xFFE8D7AD);
  static const gold = Color(0xFFB8872A);
  static const goldStrong = Color(0xFFB8872A);
  static const goldSoft = Color(0xFFE8D7AD);
  static const soil = Color(0xFF0E5142);
  static const soilSoft = Color(0xFF0E5142);
  static const line = Color(0x332C5B4D);

  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        primary: gold,
        onPrimary: Colors.white,
        secondary: accent,
        onSecondary: Colors.white,
        tertiary: accentStrong,
        surface: card,
      ),
      useMaterial3: true,
      splashFactory: NoSplash.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.fuchsia: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.iOS: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.linux: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.macOS: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.windows: _NoAnimationPageTransitionsBuilder(),
        },
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 32,
          letterSpacing: 0,
        ),
        titleLarge: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 24,
          letterSpacing: 0,
        ),
        titleMedium: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 19,
          letterSpacing: 0,
        ),
        bodyLarge: TextStyle(
          color: muted,
          fontSize: 18,
          height: 1.45,
          letterSpacing: 0,
        ),
        bodyMedium: TextStyle(
          color: muted,
          fontSize: 16,
          height: 1.4,
          letterSpacing: 0,
        ),
        bodySmall: TextStyle(
          color: muted,
          fontSize: 14,
          height: 1.35,
          letterSpacing: 0,
        ),
        labelSmall: TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: 1.2,
        ),
        labelMedium: TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
          fontSize: 15,
          letterSpacing: 1.0,
        ),
      ),
      cardTheme: const CardThemeData(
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
        indicatorColor: Color(0xFFFFFCF5),
        selectedIconTheme: IconThemeData(color: goldStrong),
        selectedLabelTextStyle: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 20,
          letterSpacing: 0,
        ),
        unselectedIconTheme: IconThemeData(color: Colors.white70),
        unselectedLabelTextStyle:
            TextStyle(color: Colors.white70, fontSize: 20, letterSpacing: 0),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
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
          foregroundColor: Colors.white,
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
      tabBarTheme: const TabBarThemeData(
        labelColor: goldStrong,
        unselectedLabelColor: muted,
        indicatorColor: gold,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          fontSize: 16,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          fontSize: 16,
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(cardAlt),
        dataRowColor: WidgetStatePropertyAll(card),
        headingTextStyle: TextStyle(
          color: muted,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
        dataTextStyle: TextStyle(color: foreground, fontSize: 15),
        dividerThickness: 0.6,
      ),
    );
  }
}

class _NoAnimationPageTransitionsBuilder extends PageTransitionsBuilder {
  const _NoAnimationPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}
