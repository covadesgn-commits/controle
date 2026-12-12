import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/citoyen_repository.dart';

final myReportsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getMyReports();
});

final recentReportsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentReports();
});

final recentSubscriptionsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentSubscriptions();
});

final recentActionsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté (les deux
  // sources ci-dessous le sont aussi, mais la garde explicite évite
  // d'afficher les actions récentes de l'ancien compte).
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  // Attendre les deux sources au lieu de renvoyer [] pendant le chargement :
  // sinon l'accueil affiche "Aucune action récente" alors que les données
  // arrivent, et un 401 transitoire (token pas encore propagé, avalé par le
  // repository) fige ce [] jusqu'au redémarrage à froid.
  final reports = await ref.watch(recentReportsProvider.future);
  final subs = await ref.watch(recentSubscriptionsProvider.future);

  final List<Map<String, dynamic>> combined = [];

  // Format Reports
  for (var r in reports) {
    final rawDate = r['createdAt'] ?? r['created_at'] ?? r['createdat'];
    combined.add({
      'type': 'Signalement',
      'description': 'Déchets ${r["category"] ?? "divers"} signalé',
      'date': rawDate?.toString(),
      'status': r['status'],
      'reportId': (r['_id'] ?? r['id'])?.toString(),
      'report': r,
      'icon': 'delete_forever_outlined',
    });
  }

  // Format Subscriptions
  for (var s in subs) {
    String pmeName = 'PME';
    final pmeObj = s['pme'] ?? s['users'];
    if (pmeObj is Map) {
      pmeName = pmeObj['name'] ?? 'PME';
    }
    final rawDate = s['createdAt'] ?? s['created_at'] ?? s['createdat'] ?? s['startDate'];
    combined.add({
      'type': 'Abonnement',
      'description': "Abonné à $pmeName",
      'date': rawDate?.toString(),
      'status': s['statut'] ?? s['status'],
      'icon': 'business_center_outlined',
    });
  }

  // Sort by date (descending)
  combined.sort((a, b) {
    final dateA = a['date'] != null ? (DateTime.tryParse(a['date']) ?? DateTime(0)) : DateTime(0);
    final dateB = b['date'] != null ? (DateTime.tryParse(b['date']) ?? DateTime(0)) : DateTime(0);
    return dateB.compareTo(dateA);
  });


  return combined.take(10).toList();
});

final productsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getProducts();
});

final reportCountProvider = FutureProvider<int>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return 0;
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getReportCount();
});

final activePMESubscriptionProvider = FutureProvider<String?>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getActivePMESubscription();
});

final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  // Blocage 4 — cache de session : c'est ce provider qui affichait
  // « Bienvenue Aïssatou Diallo » après l'inscription d'un nouveau compte.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getProfile();
});

final myOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getMyOrders();
});
