import '../../../../core/services/api_client.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';

class SupabasePmeRepository implements PmeRepository {
  final ApiClient _apiClient = ApiClient();

  SupabasePmeRepository([dynamic _]);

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
      final response = await _apiClient.get('/api/pme/reports');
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
          final citizen = json['citoyen'] ?? json['users'] ?? {};
          return PmeClient(
            id: (citizen['_id'] ?? citizen['id'] ?? '').toString(),
            name: (citizen['name'] ?? 'Client').toString(),
            phone: citizen['phone']?.toString(),
            email: citizen['email']?.toString(),
            address: citizen['location']?['address']?.toString() ?? citizen['location_address']?.toString(),
            subscriptionStatus: (json['statut'] ?? json['status'] ?? 'active').toString(),
            paymentStatus: (json['paymentStatus'] ?? 'A jour').toString(),
            monthlyRate: (json['montant'] as num?)?.toDouble() ?? 30000,
            subscribedAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) ?? DateTime.now() : DateTime.now(),
          );
        }).toList();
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
      final response = await _apiClient.get('/api/pme/payments');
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
  Future<void> logout() async {
    await TokenStorageService.clearToken();
  }
}
