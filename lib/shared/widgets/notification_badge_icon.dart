import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/notifications_provider.dart';
import '../../core/theme/app_colors.dart';

/// Bouton d'icône de notification avec badge d'incrémentation dynamique.
/// Réactif : surveille en temps réel les notifications non lues de l'utilisateur connecté.
class NotificationBadgeIcon extends ConsumerWidget {
  final VoidCallback? onTap;
  final String? targetRoute;
  final IconData icon;
  final Color? iconColor;
  final Color? badgeColor;
  final double iconSize;
  final bool inCircleContainer;
  final Color? backgroundColor;

  const NotificationBadgeIcon({
    super.key,
    this.onTap,
    this.targetRoute,
    this.icon = Icons.notifications_none_rounded,
    this.iconColor,
    this.badgeColor,
    this.iconSize = 22.0,
    this.inCircleContainer = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final iconWidget = Badge.count(
      count: unreadCount,
      isLabelVisible: unreadCount > 0,
      backgroundColor: badgeColor ?? AppColors.primary,
      textColor: Colors.white,
      textStyle: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor ?? AppColors.getTextPrimaryColor(context),
      ),
    );

    void handlePress() {
      if (onTap != null) {
        onTap!();
      } else if (targetRoute != null) {
        context.push(targetRoute!);
      }
    }

    if (inCircleContainer) {
      return Container(
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.getSurfaceColor(context),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: iconWidget,
          onPressed: handlePress,
          tooltip: unreadCount > 0
              ? '$unreadCount notification(s) non lue(s)'
              : 'Notifications',
        ),
      );
    }

    return IconButton(
      icon: iconWidget,
      onPressed: handlePress,
      tooltip: unreadCount > 0
          ? '$unreadCount notification(s) non lue(s)'
          : 'Notifications',
    );
  }
}
