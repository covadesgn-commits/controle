import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';

final usineRepositoryProvider = Provider<UsineRepository>((ref) {
  return UsineRepository();
});

class UsineRepository {
  final ApiClient _apiClient = ApiClient();

  UsineRepository([dynamic _]);

  Future<List<Map<String, dynamic>>> getRecentReports() async {
    try {
      final response = await _apiClient.get('/api/reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = List<Map<String, dynamic>>.from(response.data['data']);
        return list.take(8).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<int> getProcessedReportsCount() async {
    try {
      final response = await _apiClient.get('/api/reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.where((r) {
          final s = (r['status'] ?? '').toString().toLowerCase();
          return ['collecte', 'collecté', 'traite', 'traité', 'resolu', 'résolu'].contains(s);
        }).length;
      }
    } catch (_) {}
    return 0;
  }

  Future<int> getPendingReportsCount() async {
    try {
      final response = await _apiClient.get('/api/reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.where((r) {
          final s = (r['status'] ?? '').toString().toLowerCase();
          return ['recu', 'reçu', 'en attente', 'nouveau'].contains(s);
        }).length;
      }
    } catch (_) {}
    return 0;
  }

  Future<List<Map<String, dynamic>>> getAcceptedMaterials() async {
    try {
      final meRes = await _apiClient.get('/api/auth/me');
      if (meRes.data['success'] == true && meRes.data['data'] != null) {
        final info = meRes.data['data']['factoryInfo'] ?? {};
        final materials = info['materialsAccepted']?.toString();
        if (materials != null && materials.isNotEmpty) {
          final items = materials.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
          return items.map((item) => {
            'title': item,
            'description': 'Flux traité par l\'usine pour transformation ou recyclage.',
          }).toList();
        }
      }
    } catch (_) {}
    return [
      {'title': 'Plastique', 'description': 'Flux traité par l\'usine pour transformation.'},
      {'title': 'Papier', 'description': 'Flux traité par l\'usine pour transformation.'},
      {'title': 'Métal', 'description': 'Flux traité par l\'usine pour transformation.'},
    ];
  }

  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await _apiClient.get('/api/auth/me');
      if (response.data['success'] == true && response.data['data'] != null) {
        final u = response.data['data'];
        final info = u['factoryInfo'] ?? {};
        return {
          'name': info['factoryName'] ?? u['name'] ?? 'Usine',
          'email': u['email'],
          'phone': u['phone'],
          'manager': info['managerName'] ?? 'Responsable',
          'materials': info['materialsAccepted'] ?? 'Non renseigné',
        };
      }
    } catch (_) {}
    return null;
  }
}
