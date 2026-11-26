import '../../../../core/services/api_client.dart';
import '../../domain/repositories/abonnement_repository.dart';

/// Interface du service de paiement — alignée sur `/api/payments` et `/api/abonnements/pay`.
abstract class PaymentService {
  /// Initie et confirme un paiement d'abonnement mensuel.
  Future<PaiementResult> paySubscription({
    required String pmeId,
    required double amount,
  });

  /// Initie un paiement générique via `POST /api/payments`.
  Future<Map<String, dynamic>> createPayment({
    required double amount,
    required String type,
    required String purpose,
    Map<String, dynamic>? relatedEntity,
    String? phoneNumber,
  });

  /// Vérifie un paiement existant via `POST /api/payments/:id/verify`.
  Future<Map<String, dynamic>> verifyPayment({
    required String paymentId,
    required String transactionId,
  });
}

/// Implémentation Backend V1.0 (Orange Money / MTN MoMo / Cash / Simulation).
class OrangeMoneyPaymentService implements PaymentService {
  final AbonnementRepository _repository;
  final ApiClient _apiClient;

  OrangeMoneyPaymentService(this._repository, [ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<PaiementResult> paySubscription({
    required String pmeId,
    required double amount,
  }) async {
    return _repository.processSubscriptionPayment(
      pmeId: pmeId,
      amount: amount,
    );
  }

  @override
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
    throw PaymentFailedException(
      response.data['message']?.toString() ?? 'Échec de l\'initiation du paiement',
    );
  }

  @override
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
    throw PaymentFailedException(
      response.data['message']?.toString() ?? 'Échec de vérification du paiement',
    );
  }
}

class PaymentFailedException implements Exception {
  final String message;
  PaymentFailedException(this.message);

  @override
  String toString() => message;
}
