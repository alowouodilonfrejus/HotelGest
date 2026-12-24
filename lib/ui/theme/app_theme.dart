import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const night = Color(0xFF0B1F45);
  static const blue = Color(0xFF163A70);
  static const gold = Color(0xFFD9A520);
  static const goldLight = Color(0xFFF4C95D);
  static const background = Color(0xFFF5F7FA);
  static const text = Color(0xFF172033);
  static const muted = Color(0xFF718096);
  static const success = Color(0xFF16A36A);
  static const danger = Color(0xFFDC4545);
  static const border = Color(0xFFE4E9F0);

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: night,
      secondary: gold,
      surface: Colors.white,
      error: danger,
      onPrimary: Colors.white,
      onSecondary: text,
      onSurface: text,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      useMaterial3: true,
      fontFamily: 'Segoe UI',
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: text),
        headlineMedium: TextStyle(fontSize: 29, fontWeight: FontWeight.w700, color: text),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: text),
        labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: muted),
        bodyLarge: TextStyle(fontSize: 15, color: text),
        bodyMedium: TextStyle(fontSize: 14, color: text),
        bodySmall: TextStyle(fontSize: 12, color: muted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
