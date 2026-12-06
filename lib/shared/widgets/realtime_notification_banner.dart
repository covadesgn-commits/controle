import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/services/realtime_notification_service.dart';
import '../../core/services/token_storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/router.dart';
import '../models/app_notification.dart';

/// Enveloppe globale affichant une bannière in-app lorsqu'une notification Socket.io arrive en direct.
/// Portée depuis le WIP de l'équipe (branche feat/mobile-module3-pme) et adaptée à dev :
/// - import theme.dart -> app_colors.dart
/// - AppSpacing/AppRadius (absents de dev) remplacés par leurs valeurs en dur
///   (AppSpacing.md = 12.0, AppSpacing.sm = 8.0, AppRadius.lg = 16.0, AppRadius.md = 12.0)
/// - AppColors.getPrimaryTintColor (absent de dev) -> primary.withValues(alpha: 0.08)
class RealtimeNotificationBannerHost extends StatefulWidget {
  final Widget child;

  const RealtimeNotificationBannerHost({super.key, required this.child});

  @override
  State<RealtimeNotificationBannerHost> createState() =>
      _RealtimeNotificationBannerHostState();
}

class _RealtimeNotificationBannerHostState
    extends State<RealtimeNotificationBannerHost> {
  StreamSubscription<AppNotification>? _subscription;
  Timer? _hideTimer;
  AppNotification? _current;

  @override
  void initState() {
    super.initState();
    _subscription = RealtimeNotificationService().onNewNotification.listen((notif) {
      if (!mounted) return;
      _hideTimer?.cancel();
      setState(() {
        _current = notif;
      });
      _hideTimer = Timer(const Duration(seconds: 4), () {
        if (!mounted) return;
        setState(() {
          _current = null;
        });
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  String _routeForCurrentRole() {
    final role = (TokenStorageService.userRole ?? 'citizen').toLowerCase();
    switch (role) {
      case 'pme':
        return '/pme_notifications';
      case 'mairie':
        return '/mairie/notifications';
      case 'factory':
      case 'usine':
        return '/usine/notifications';
      default:
        return '/notifications';
    }
  }

  void _dismiss() {
    _hideTimer?.cancel();
    if (mounted) {
      setState(() => _current = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _current;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -1),
                  end: Offset.zero,
                ).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: active == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(active.id.isEmpty ? active.title : active.id),
                      padding: const EdgeInsets.fromLTRB(
                        12.0,
                        8.0,
                        12.0,
                        0,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16.0),
                          onTap: () {
                            _dismiss();
                            goRouter.push(_routeForCurrentRole());
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 12.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.getSurfaceColor(context),
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.4,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                  child: const Icon(
                                    Icons.notifications_active_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        active.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                      if (active.message.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          active.message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.getTextSecondaryColor(
                                                  context,
                                                ),
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _dismiss,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.getTextSecondaryColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
