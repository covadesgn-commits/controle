import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';
import '../../data/repositories/supabase_pme_repository.dart';

final pmeRepositoryProvider = Provider<PmeRepository>((ref) {
  return SupabasePmeRepository();
});

final pmeProfileProvider = FutureProvider<PmeProfile?>((ref) async {
  return ref.watch(pmeRepositoryProvider).getPmeProfile();
});

final wasteReportsProvider = FutureProvider<List<WasteReport>>((ref) async {
  return ref.watch(pmeRepositoryProvider).getWasteReports();
});

final pmeClientsProvider = FutureProvider<List<PmeClient>>((ref) async {
  return ref.watch(pmeRepositoryProvider).getPmeClients();
});

final pmeStatsProvider = FutureProvider<PmeStats>((ref) async {
  return ref.watch(pmeRepositoryProvider).getPmeStats();
});

final pmePaymentHistoryProvider = FutureProvider<List<PmePaymentHistoryItem>>((ref) async {
  return ref.watch(pmeRepositoryProvider).getPaymentHistory();
});

final pmeNotificationsProvider = StreamProvider<List<PmeNotification>>((ref) async* {
  final notifs = await ref.watch(pmeRepositoryProvider).getNotifications();
  yield notifs;
});

final pmeReportsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  yield [];
});

final pmeSubscriptionsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  yield [];
});

final pmePaiementsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  yield [];
});

final pmeBalanceStreamProvider = StreamProvider<Map<String, dynamic>?>((ref) async* {
  yield null;
});
