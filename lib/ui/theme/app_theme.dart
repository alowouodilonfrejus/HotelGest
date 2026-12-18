import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const ink = Color(0xFF183A43);
  static const lagoon = Color(0xFF0E7786);
  static const sand = Color(0xFFF6F2E9);
  static const coral = Color(0xFFE27D60);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: lagoon, surface: sand);
    return ThemeData(
      colorScheme: scheme.copyWith(primary: ink, secondary: coral),
      scaffoldBackgroundColor: sand,
      useMaterial3: true,
      fontFamily: 'Segoe UI',
      inputDecorationTheme:
          const InputDecorationTheme(border: OutlineInputBorder()),
      cardTheme: const CardThemeData(margin: EdgeInsets.zero, elevation: 0),
    );
  }
}
