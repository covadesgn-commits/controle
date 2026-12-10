import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';
import '../../domain/models/ztt_delivery.dart';
import '../../domain/models/ztt_report.dart';
import '../../domain/models/factory_model.dart';
import '../../data/repositories/ztt_repository_impl.dart';

final zttRepositoryProvider = Provider((ref) {
  return ZttRepositoryImpl();
});

final zttHistoryProvider = FutureProvider<List<ZttReport>>((ref) async {
  return ref.watch(zttRepositoryProvider).getHistory();
});

final zttFactoriesProvider = FutureProvider<List<FactoryModel>>((ref) async {
  return ref.watch(zttRepositoryProvider).getFactories();
});

final zttPendingDeliveriesProvider = FutureProvider<List<ZttDelivery>>((ref) async {
  return ref.watch(zttRepositoryProvider).getPendingDeliveries();
});

final zttProfileProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final response = await ApiClient().get('/api/auth/me');
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data']);
    }
  } catch (_) {}
  return {'name': 'Zone de Transit'};
});

final zttStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final response = await ApiClient().get('/api/ztt/stats');
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data']);
    }
  } catch (_) {}
  return {'totalWeight': 0, 'totalSorts': 0};
});
