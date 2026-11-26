import 'package:flutter/material.dart';
import 'app_colors.dart';

export 'app_colors.dart';
export 'app_theme.dart';

/// Standard spacing scale for CoVaDeS mobile layouts.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: xl, vertical: lg);
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(md);
}

/// Standard corner radii for CoVaDeS components.
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 999.0;

  static BorderRadius get smBorder => BorderRadius.circular(sm);
  static BorderRadius get mdBorder => BorderRadius.circular(md);
  static BorderRadius get lgBorder => BorderRadius.circular(lg);
  static BorderRadius get xlBorder => BorderRadius.circular(xl);
  static BorderRadius get xxlBorder => BorderRadius.circular(xxl);
  static BorderRadius get pillBorder => BorderRadius.circular(pill);
}

/// Shared micro-animation durations and curves.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration stagger = Duration(milliseconds: 45);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeInOutCubic;
}

/// Centralized card, pill, and subtle elevation styles (no heavy shadows, no purple/blue gradients).
class AppDecorations {
  AppDecorations._();

  static List<BoxShadow> subtleShadow(BuildContext context) {
    if (AppColors.isDark(context)) return const [];
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ];
  }

  static BoxDecoration surfaceCard(
    BuildContext context, {
    double radius = AppRadius.lg,
    bool withShadow = true,
    Color? borderColor,
    Color? backgroundColor,
  }) {
    return BoxDecoration(
      color: backgroundColor ?? AppColors.getCardColor(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? AppColors.getBorderColor(context),
      ),
      boxShadow: withShadow ? subtleShadow(context) : const [],
    );
  }

  static BoxDecoration primaryTintedCard(
    BuildContext context, {
    double radius = AppRadius.xl,
  }) {
    return BoxDecoration(
      color: AppColors.getPrimaryTintColor(context, lightOpacity: 0.08, darkOpacity: 0.16),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: AppColors.primary.withValues(alpha: AppColors.isDark(context) ? 0.35 : 0.22),
      ),
    );
  }

  static BoxDecoration pillSearch(BuildContext context) {
    return BoxDecoration(
      color: AppColors.getSurfaceColor(context),
      borderRadius: AppRadius.pillBorder,
      border: Border.all(color: AppColors.getBorderColor(context)),
      boxShadow: subtleShadow(context),
    );
  }
}
