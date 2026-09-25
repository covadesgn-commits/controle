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

  // Dégradé officiel de la marque (remplace les anciens dégradés rouges)
  static const List<Color> brandGradient = [
    primary,
    primaryLight,
  ];

  // Couleurs majeures de l'application : Vert naturel (#538D22) et Blanc (#FFFFFF)
  static const Color background = Colors.white;
  static const Color white = Colors.white;

  // Text Colors
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF9CA3AF);
  
  // Borders
  static const Color border = Color(0xFFE5E7EB);
  
  // Status Colors (sémantiques)
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);

  // Getters garantissant un fond blanc pur et net dans toute l'application
  static Color getBackgroundColor(BuildContext context) => Colors.white;
  static Color getSurfaceColor(BuildContext context) => Colors.white;
  static Color getTextPrimaryColor(BuildContext context) => textPrimary;
  static Color getTextSecondaryColor(BuildContext context) => textSecondary;
  static Color getBorderColor(BuildContext context) => border;
}
