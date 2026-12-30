import 'package:flutter/material.dart';

class AppColors {
  static const Color headerYellow = Color(0xFFF8CB46);
  static const Color headerYellowSoft = Color(0xFFFFF4CC);
  static const Color primaryGreen = Color(0xFF0C831F);
  static const Color primaryGreenBright = Color(0xFF1DB954);
  static const Color softGreenBg = Color(0xFFEAF7ED);
  static const Color darkGreenBg = Color(0xFF0E2916);

  static const Color lightBg = Color(0xFFF5F6F8);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE6E8EC);
  static const Color lightText = Color(0xFF1A1D1F);
  static const Color lightMuted = Color(0xFF6F767E);

  // Pure-Black OLED Night Runway Palette
  static const Color darkBg = Color(0xFF000000);
  static const Color darkCard = Color(0xFF111317);
  static const Color darkCardElevated = Color(0xFF191C22);
  static const Color darkBorder = Color(0xFF252A33);
  static const Color darkText = Color(0xFFF4F6F8);
  static const Color darkMuted = Color(0xFF9AA1AC);

  static const Color dangerRed = Color(0xFFD93025);
  static const Color dangerRedSoft = Color(0xFFFDECEB);
  static const Color dangerRedDark = Color(0xFF331414);
  static const Color warningAmber = Color(0xFFE69500);
}

extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bgColor => isDark ? AppColors.darkBg : AppColors.lightBg;
  Color get cardColor => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get elevatedColor =>
      isDark ? AppColors.darkCardElevated : AppColors.lightBg;
  Color get borderColor => isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get textColor => isDark ? AppColors.darkText : AppColors.lightText;
  Color get mutedColor => isDark ? AppColors.darkMuted : AppColors.lightMuted;
  Color get greenAccent =>
      isDark ? AppColors.primaryGreenBright : AppColors.primaryGreen;
  Color get softGreen =>
      isDark ? AppColors.darkGreenBg : AppColors.softGreenBg;
  Color get softDanger =>
      isDark ? AppColors.dangerRedDark : AppColors.dangerRedSoft;
  Color get headerStripBg =>
      isDark ? AppColors.darkCardElevated : AppColors.headerYellowSoft;
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryGreen,
        brightness: Brightness.light,
        primary: AppColors.primaryGreen,
        secondary: AppColors.headerYellow,
        surface: AppColors.lightCard,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.headerYellow,
        foregroundColor: AppColors.lightText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.lightText,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.6),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryGreenBright,
        brightness: Brightness.dark,
        primary: AppColors.primaryGreenBright,
        secondary: AppColors.headerYellow,
        surface: AppColors.darkCard,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkCard,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.darkText,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCardElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.headerYellow, width: 1.6),
        ),
      ),
    );
  }
}