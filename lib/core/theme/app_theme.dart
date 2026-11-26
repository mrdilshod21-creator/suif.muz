import 'package:flutter/material.dart';

/// suiz.myz — Figma Dark Emerald Glass Dizayn Tizimi
class AppColors {
  AppColors._();

  static const Color scaffoldBg = Color(0xFF0C1110);
  static const Color surfaceCard = Color(0xFF15221E);
  static const Color mintAccent = Color(0xFFA6F4C5);
  static const Color activeRow = Color(0xFF223831);

  static const Color textPrimary = Color(0xFFF2F7F5);
  static const Color textSecondary = Color(0xFF9CB5AC);
  static const Color textMuted = Color(0xFF637D74);

  static const Color borderSubtle = Color(0xFF243B34);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color warning = Color(0xFFFFC857);
  static const Color starGold = Color(0xFFFFD166);
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkEmerald {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.mintAccent,
      onPrimary: AppColors.scaffoldBg,
      secondary: AppColors.activeRow,
      onSecondary: AppColors.textPrimary,
      surface: AppColors.surfaceCard,
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.scaffoldBg,
      cardColor: AppColors.surfaceCard,
      dividerColor: AppColors.borderSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xEE0E1614),
        selectedItemColor: AppColors.mintAccent,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceCard.withValues(alpha: 0.85),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mintAccent,
          foregroundColor: AppColors.scaffoldBg,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.scaffoldBg;
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.mintAccent;
          return AppColors.activeRow;
        }),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.mintAccent,
        inactiveTrackColor: AppColors.activeRow,
        thumbColor: AppColors.mintAccent,
        overlayColor: Color(0x33A6F4C5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCard,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.mintAccent, width: 1.5),
        ),
      ),
    );
  }
}
