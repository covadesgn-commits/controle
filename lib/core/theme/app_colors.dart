import 'package:flutter/material.dart';

class AppColors {
  // ==========================================
  // Charte Graphique Officielle CoVaDeS (#538D22)
  // ==========================================
  
  /// Couleur principale officielle : Vert naturel (RGB: 83, 141, 34)
  static const Color primary = Color(0xFF538D22);

  /// Nuances officielles autorisées :
  static const Color primaryLighter = Color(0xFFC8E5A9); // Plus clair
  static const Color primaryLight   = Color(0xFF9CCC65); // Clair
  static const Color primaryDark    = Color(0xFF3E6E18); // Plus foncé
  static const Color primaryDarker  = Color(0xFF2E5212); // Très foncé
  static const Color primaryDarkest = Color(0xFF1F360D); // Presque noir

  // Couleurs majeures du mode clair : Vert uni (#538D22) et Blanc (#FFFFFF)
  static const Color background = Colors.white;
  static const Color white = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF6F8F4);

  // Couleurs du mode sombre : Thème épuré sans néon ni glow
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceSubtle = Color(0xFF1A1E18);
  static const Color darkCard = Color(0xFF252525);
  static const Color darkBorder = Color(0xFF333333);
  static const Color darkTextPrimary = Color(0xFFF9FAFB);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color darkTextHint = Color(0xFF6B7280);

  // Text Colors (Mode clair)
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF9CA3AF);
  
  // Borders (Mode clair)
  static const Color border = Color(0xFFE5E7EB);
  
  // Status Colors (sémantiques)
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3E6E18);

  // Getters dynamiques respectant le mode clair / sombre du contexte
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color getBackgroundColor(BuildContext context) =>
      isDark(context) ? darkBackground : background;

  static Color getSurfaceColor(BuildContext context) =>
      isDark(context) ? darkSurface : white;

  static Color getSubtleSurfaceColor(BuildContext context) =>
      isDark(context) ? darkSurfaceSubtle : surfaceSubtle;

  static Color getCardColor(BuildContext context) =>
      isDark(context) ? darkCard : white;

  static Color getTextPrimaryColor(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color getTextSecondaryColor(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textSecondary;

  static Color getTextHintColor(BuildContext context) =>
      isDark(context) ? darkTextHint : textHint;

  static Color getBorderColor(BuildContext context) =>
      isDark(context) ? darkBorder : border;

  static Color getPrimaryTintColor(BuildContext context, {double lightOpacity = 0.08, double darkOpacity = 0.16}) =>
      primary.withValues(alpha: isDark(context) ? darkOpacity : lightOpacity);
}
