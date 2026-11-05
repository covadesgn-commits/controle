import '../../../../core/services/api_client.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';

class NodePmeRepository implements PmeRepository {
  final ApiClient _apiClient = ApiClient();

  NodePmeRepository([dynamic _]);

  @override
  Future<PmeProfile?> getPmeProfile() async {
    try {
      final response = await _apiClient.get('/api/auth/me');
      if (response.data['success'] == true && response.data['data'] != null) {
        final u = response.data['data'];
        return PmeProfile.fromJson(u, u['pmeInfo']);
      }
    } catch (e) {
      // Retourner null ou profil en cache si possible
    }
    return null;
  }

  @override
  Future<List<WasteReport>> getWasteReports() async {
    try {
      final response = await _apiClient.get('/api/reports/pme');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => WasteReport.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<PmeClient>> getPmeClients() async {
    try {
      final response = await _apiClient.get('/api/pme/clients');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => PmeClient.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<PmeStats> getPmeStats() async {
    try {
      final response = await _apiClient.get('/api/pme/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        final d = response.data['data'];
        return PmeStats(
          activeClients: (d['activeClients'] as num?)?.toInt() ?? 0,
          newSubscribersThisMonth: (d['newSubscribersThisMonth'] as num?)?.toInt() ?? 0,
          expiredSubscriptions: (d['expiredSubscriptions'] as num?)?.toInt() ?? 0,
          dailyRevenue: (d['dailyRevenue'] as num?)?.toDouble() ?? 0,
          monthlyRevenue: (d['monthlyRevenue'] as num?)?.toDouble() ?? 0,
          totalRevenue: (d['totalRevenue'] as num?)?.toDouble() ?? 0,
          totalCollections: (d['totalCollections'] as num?)?.toInt() ?? 0,
          totalBalance: (d['totalBalance'] as num?)?.toDouble() ?? 0,
        );
      }
    } catch (_) {}
    return const PmeStats(
      activeClients: 0,
      newSubscribersThisMonth: 0,
      expiredSubscriptions: 0,
      dailyRevenue: 0,
      monthlyRevenue: 0,
      totalRevenue: 0,
      totalCollections: 0,
      totalBalance: 0,
    );
  }

  @override
  Future<List<PmePaymentHistoryItem>> getPaymentHistory() async {
    try {
      // Priorité à l'endpoint dédié /api/pme/payments qui contient les règlements d'abonnements citoyens
      final response = await _apiClient.get('/api/pme/payments');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => PmePaymentHistoryItem.fromJson(json)).toList();
      }
    } catch (_) {
      try {
        final fallback = await _apiClient.get('/api/payments');
        if (fallback.data['success'] == true && fallback.data['data'] != null) {
          final list = fallback.data['data'] as List;
          return list.map((json) => PmePaymentHistoryItem.fromJson(json)).toList();
        }
      } catch (_) {}
    }
    return [];
  }

  @override
  Future<List<PmeNotification>> getNotifications() async {
    try {
      final response = await _apiClient.get('/api/users/notifications');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => PmeNotification.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<PmePrestation>> getPrestations() async {
    try {
      final response = await _apiClient.get('/api/pme/prestations');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => PmePrestation.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> updateReportStatus(String reportId, String status, {String? notes}) async {
    final response = await _apiClient.put(
      '/api/reports/$reportId/status',
      data: {
        'status': status,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Erreur lors de la mise à jour du statut');
    }
  }

  @override
  Future<void> updatePrestationStatus(String prestationId, String status, {String? reason}) async {
    final response = await _apiClient.put(
      '/api/pme/prestations/$prestationId/status',
      data: {
        'status': status,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Erreur lors de la mise à jour de la prestation');
    }
  }

  @override
  Future<PmeProfile?> updatePmeProfile(Map<String, dynamic> data) async {
    final response = await _apiClient.put(
      '/api/pme/profile',
      data: data,
    );
    if (response.data['success'] == true && response.data['data'] != null) {
      final u = response.data['data'];
      return PmeProfile.fromJson(u, u['pmeInfo']);
    }
    throw Exception(response.data['message'] ?? 'Erreur lors de la mise à jour du profil');
  }

  @override
  Future<void> logout() async {
    await TokenStorageService.clearToken();
  }
}
