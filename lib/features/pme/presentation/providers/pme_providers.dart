import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';
import '../../data/repositories/supabase_pme_repository.dart';

final pmeRepositoryProvider = Provider<PmeRepository>((ref) {
  return SupabasePmeRepository(Supabase.instance.client);
});

final pmeProfileProvider = FutureProvider<PmeProfile?>((ref) async {
  return ref.watch(pmeRepositoryProvider).getPmeProfile();
});

final wasteReportsProvider = FutureProvider<List<WasteReport>>((ref) async {
  return ref.watch(pmeRepositoryProvider).getWasteReports();
});

final pmeClientsProvider = FutureProvider<List<PmeClient>>((ref) async {
  ref.watch(pmeSubscriptionsStreamProvider);
  ref.watch(pmePaiementsStreamProvider);
  return ref.watch(pmeRepositoryProvider).getPmeClients();
});

final pmeStatsProvider = FutureProvider<PmeStats>((ref) async {
  ref.watch(pmeReportsStreamProvider);
  ref.watch(pmeSubscriptionsStreamProvider);
  ref.watch(pmePaiementsStreamProvider);
  ref.watch(pmeBalanceStreamProvider);
  return ref.watch(pmeRepositoryProvider).getPmeStats();
});

final pmePaymentHistoryProvider = FutureProvider<List<PmePaymentHistoryItem>>((ref) async {
  ref.watch(pmePaiementsStreamProvider);
  return ref.watch(pmeRepositoryProvider).getPaymentHistory();
});

final pmeNotificationsProvider = StreamProvider<List<PmeNotification>>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value([]);

  return supabase
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('createdat')
      .map((list) => list.map((json) => PmeNotification.fromJson(json)).toList().reversed.toList());
});

final pmeReportsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value([]);

  return supabase
      .from('citizen_reports')
      .stream(primaryKey: ['id'])
      .eq('assignedpmeid', uid)
      .order('createdat');
});

final pmeSubscriptionsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value([]);

  return supabase
      .from('abonnements')
      .stream(primaryKey: ['id'])
      .eq('pme_id', uid);
});

final pmePaiementsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value([]);

  return supabase
      .from('paiements')
      .stream(primaryKey: ['id'])
      .eq('pme_id', uid);
});

final pmeBalanceStreamProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return Stream.value(null);

  return supabase
      .from('pme_info')
      .stream(primaryKey: ['user_id'])
      .eq('user_id', uid)
      .map((list) => list.isNotEmpty ? list.first : null);
});
