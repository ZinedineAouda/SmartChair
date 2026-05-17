import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Ethereal Glass (SaaS / AI / Tech) Design Tokens - High-End Visual Design
  
  static const Color primaryTeal = Color(0xFFFFFFFF); // Pure White Foreground
  static const Color accentAmber = Color(0xFF6366F1); // Premium Indigo Accent
  
  static const Color backgroundLight = Color(0xFF050505); // Deepest OLED black
  static const Color cardWhite = Color(0xFF111111); // Dark inner core
  static const Color cardGlass = Color(0x80111111); 
  
  static const Color textPrimary = Color(0xFFFFFFFF); // Pure White
  static const Color secondarySlate = Color(0xFFA1A1AA); // Zinc 400
  
  static const Color badgeGreen = Color(0xFF10B981); // Emerald
  static const Color badgeOrange = Color(0xFFF59E0B); // Amber
  static const Color badgeRed = Color(0xFFEF4444); // Red

  // High-End Agency design uses massive squircle radii
  static const double radius = 32.0;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: backgroundLight,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: textPrimary,
        brightness: Brightness.dark,
        primary: textPrimary,
        secondary: accentAmber,
        surface: cardWhite,
        error: badgeRed,
        background: backgroundLight,
        onBackground: textPrimary,
        onSurface: textPrimary,
      ),
      textTheme: TextTheme(
        // Macro-Typography: Massive, wide geometric Grotesk typography
        displayLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -2.0),
        displayMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -1.5),
        displaySmall: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -1.0),
        headlineMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -1.0),
        titleLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.5),
        
        // Micro-Typography: Clean, highly legible sans
        labelLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: textPrimary, letterSpacing: 0.5),
        bodyLarge: GoogleFonts.plusJakartaSans(color: textPrimary, letterSpacing: 0.2, height: 1.6),
        bodyMedium: GoogleFonts.plusJakartaSans(color: secondarySlate, letterSpacing: 0.2, height: 1.6),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textPrimary,
        centerTitle: true,
        titleTextStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimary, fontSize: 18, letterSpacing: -0.5),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: Color(0x1AFFFFFF), width: 1), // White/10 hairline
        ),
        color: cardWhite,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: textPrimary,
          foregroundColor: backgroundLight,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100), // Fully rounded pills
          ),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, letterSpacing: 0.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0x1AFFFFFF), width: 1),
          foregroundColor: textPrimary,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100), // Fully rounded pills
          ),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, letterSpacing: 0.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x05FFFFFF),
        hintStyle: GoogleFonts.plusJakartaSans(color: secondarySlate),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Color(0x1AFFFFFF), width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Color(0x1AFFFFFF), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: textPrimary, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: backgroundLight,
        selectedItemColor: textPrimary,
        unselectedItemColor: secondarySlate,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 11),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500, fontSize: 11),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x1AFFFFFF),
        thickness: 1,
        space: 32,
      ),
    );
  }

  // Ethereal Glass uses soft, highly diffused ambient shadows for depth
  static List<BoxShadow> get ambientShadow => [
    const BoxShadow(
      color: Color(0x80000000), // Black with 50% opacity
      blurRadius: 40,
      offset: Offset(0, 20),
      spreadRadius: -10,
    ),
  ];
}