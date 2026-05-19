import 'package:flutter/material.dart';

abstract class AppColors {
  // Brand Colors - Modern & Vibrant
  static const primaryGreen = Color(0xFF2ECC71); // Emerald Green
  static const primaryBlue = Color(0xFF3498DB); // Peter River Blue (Restored)
  static const primaryDark = Color(0xFF27AE60);
  static const primaryLight = Color(0xFFD5F5E3);
  
  static const accentBlue = Color(0xFF3498DB); 
  static const accentYellow = Color(0xFFF1C40F); 
  static const accentOrange = Color(0xFFE67E22); 
  static const accentRed = Color(0xFFE74C3C); 

  // Backgrounds & Surfaces
  static const background = Color(0xFFF8FAFB);
  static const surface = Colors.white;
  static const cardBackground = Colors.white;
  static const borderLight = Color(0xFFDDE5ED); // Restored
  
  // Text Colors
  static const textPrimary = Color(0xFF2C3E50); 
  static const textSecondary = Color(0xFF7F8C8D); 
  static const textMuted = Color(0xFFBDC3C7); 
  
  // Feedback Colors
  static const success = Color(0xFF27AE60);
  static const warning = Color(0xFFF39C12);
  static const error = Color(0xFFC0392B);
  
  // Gradients
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2ECC71), Color(0xFF1ABC9C)],
  );
  
  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white70, Colors.white30],
  );

  static const darkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2C3E50), Color(0xFF34495E)],
  );
}
