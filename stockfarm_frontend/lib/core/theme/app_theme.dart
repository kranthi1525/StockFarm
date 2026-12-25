import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryGreen = Color(0xFF276B43);
  static const Color background = Color(0xFFF8F7EF);
  static const Color darkGreen = Color(0xFF243D2D);

  // New
  static const Color textMuted = Color(0xFF6B7A70);
  static const Color dotInactive = Color(0xFFD9DDD6);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryGreen,
    ),
  );
}