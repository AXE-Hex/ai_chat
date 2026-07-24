import 'package:flutter/material.dart';

abstract final class AppTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xff6ee7b7),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xff0b1120),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    cardTheme: const CardThemeData(elevation: 0, color: Color(0xff151e2e)),
  );
}
