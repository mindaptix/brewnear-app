import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  // Sky glass design tokens (data-design="sky")
  static const Color brand = Color(0xFF1E7BE6);
  static const Color brandDeep = Color(0xFF1662BD);
  static const Color brandSoft = Color(0xFFE3F0FD);
  static const Color brandTint = Color(0xFFF2F8FF);

  static const Color esp = Color(0xFF0F1B2D);
  static const Color ink = Color(0xFF0F1B2D);
  static const Color ink2 = Color(0xFF4A5A70);
  static const Color muted = Color(0xFF7D8BA0);
  static const Color line = Color(0xFFDCE8F5);
  static const Color canvas = Color(0xFFEEF6FF);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color ok = Color(0xFF1F9D6B);
  static const Color okBg = Color(0xFFDDF2E8);
  static const Color pink = Color(0xFFE5487A);

  // Kind colors
  static const Color coffee = Color(0xFFE07A2E);
  static const Color coffeeBg = Color(0xFFFCEBDC);
  static const Color chai = Color(0xFFB4562B);
  static const Color chaiBg = Color(0xFFF7E1D3);
  static const Color lunch = Color(0xFF2F8F6B);
  static const Color lunchBg = Color(0xFFDDF2E8);
  static const Color walk = Color(0xFF3B6FD8);
  static const Color walkBg = Color(0xFFE2EBFB);

  // Category pill colors
  static const Color amber = Color(0xFFF59E0B);
  static const Color violet = Color(0xFF7C5CFF);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFE5484D);

  // Shadows
  static Color cardShadow = const Color(0xFF1E3C6E).withValues(alpha: 0.12);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.brand,
        primary: AppColors.brand,
        surface: AppColors.surface,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.ink,
      ),
    );
  }
}
