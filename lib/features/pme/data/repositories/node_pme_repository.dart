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
    } catch (_) {}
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
        return list.map((json) {
          final citizen = (json['citizen'] is Map)
              ? json['citizen'] as Map<String, dynamic>
              : ((json['citoyen'] is Map) ? json['citoyen'] as Map<String, dynamic> : json);

          final id = (json['id'] ?? json['_id'] ?? citizen['_id'] ?? citizen['id'] ?? '').toString();
          final name = (json['name'] ?? citizen['name'] ?? 'Citoyen').toString();
          final phone = (json['phone'] ?? citizen['phone'])?.toString();
          final email = (json['email'] ?? citizen['email'])?.toString();
          final address = (json['address'] ?? citizen['location']?['address'] ?? citizen['location_address'])?.toString();
          final status = (json['subscriptionStatus'] ?? json['statut'] ?? json['status'] ?? 'active').toString();
          final paymentStatus = (json['paymentStatus'] ?? 'A jour').toString();
          final monthlyRate = (json['monthlyRate'] as num?)?.toDouble() ?? (json['montant'] as num?)?.toDouble() ?? 30000;
          final dateStr = (json['subscribedAt'] ?? json['createdAt'])?.toString();
          final subscribedAt = dateStr != null ? DateTime.tryParse(dateStr) ?? DateTime.now() : DateTime.now();

          return PmeClient(
            id: id,
            name: name,
            phone: phone,
            email: email,
            address: address,
            subscriptionStatus: status,
            paymentStatus: paymentStatus,
            monthlyRate: monthlyRate,
            subscribedAt: subscribedAt,
          );
        }).toList();
      }
    } catch (e) {
      rethrow;
    }
    return [];
  }

  @override
  Future<List<PmeCollector>> getCollectors() async {
    try {
      final response = await _apiClient.get('/api/pme/collectors');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list
            .map((json) => PmeCollector.fromJson(
                Map<String, dynamic>.from(json as Map)))
            .toList();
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
      final response = await _apiClient.get('/api/payments');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => PmePaymentHistoryItem.fromJson(json)).toList();
      }
    } catch (_) {}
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
  Future<void> logout() async {
    await TokenStorageService.clearToken();
  }
}
