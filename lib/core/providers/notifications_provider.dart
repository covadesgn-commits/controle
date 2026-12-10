import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_client.dart';
import '../services/realtime_notification_service.dart';
import '../services/token_storage_service.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../shared/models/app_notification.dart';

/// Cache léger alimenté par le temps réel Socket.io pour affichage immédiat.
final socketUnreadOverrideProvider = StreamProvider<int?>((ref) {
  final service = RealtimeNotificationService();
  return service.onUnreadCount.map<int?>((count) => count);
});

/// Flux temps réel de nouvelles notifications pour déclencher la bannière in-app.
final incomingRealtimeNotificationProvider = StreamProvider<AppNotification>((ref) {
  return RealtimeNotificationService().onNewNotification;
});

/// Notifications de l'utilisateur connecté via API REST MongoDB + Socket.io temps réel.
/// Maintient un rafraîchissement de secours toutes les 60s si la connexion WebSocket est interrompue.
final userNotificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  final realtimeService = RealtimeNotificationService();

  // Blocage 4 — cache de session : lié au compte connecté, ce provider se
  // recalcule à chaque changement d'utilisateur au lieu de garder les
  // notifications de la session précédente.
  ref.watch(currentUserProvider);

  final subNew = realtimeService.onNewNotification.listen((_) {
    ref.invalidateSelf();
  });
  final subMutation = realtimeService.onMutation.listen((_) {
    ref.invalidateSelf();
  });

  final fallbackTimer = Timer(const Duration(seconds: 60), () {
    if (TokenStorageService.isLoggedIn) {
      ref.invalidateSelf();
    }
  });

  ref.onDispose(() {
    subNew.cancel();
    subMutation.cancel();
    fallbackTimer.cancel();
  });

  if (!TokenStorageService.isLoggedIn) {
    realtimeService.disconnect();
    return [];
  }

  // Connexion non-bloquante au canal Socket.io authentifié
  unawaited(realtimeService.connect());

  try {
    final response = await ApiClient().get('/api/users/notifications');
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      return list
          .map((json) => AppNotification.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    }
  } catch (_) {
    // Tolérance si erreur réseau ponctuelle
  }
  return [];
});

/// Compteur réactif des notifications non lues (REST + push Socket.io temps réel).
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifsAsync = ref.watch(userNotificationsProvider);
  final socketUnread = ref.watch(socketUnreadOverrideProvider).valueOrNull;

  return notifsAsync.when(
    data: (list) {
      final listUnread = list.where((n) => !n.isRead).length;
      if (socketUnread != null && socketUnread > listUnread) {
        return socketUnread;
      }
      return listUnread;
    },
    loading: () => socketUnread ?? RealtimeNotificationService().latestUnreadCount ?? 0,
    error: (_, __) => socketUnread ?? 0,
  );
});

/// Service pour marquer et supprimer les notifications
class NotificationActions {
  static Future<void> markAsRead(WidgetRef ref, String notificationId) async {
    try {
      await ApiClient().put('/api/users/notifications/$notificationId/read', data: {});
      ref.invalidate(userNotificationsProvider);
    } catch (_) {
      // Ignorer silencieusement si déjà lu
    }
  }

  static Future<void> markAllAsRead(WidgetRef ref) async {
    try {
      await ApiClient().put('/api/users/notifications/read-all', data: {});
      ref.invalidate(userNotificationsProvider);
    } catch (_) {
      // Ignorer
    }
  }

  static Future<void> deleteNotification(WidgetRef ref, String notificationId) async {
    try {
      await ApiClient().delete('/api/users/notifications/$notificationId');
      ref.invalidate(userNotificationsProvider);
    } catch (_) {
      // Ignorer
    }
  }

  static Future<void> deleteAll(WidgetRef ref) async {
    try {
      await ApiClient().delete('/api/users/notifications');
      ref.invalidate(userNotificationsProvider);
    } catch (_) {
      // Ignorer
    }
  }
}
