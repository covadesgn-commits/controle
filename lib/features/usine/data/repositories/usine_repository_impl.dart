import '../../../../core/services/api_client.dart';
import '../../domain/models/factory_product.dart';
import '../../domain/models/available_material.dart';
import '../../domain/repositories/usine_repository.dart';

class UsineRepositoryImpl implements UsineRepository {
  final ApiClient _apiClient = ApiClient();

  UsineRepositoryImpl([dynamic _]);

  @override
  Future<List<AvailableMaterial>> getAvailableMaterials() async {
    try {
      final response = await _apiClient.get('/api/factories/materials');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => AvailableMaterial.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> buyMaterial({
    required String materialId,
    required String factoryId,
    required double amount,
  }) async {
    final response = await _apiClient.post('/api/factories/buy-material', data: {
      'materialId': materialId,
      'amount': amount,
    });
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de l\'achat de matière');
    }
  }

  @override
  Future<void> createProduct(FactoryProduct product) async {
    final response = await _apiClient.post('/api/factories/products', data: product.toJson());
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de création du produit');
    }
  }

  @override
  Future<List<FactoryProduct>> getFactoryProducts(String factoryId) async {
    try {
      final response = await _apiClient.get('/api/factories/products');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => FactoryProduct.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<Map<String, dynamic>> getFactoryStats(String factoryId) async {
    try {
      final response = await _apiClient.get('/api/factories/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return Map<String, dynamic>.from(response.data['data']);
      }
    } catch (_) {}
    return {
      'total_products': 0,
      'total_purchases': 0,
      'available_materials_count': 0,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getFactoryOrders(String factoryId) async {
    try {
      final response = await _apiClient.get('/api/factories/orders');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }
}
