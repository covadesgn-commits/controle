import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_client.dart';
import '../../shared/models/app_notification.dart';

/// Notifications de l'utilisateur connecté via API REST.
final userNotificationsProvider = StreamProvider<List<AppNotification>>((ref) async* {
  try {
    final response = await ApiClient().get('/api/users/notifications');
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      yield list.map((json) => AppNotification.fromJson(json)).toList();
    } else {
      yield [];
    }
  } catch (_) {
    yield [];
  }
});
