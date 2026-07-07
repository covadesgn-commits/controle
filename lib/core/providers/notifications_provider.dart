import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../shared/models/app_notification.dart';

/// Notifications de l'utilisateur connecté (temps réel Supabase).
final userNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value([]);

  return supabase
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('createdat')
      .map((list) => list
          .map((json) => AppNotification.fromJson(json))
          .toList()
          .reversed
          .toList());
});
