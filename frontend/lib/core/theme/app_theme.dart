import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Scaler x Wispr Flow ("India Runs on Voice") Editorial Palette
  static const Color primaryTeal = Color(0xFF034F46);      // Wispr Deep Forest Emerald
  static const Color secondaryIndigo = Color(0xFF0041CA);  // Scaler Electric Cobalt
  static const Color accentAmber = Color(0xFFF5A623);      // Golden Amber
  static const Color saffronGlow = Color(0xFFFF6F00);      // Saffron Energy
  static const Color errorCoral = Color(0xFFD32F2F);       // Alert Coral
  static const Color surfaceWarm = Color(0xFFFFFFEB);      // Wispr Warm Cream Paper
  static const Color surfaceCream2 = Color(0xFFF6F6E0);    // Secondary Cream Surface
  static const Color inkDark = Color(0xFF1A1A1A);          // Crisp Ink
  static const Color inkMuted = Color(0xFF4A4A43);         // Muted Ink

  // 5 Bharat Track Pastels
  static const Color trackCivic = Color(0xFFF0D7FF);
  static const Color trackHealthcare = Color(0xFFFFD6F4);
  static const Color trackEducation = Color(0xFFE3ECFF);
  static const Color trackBusiness = Color(0xFFFFE2BF);
  static const Color trackAccess = Color(0xFFD6F0E0);

  // High contrast accessible colors
  static const Color highContrastYellow = Color(0xFFFFEA00);
  static const Color highContrastDark = Color(0xFF000000);

  static ThemeData lightTheme({bool highContrast = false, double textScale = 1.0}) {
    if (highContrast) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: const ColorScheme.light(
          primary: Colors.black,
          onPrimary: Colors.white,
          secondary: Colors.black,
          surface: Colors.white,
          onSurface: Colors.black,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.black, width: 3),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: surfaceWarm,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        bodyColor: inkDark,
        displayColor: inkDark,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryTeal,
        primary: primaryTeal,
        secondary: secondaryIndigo,
        tertiary: accentAmber,
        surface: Colors.white,
        onSurface: inkDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryTeal,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.white),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceCream2,
        selectedColor: trackAccess,
        labelStyle: const TextStyle(color: inkDark, fontWeight: FontWeight.w600, fontSize: 12),
        side: const BorderSide(color: Color(0xFFC8C7B0), width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(88, 54),
          elevation: 2,
          shadowColor: primaryTeal.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryTeal,
          side: const BorderSide(color: primaryTeal, width: 1.8),
          minimumSize: const Size(88, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 1.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFD5D4BE), width: 1.3),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(color: inkMuted, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: Color(0xFF6B6B60)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFC8C7B0), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFC8C7B0), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryTeal, width: 2.2),
        ),
      ),
    );
  }

  static ThemeData darkTheme({bool highContrast = false, double textScale = 1.0}) {
    if (highContrast) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: highContrastYellow,
          onPrimary: Colors.black,
          secondary: highContrastYellow,
          surface: Color(0xFF101010),
          onSurface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: highContrastYellow,
          elevation: 2,
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Colors.black,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: highContrastYellow, width: 3),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF091412),
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        bodyColor: const Color(0xFFF1F5F2),
        displayColor: Colors.white,
      ),
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.dark,
        seedColor: primaryTeal,
        primary: const Color(0xFF2DD4BF),
        secondary: const Color(0xFF60A5FA),
        tertiary: accentAmber,
        surface: const Color(0xFF10211D),
        onSurface: const Color(0xFFF1F5F2),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0D1B18),
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2DD4BF),
          foregroundColor: const Color(0xFF06201B),
          minimumSize: const Size(88, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF2DD4BF),
          side: const BorderSide(color: Color(0xFF2DD4BF), width: 1.6),
          minimumSize: const Size(88, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        color: const Color(0xFF10211D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: primaryTeal.withValues(alpha: 0.35), width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF132924),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryTeal.withValues(alpha: 0.4), width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryTeal.withValues(alpha: 0.4), width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 2),
        ),
      ),
    );
  }
}
