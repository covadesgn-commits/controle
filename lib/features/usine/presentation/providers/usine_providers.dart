import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';
import '../../data/repositories/usine_repository_impl.dart';
import '../../domain/models/available_material.dart';
import '../../domain/models/factory_product.dart';
import '../../domain/repositories/usine_repository.dart';

final usineRepositoryProvider = Provider<UsineRepository>((ref) {
  return UsineRepositoryImpl();
});

final usineProfileProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final response = await ApiClient().get('/api/auth/me');
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data']);
    }
  } catch (_) {}
  return {'name': 'Usine'};
});

final availableMaterialsProvider = FutureProvider<List<AvailableMaterial>>((ref) async {
  return ref.watch(usineRepositoryProvider).getAvailableMaterials();
});

final reservedMaterialsProvider = FutureProvider<List<AvailableMaterial>>((ref) async {
  return ref.watch(usineRepositoryProvider).getReservedMaterials();
});

final factoryProductsProvider = FutureProvider<List<FactoryProduct>>((ref) async {
  return ref.watch(usineRepositoryProvider).getFactoryProducts('');
});

final usineStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(usineRepositoryProvider).getFactoryStats('');
});

final factoryOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(usineRepositoryProvider).getFactoryOrders('');
});
