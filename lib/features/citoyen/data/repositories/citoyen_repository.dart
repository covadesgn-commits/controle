import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';

final citoyenRepositoryProvider = Provider<CitoyenRepository>((ref) {
  return CitoyenRepository();
});

class CitoyenRepository {
  final ApiClient _apiClient;

  CitoyenRepository([ApiClient? apiClient]) : _apiClient = apiClient ?? ApiClient();

  // ----- PME Subscriptions -----

  Future<bool> hasActiveSubscription() async {
    try {
      final response = await _apiClient.get('/api/abonnements/active');
      return response.data['success'] == true && response.data['data'] != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> subscribeToPME(String pmeId) async {
    throw UnsupportedError(
      'Utilisez PaymentService.paySubscription() via l\'écran récapitulatif.',
    );
  }

  // ----- Waste Reporting -----

  Future<void> reportWaste({
    required String category,
    required String size,
    required String description,
    required double lat,
    required double lng,
    required String address,
    required File imageFile,
    File? audioFile,
    int? audioDurationSeconds,
    String? commune,
    String? quartier,
    String priority = 'moyenne',
  }) async {
    final Map<String, dynamic> dataMap = {
      'category': category.toLowerCase(),
      'size': size.toLowerCase(),
      'description': description,
      'latitude': lat,
      'longitude': lng,
      'address': address,
      if (commune != null) 'commune': commune,
      if (quartier != null) 'quartier': quartier,
      'priority': priority,
      'photos': await MultipartFile.fromFile(
        imageFile.path,
        filename: imageFile.path.split('/').last,
      ),
    };

    if (audioFile != null) {
      dataMap['audio'] = await MultipartFile.fromFile(
        audioFile.path,
        filename: audioFile.path.split('/').last,
      );
      if (audioDurationSeconds != null && audioDurationSeconds > 0) {
        dataMap['voiceNoteDuration'] = audioDurationSeconds;
      }
    }

    final formData = FormData.fromMap(dataMap);

    final response = await _apiClient.post('/api/reports', data: formData);
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Erreur d\'enregistrement du signalement');
    }
  }

  // ----- Recent Actions & Prestations -----

  Future<List<Map<String, dynamic>>> getRecentReports() async {
    try {
      final response = await _apiClient.get('/api/reports/my-reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = List<Map<String, dynamic>>.from(response.data['data']);
        list.sort((a, b) => (b['createdAt'] ?? '').toString().compareTo((a['createdAt'] ?? '').toString()));
        return list.take(5).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> getRecentSubscriptions() async {
    try {
      final response = await _apiClient.get('/api/abonnements/my-subscriptions');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = List<Map<String, dynamic>>.from(response.data['data']);
        return list.take(5).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> getMyPrestations() async {
    final response = await _apiClient.get('/api/abonnements/my-prestations');
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    throw Exception(response.data['message'] ?? 'Impossible de charger vos prestations');
  }

  // --- Marketplace ---

  Future<List<Map<String, dynamic>>> getProducts({String? category, String? search}) async {
    final queryParams = <String, dynamic>{
      if (category != null && category.isNotEmpty && category != 'tous') 'category': category,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final response = await _apiClient.get(
      '/api/marketplace/products',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      return list.map((raw) {
        final p = raw as Map;
        final images = p['images'] as List?;
        final isOnPromo = p['isOnPromo'] == true;
        final promoDiscount = (p['promoDiscount'] as num?)?.toDouble() ?? 0.0;
        final promoPrice = (p['promoPrice'] as num?)?.toDouble() ?? 0.0;
        final price = (p['price'] as num?)?.toDouble() ?? 0.0;
        final rating = p['rating'] is Map ? Map<String, dynamic>.from(p['rating'] as Map) : const <String, dynamic>{};
        final sales = p['sales'] is Map ? Map<String, dynamic>.from(p['sales'] as Map) : const <String, dynamic>{};
        final materials = (p['materials'] as List?)?.map((m) => m.toString()).toList() ?? const <String>[];

        return {
          'id': p['_id'] ?? p['id'],
          'category': p['category'] ?? 'autre',
          'title': p['name'] ?? p['title'] ?? 'Sans nom',
          'name': p['name'] ?? p['title'] ?? 'Sans nom',
          'description': p['description'] ?? '',
          'price': '${p['price']} ${p['currency'] ?? 'GNF'}',
          'rawPrice': price,
          'isOnPromo': isOnPromo,
          'promoDiscount': promoDiscount,
          'promoPrice': promoPrice,
          'image': (images != null && images.isNotEmpty) ? images[0] : null,
          'images': images ?? [],
          'stock': (p['stock'] as num?)?.toInt() ?? 0,
          'unit': p['unit'] ?? 'unité',
          'currency': p['currency'] ?? 'GNF',
          'isAvailable': p['isAvailable'] ?? p['isavailable'] ?? (((p['stock'] as num?)?.toInt() ?? 0) > 0),
          'isPublished': p['isPublished'] ?? p['ispublished'] ?? true,
          'recycledMaterialPercentage': (p['recycledMaterialPercentage'] as num?)?.toDouble() ?? 0.0,
          'materials': materials,
          'ratingAverage': (rating['average'] as num?)?.toDouble() ?? 0.0,
          'ratingCount': (rating['count'] as num?)?.toInt() ?? 0,
          'totalSold': (sales['totalSold'] as num?)?.toInt() ?? 0,
          'factory': p['factory'],
        };
      }).toList();
    }
    throw Exception(response.data['message'] ?? 'Erreur lors du chargement des produits');
  }

  Future<Map<String, dynamic>> createOrder({
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> shippingAddress,
    String paymentMethod = 'orange_money',
    String? paymentReference,
  }) async {
    try {
      final response = await _apiClient.post('/api/orders', data: {
        'items': items,
        'shippingAddress': shippingAddress,
        'paymentMethod': paymentMethod,
        'paymentReference': paymentReference,
      });
      if (response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'Commande validée avec succès',
          'data': response.data['data'],
        };
      }
      return {
        'success': false,
        'message': response.data['message'] ?? 'Erreur lors de la validation',
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  Future<List<Map<String, dynamic>>> getMyOrders() async {
    final response = await _apiClient.get('/api/orders/my-orders');
    if (response.data['success'] == true && response.data['data'] != null) {
      return (response.data['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    throw Exception(response.data['message'] ?? 'Impossible de charger vos commandes');
  }

  // --- Payments (/api/payments) ---

  Future<Map<String, dynamic>> createPayment({
    required double amount,
    required String type,
    required String purpose,
    Map<String, dynamic>? relatedEntity,
    String? phoneNumber,
  }) async {
    final response = await _apiClient.post('/api/payments', data: {
      'amount': amount,
      'type': type,
      'purpose': purpose,
      if (relatedEntity != null && relatedEntity.isNotEmpty) 'relatedEntity': relatedEntity,
      if (phoneNumber != null && phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
    });
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data'] as Map);
    }
    throw Exception(response.data['message'] ?? 'Impossible d\'initier le paiement');
  }

  Future<Map<String, dynamic>> verifyPayment({
    required String paymentId,
    required String transactionId,
  }) async {
    final response = await _apiClient.post('/api/payments/$paymentId/verify', data: {
      'transactionId': transactionId,
    });
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data'] as Map);
    }
    throw Exception(response.data['message'] ?? 'Vérification du paiement échouée');
  }

  // --- Profile Stats & Management ---

  Future<int> getReportCount() async {
    try {
      final response = await _apiClient.get('/api/reports/my-reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        return (response.data['data'] as List).length;
      }
    } catch (_) {}
    return 0;
  }

  Future<String?> getActivePMESubscription() async {
    try {
      final response = await _apiClient.get('/api/abonnements/active');
      if (response.data['success'] == true && response.data['data'] != null) {
        final sub = response.data['data'];
        final pme = sub['pme'];
        if (pme != null && pme is Map) {
          final pmeInfo = pme['pmeInfo'];
          if (pmeInfo != null && pmeInfo['businessName'] != null) {
            return pmeInfo['businessName'].toString();
          }
          return (pme['name'] ?? pme['businessName'] ?? '').toString();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await _apiClient.get('/api/auth/me');
      if (response.data['success'] == true && response.data['data'] != null) {
        final u = response.data['data'] as Map<String, dynamic>;
        final loc = u['location'] as Map<String, dynamic>? ?? {};
        return {
          'name': u['name'],
          'email': u['email'],
          'phone': u['phone'],
          'city': loc['city'] ?? 'Conakry',
          'commune': loc['commune'] ?? '',
          'quartier': loc['quartier'] ?? '',
          'address': loc['address'] ?? '',
          'location': loc,
          'location_commune': loc['commune'],
          'location_quartier': loc['quartier'],
          'location_address': loc['address'],
        };
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? email,
    Map<String, dynamic>? location,
  }) async {
    final response = await _apiClient.put('/api/auth/profile', data: {
      'name': name.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (location != null) 'location': location,
    });
    if (response.data['success'] == true && response.data['data'] != null) {
      return Map<String, dynamic>.from(response.data['data'] as Map);
    }
    throw Exception(response.data['message'] ?? 'Erreur de mise à jour du profil');
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _apiClient.put('/api/auth/change-password', data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    if (response.data['success'] == true) {
      final data = response.data['data'] as Map? ?? const {};
      return data['message']?.toString() ?? 'Mot de passe modifié avec succès';
    }
    throw Exception(response.data['message'] ?? 'Erreur de modification du mot de passe');
  }
}
