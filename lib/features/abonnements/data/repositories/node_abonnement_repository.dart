import '../../../../core/services/api_client.dart';
import '../../domain/repositories/abonnement_repository.dart';
import '../models/abonnement_model.dart';

class NodeAbonnementRepository implements AbonnementRepository {
  final ApiClient _apiClient = ApiClient();

  NodeAbonnementRepository([dynamic _]);

  @override
  Future<List<Map<String, dynamic>>> getAvailablePMEs({
    required String commune,
    String? quartier,
    String? administrativeAddress,
  }) async {
    final response = await _apiClient.get(
      '/api/abonnements/available',
      queryParameters: {
        'commune': commune,
        if (quartier != null) 'quartier': quartier,
      },
    );

    if (response.data['success'] == true && response.data['data'] != null) {
      final list = List<Map<String, dynamic>>.from(response.data['data']);
      return list;
    }
    return [];
  }

  @override
  Future<AbonnementModel?> getActiveAbonnement() async {
    try {
      final response = await _apiClient.get('/api/abonnements/active');
      if (response.data['success'] == true && response.data['data'] != null) {
        return AbonnementModel.fromJson(response.data['data']);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getPmeDetails(String pmeId) async {
    try {
      final response = await _apiClient.get('/api/pme/$pmeId');
      if (response.data['success'] == true && response.data['data'] != null) {
        return response.data['data'];
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<PaiementResult> processSubscriptionPayment({
    required String pmeId,
    required double amount,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/abonnements/pay',
        data: {
          'pmeId': pmeId,
          'amount': amount,
        },
      );

      if (response.data['success'] == true && response.data['data'] != null) {
        final data = response.data['data'];
        return PaiementResult(
          abonnementId: (data['abonnementId'] ?? data['_id'] ?? '').toString(),
          paiementId: (data['paiementId'] ?? '').toString(),
          reference: (data['reference'] ?? '').toString(),
          transactionId: (data['transactionId'] ?? '').toString(),
          montant: (data['montant'] as num?)?.toDouble() ?? amount,
          statut: (data['statut'] ?? 'active').toString(),
          pmeOrangeMoney: data['pmeOrangeMoney']?.toString(),
        );
      }
      throw Exception(response.data['message'] ?? 'Échec du paiement');
    } catch (e) {
      if (e.toString().contains('ALREADY_SUBSCRIBED')) {
        throw AlreadySubscribedException();
      }
      rethrow;
    }
  }

  @override
  Future<List<AbonnementModel>> getCitizenAbonnements() async {
    try {
      final response = await _apiClient.get('/api/abonnements/my-subscriptions');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) => AbonnementModel.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> cancelActiveAbonnement() async {
    try {
      final response = await _apiClient.post('/api/abonnements/cancel');
      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Échec de résiliation');
      }
    } catch (e) {
      if (e.toString().contains('NO_ACTIVE_SUBSCRIPTION')) {
        throw NoActiveSubscriptionException();
      }
      rethrow;
    }
  }

  @override
  Future<void> sendPrestationRequest({
    required String pmeId,
    required String eventType,
    required String wasteType,
    required String peopleCount,
    required String city,
    required String commune,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/api/abonnements/prestation-request',
      data: {
        'pmeId': pmeId,
        'eventType': eventType,
        'wasteType': wasteType,
        'peopleCount': peopleCount,
        'location': {
          'city': city,
          'commune': commune,
        },
        'notes': notes,
      },
    );
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de l\'envoi de la demande');
    }
  }
}

class AlreadySubscribedException implements Exception {
  @override
  String toString() => 'ALREADY_SUBSCRIBED';
}

class NoActiveSubscriptionException implements Exception {
  @override
  String toString() => 'NO_ACTIVE_SUBSCRIPTION';
}
