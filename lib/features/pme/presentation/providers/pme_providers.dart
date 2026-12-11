import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';
import '../../data/repositories/node_pme_repository.dart';

final pmeRepositoryProvider = Provider<PmeRepository>((ref) {
  return NodePmeRepository();
});

final pmeProfileProvider = FutureProvider<PmeProfile?>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  return ref.watch(pmeRepositoryProvider).getPmeProfile();
});

final wasteReportsProvider = FutureProvider<List<WasteReport>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  return ref.watch(pmeRepositoryProvider).getWasteReports();
});

final pmeClientsProvider = FutureProvider<List<PmeClient>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  return ref.watch(pmeRepositoryProvider).getPmeClients();
});

final pmeCollectorsProvider = FutureProvider<List<PmeCollector>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  return ref.watch(pmeRepositoryProvider).getCollectors();
});

final pmeStatsProvider = FutureProvider<PmeStats>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté (recalcul à
  // chaque changement d'utilisateur ; pas de garde vide ici, PmeStats
  // n'a pas de valeur vide triviale et l'écran n'est pas visible hors
  // session).
  ref.watch(currentUserProvider);
  return ref.watch(pmeRepositoryProvider).getPmeStats();
});

final pmePaymentHistoryProvider = FutureProvider<List<PmePaymentHistoryItem>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  return ref.watch(pmeRepositoryProvider).getPaymentHistory();
});

final pmeInvoicesProvider = FutureProvider<List<PmeInvoice>>((ref) async {
  return ref.watch(pmeRepositoryProvider).getInvoices();
});

final pmeNotificationsProvider = StreamProvider<List<PmeNotification>>((ref) async* {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) {
    yield [];
    return;
  }
  final notifs = await ref.watch(pmeRepositoryProvider).getNotifications();
  yield notifs;
});

final pmeReportsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  // Blocage 4 — cache de session : lié au compte connecté.
  ref.watch(currentUserProvider);
  yield [];
});

final pmeSubscriptionsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  // Blocage 4 — cache de session : lié au compte connecté.
  ref.watch(currentUserProvider);
  yield [];
});

final pmePaiementsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  // Blocage 4 — cache de session : lié au compte connecté.
  ref.watch(currentUserProvider);
  yield [];
});

final pmeBalanceStreamProvider = StreamProvider<Map<String, dynamic>?>((ref) async* {
  // Blocage 4 — cache de session : lié au compte connecté.
  ref.watch(currentUserProvider);
  yield null;
});
