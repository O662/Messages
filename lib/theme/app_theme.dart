import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color _seed = Color(0xFF5B5BD6);

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF4F4F8),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      backgroundColor: Color(0xFFF4F4F8),
      surfaceTintColor: Color(0xFFF4F4F8),
      foregroundColor: Color(0xFF111122),
      titleTextStyle: TextStyle(
        color: Color(0xFF111122),
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      space: 0,
      thickness: 0.5,
      color: Color(0xFFE0E0EA),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: Color(0xFFAAAAAA)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF5B5BD6),
      foregroundColor: Colors.white,
      elevation: 3,
      shape: CircleBorder(),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    ),
  );

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF0D0D14),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      backgroundColor: Color(0xFF0D0D14),
      surfaceTintColor: Color(0xFF0D0D14),
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: const Color(0xFF1C1C28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      space: 0,
      thickness: 0.5,
      color: Color(0xFF2A2A3A),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1C1C28),
      hintStyle: const TextStyle(color: Color(0xFF666680)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF7878F0),
      foregroundColor: Colors.white,
      elevation: 3,
      shape: CircleBorder(),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    ),
  );
}

// Shared color constants used across widgets
class AppColors {
  AppColors._();

  static const List<Color> avatarPalette = [
    Color(0xFF6B73FF),
    Color(0xFF00C4CC),
    Color(0xFF7FBA44),
    Color(0xFFFF6B6B),
    Color(0xFFFFB347),
    Color(0xFF9B59B6),
    Color(0xFF26C9A0),
    Color(0xFFE91E7A),
  ];

  static const Color smsBadge = Color(0xFF4A90D9);
  static const Color mmsBadge = Color(0xFFE8873A);
  static const Color rcsBadge = Color(0xFF35B87A);

  static Color avatarFor(String name) {
    final hash = name.codeUnits.fold(0, (a, b) => a + b);
    return avatarPalette[hash % avatarPalette.length];
  }
}
