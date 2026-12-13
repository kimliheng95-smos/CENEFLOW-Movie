import 'package:flutter/material.dart';

class CineflowTheme {
  CineflowTheme._();

  // Distinct CINEFLOW Midnight-Indigo + Electric Coral + Champagne Gold palette
  static const Color bgPrimary = Color(0xFF090B14);
  static const Color bgSurface = Color(0xFF121728);
  static const Color bgElevated = Color(0xFF1B2238);
  static const Color borderGlass = Color(0xFF283252);

  static const Color accentCrimson = Color(0xFFFF2E54);
  static const Color accentCoralDeep = Color(0xFFD91448);
  static const Color accentViolet = Color(0xFF7C3AED);
  static const Color accentGold = Color(0xFFFBBF24);
  static const Color accentCyan = Color(0xFF22D3EE);
  static const Color couplePink = Color(0xFFF472B6);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color stateSuccess = Color(0xFF10B981);
  static const Color stateDanger = Color(0xFFEF4444);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentCrimson, accentCoralDeep],
  );

  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgPrimary,
        primaryColor: accentCrimson,
        colorScheme: const ColorScheme.dark(
          primary: accentCrimson,
          secondary: accentGold,
          surface: bgSurface,
          error: stateDanger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgPrimary,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: bgSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: borderGlass),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: bgSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderGlass),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderGlass),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accentCrimson, width: 1.5),
          ),
          labelStyle: const TextStyle(color: textSecondary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accentCrimson,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      );
}
