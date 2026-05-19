import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CivicColors {
  static const ink = Color(0xFF17211F);
  static const muted = Color(0xFF66736F);
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF3F7F4);
  static const green = Color(0xFF147A4D);
  static const teal = Color(0xFF0F766E);
  static const amber = Color(0xFFF4B942);
  static const red = Color(0xFFD94D45);
  static const blue = Color(0xFF3F6FB5);
}

ThemeData buildCivicTheme({bool isDark = false}) {
  final baseTheme = isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  
  final scheme = ColorScheme.fromSeed(
    seedColor: CivicColors.green,
    primary: CivicColors.green,
    secondary: CivicColors.teal,
    brightness: isDark ? Brightness.dark : Brightness.light,
  );

  final textTheme = GoogleFonts.interTextTheme(baseTheme.textTheme);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: isDark ? null : CivicColors.background,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? null : CivicColors.background,
      foregroundColor: isDark ? Colors.white : CivicColors.ink,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: isDark ? Colors.white : CivicColors.ink,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.1) 
              : Colors.black.withValues(alpha: 0.06)
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.1) 
              : Colors.black.withValues(alpha: 0.08)
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.1) 
              : Colors.black.withValues(alpha: 0.08)
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: CivicColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
  );
}
