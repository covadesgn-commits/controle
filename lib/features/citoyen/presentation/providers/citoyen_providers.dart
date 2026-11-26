import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/citoyen_repository.dart';

final recentReportsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentReports();
});

final recentSubscriptionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentSubscriptions();
});

final myPrestationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getMyPrestations();
});

final recentActionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final reports = await ref.watch(recentReportsProvider.future);
  final subs = await ref.watch(recentSubscriptionsProvider.future);

  final List<Map<String, dynamic>> combined = [];

  // Format Reports
  for (final r in reports) {
    final rawDate = r['createdAt'] ?? r['created_at'] ?? r['createdat'];
    combined.add({
      'type': 'Signalement',
      'description': 'Déchets ${r["category"] ?? "divers"} signalé',
      'date': rawDate?.toString(),
      'status': (r['status'] ?? 'reçu').toString(),
      'icon': 'delete_forever_outlined',
    });
  }

  // Format Subscriptions
  for (final s in subs) {
    String pmeName = 'PME';
    final pmeObj = s['pme'] ?? s['users'];
    if (pmeObj is Map) {
      final info = pmeObj['pmeInfo'];
      pmeName = (info is Map ? info['businessName'] : null)?.toString() ??
          pmeObj['name']?.toString() ??
          'PME';
    }
    final rawDate = s['createdAt'] ?? s['created_at'] ?? s['createdat'] ?? s['startDate'];
    combined.add({
      'type': 'Abonnement',
      'description': 'Abonné à $pmeName',
      'date': rawDate?.toString(),
      'status': (s['statut'] ?? s['status'] ?? 'active').toString(),
      'icon': 'business_center_outlined',
    });
  }

  // Sort by date (descending)
  combined.sort((a, b) {
    final dateA = a['date'] != null ? (DateTime.tryParse(a['date'].toString()) ?? DateTime(0)) : DateTime(0);
    final dateB = b['date'] != null ? (DateTime.tryParse(b['date'].toString()) ?? DateTime(0)) : DateTime(0);
    return dateB.compareTo(dateA);
  });

  return combined.take(10).toList();
});

final productsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getProducts();
});

final reportCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getReportCount();
});

final activePMESubscriptionProvider = FutureProvider<String?>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getActivePMESubscription();
});

final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getProfile();
});

final myOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getMyOrders();
});
