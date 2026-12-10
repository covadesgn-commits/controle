import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/citoyen_repository.dart';

final myReportsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getMyReports();
});

final recentReportsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentReports();
});

final recentSubscriptionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(citoyenRepositoryProvider);
  return repository.getRecentSubscriptions();
});

final recentActionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Use .future to wait for initial data without manual watch(provider.future)
  // or use ref.watch and handle AsyncValue.
  // We'll use watch and check for data.
  final reportsAsync = ref.watch(recentReportsProvider);
  final subsAsync = ref.watch(recentSubscriptionsProvider);

  if (reportsAsync is AsyncLoading || subsAsync is AsyncLoading) {
    return []; // Return empty during load or handle in UI
  }

  final reports = reportsAsync.value ?? [];
  final subs = subsAsync.value ?? [];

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
