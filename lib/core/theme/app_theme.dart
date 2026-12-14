import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const Color surface = Color(0xFFFAFAFA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF3F4F6);
  static const Color cornerBlob = Color(0xFFFFF3C4);

  static const Color primary = Color(0xFFFFD233);
  static const Color primaryDark = Color(0xFFE5B818);
  static const Color accent = Color(0xFFD4382C);

  static const Color ink = Color(0xFF1C1C1E);
  static const Color inkMuted = Color(0xFF595F6E);
  static const Color border = Color(0xFFE8EAF0);
  static const Color success = Color(0xFF1E7E34);
  static const Color warning = Color(0xFFB26A00);
}

class AppTextStyles {
  AppTextStyles._();

  static TextStyle pageHeader(BuildContext context) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 22,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: 0.4,
      color: AppColors.ink,
    );
  }

  static TextStyle sectionTitle() {
    return GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
      color: AppColors.ink,
    );
  }

  static TextStyle cardTitle() {
    return GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
  }

  static TextStyle cardSubtitle() {
    return GoogleFonts.plusJakartaSans(
      fontSize: 12.5,
      height: 1.35,
      fontWeight: FontWeight.w500,
      color: AppColors.inkMuted,
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.surface,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.ink,
        secondary: AppColors.accent,
        onSecondary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(44, 44),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.5),
        ),
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.inkMuted,
          fontSize: 13.5,
        ),
      ),
    );
  }
}
