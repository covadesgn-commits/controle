import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});

/// Repository admin : statistiques système, gestion des utilisateurs et
/// validations PME / ZTT en attente.
/// Endpoints vérifiés sur le backend dev (port 5007, token admin) :
///  - GET  /api/admin/stats       -> { users: {total, byRole[]}, reports: {total, byStatus[]}, zones: {total}, categories: {total} }
///  - GET  /api/admin/users       -> { count, data: [...] } (chaque user a `validationStatus`)
///  - PUT  /api/mairie/pmes/:id/validate  {approved: bool} (rôle admin autorisé)
///  - PUT  /api/mairie/ztts/:id/validate  {approved: bool} (rôle admin autorisé)
class AdminRepository {
  final ApiClient _apiClient = ApiClient();

  AdminRepository([dynamic _]);

  Future<Map<String, dynamic>> getSystemStats() async {
    try {
      final response = await _apiClient.get('/api/admin/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return Map<String, dynamic>.from(response.data['data']);
      }
    } catch (_) {}
    return {};
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final response = await _apiClient.get('/api/admin/users');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }

  /// Utilisateurs PME / ZTT dont la validation est en attente.
  Future<List<Map<String, dynamic>>> getPendingValidations() async {
    final users = await getAllUsers();
    return users.where((u) {
      final role = (u['role'] ?? '').toString().toLowerCase();
      if (role != 'pme' && role != 'ztt') return false;
      final status = (u['validationStatus'] ??
              u['pmeInfo']?['validationStatus'] ??
              u['zttInfo']?['validationStatus'] ??
              '')
          .toString()
          .toLowerCase();
      return status == 'pending' || status == 'en_attente';
    }).toList();
  }

  Future<void> validatePme(String pmeId, {required bool approved}) async {
    final response = await _apiClient.put(
      '/api/mairie/pmes/$pmeId/validate',
      data: {'approved': approved},
    );
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de validation PME');
    }
  }

  Future<void> validateZtt(String zttId, {required bool approved}) async {
    final response = await _apiClient.put(
      '/api/mairie/ztts/$zttId/validate',
      data: {'approved': approved},
    );
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de validation ZTT');
    }
  }
}
