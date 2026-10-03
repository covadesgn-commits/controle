import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_client.dart';
import '../services/token_storage_service.dart';
import '../../shared/models/app_notification.dart';

/// Notifications de l'utilisateur connecté via API REST MongoDB.
/// Synchronisé en temps réel grâce à une auto-invalidation périodique (toutes les 10s)
/// tant que l'utilisateur est connecté et que le provider est écouté.
final userNotificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  final timer = Timer(const Duration(seconds: 10), () {
    if (TokenStorageService.isLoggedIn) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => timer.cancel());

  if (!TokenStorageService.isLoggedIn) {
    return [];
  }

  try {
    final response = await ApiClient().get('/api/users/notifications');
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      return list.map((json) => AppNotification.fromJson(json)).toList();
    }
  } catch (_) {
    // Si l'utilisateur n'est pas encore authentifié ou erreur réseau temporaire
  }
  return [];
});

/// Compteur réactif des notifications non lues
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifsAsync = ref.watch(userNotificationsProvider);
  return notifsAsync.maybeWhen(
    data: (list) => list.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});

/// Service pour marquer les notifications comme lues
class NotificationActions {
  static Future<void> markAsRead(WidgetRef ref, String notificationId) async {
    try {
      await ApiClient().put('/api/users/notifications/$notificationId/read', data: {});
      ref.invalidate(userNotificationsProvider);
    } catch (e) {
      // Ignorer silencieusement si déjà lu
    }
  }

  static Future<void> markAllAsRead(WidgetRef ref) async {
    try {
      await ApiClient().put('/api/users/notifications/read-all', data: {});
      ref.invalidate(userNotificationsProvider);
    } catch (e) {
      // Ignorer
    }
  }

  static Future<void> deleteNotification(WidgetRef ref, String notificationId) async {
    try {
      await ApiClient().delete('/api/users/notifications/$notificationId');
      ref.invalidate(userNotificationsProvider);
    } catch (e) {
      // Ignorer
    }
  }

  static Future<void> deleteAll(WidgetRef ref) async {
    try {
      await ApiClient().delete('/api/users/notifications');
      ref.invalidate(userNotificationsProvider);
    } catch (e) {
      // Ignorer
    }
  }
}
