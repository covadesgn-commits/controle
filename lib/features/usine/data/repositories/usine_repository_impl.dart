import 'dart:io';
import 'package:dio/dio.dart';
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
      final response = await _apiClient.get('/api/factory/materials');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => AvailableMaterial.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<AvailableMaterial>> getReservedMaterials() async {
    try {
      final response = await _apiClient.get('/api/factory/materials/reserved');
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
    try {
      final response = await _apiClient.post('/api/factory/materials/$materialId/request-pickup', data: {
        'amount': amount,
      });
      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Échec de la réservation de la matière');
      }
    } on DioException catch (e) {
      throw Exception(_serverMessage(e, 'Échec de la réservation de la matière'));
    }
  }

  @override
  Future<void> markMaterialRecovered(String materialId) async {
    try {
      final response = await _apiClient.put('/api/factory/materials/$materialId/recover');
      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Échec de la validation de récupération');
      }
    } on DioException catch (e) {
      throw Exception(_serverMessage(e, 'Échec de la récupération de la matière'));
    }
  }

  /// Message serveur (français) quand il existe, sinon message de repli.
  /// Évite d'afficher la DioException brute à l'utilisateur (V2 blocage 8).
  String _serverMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String && (data['message'] as String).isNotEmpty) {
      return data['message'] as String;
    }
    return fallback;
  }

  @override
  Future<void> createProduct(FactoryProduct product, {File? imageFile}) async {
    final dynamic requestData;
    if (imageFile != null) {
      final map = product.toJson();
      map['images'] = await MultipartFile.fromFile(
        imageFile.path,
        filename: imageFile.path.split('/').last,
      );
      requestData = FormData.fromMap(map);
    } else {
      requestData = product.toJson();
    }
    final response = await _apiClient.post('/api/factory/products', data: requestData);
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de création du produit');
    }
  }

  @override
  Future<List<FactoryProduct>> getFactoryProducts(String factoryId) async {
    try {
      final response = await _apiClient.get('/api/factory/products');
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
      final response = await _apiClient.get('/api/factory/stats');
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
      final response = await _apiClient.get('/api/factory/orders');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _apiClient.put('/api/factory/orders/$orderId/status', data: {'status': status});
    } catch (e) {
      rethrow;
    }
  }
}
