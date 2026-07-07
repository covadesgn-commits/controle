import 'package:flutter/material.dart';

class AppColors {
  // Primary Action Color
  static const Color primary = Color.fromARGB(255, 234, 86, 84);
  
  // Backgrounds
  static const Color background = Color(0xFFF3F3F5);
  static const Color white = Colors.white;
  
  // Text Colors
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF9CA3AF);
  
  // Borders
  static const Color border = Color(0xFFE5E7EB);
  
  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);

  // Keep light-only behavior for consistent UI and cheaper rebuild logic.
  static Color getBackgroundColor(BuildContext context) => background;
  static Color getSurfaceColor(BuildContext context) => white;
  static Color getTextPrimaryColor(BuildContext context) => textPrimary;
  static Color getTextSecondaryColor(BuildContext context) => textSecondary;
  static Color getBorderColor(BuildContext context) => border;
}
