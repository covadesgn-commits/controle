import '../../domain/repositories/abonnement_repository.dart';

/// Interface du service de paiement — prête pour l'intégration Orange Money.
abstract class PaymentService {
  /// Initie et confirme un paiement d'abonnement mensuel.
  Future<PaiementResult> paySubscription({
    required String pmeId,
    required double amount,
  });
}

/// Implémentation actuelle : délègue au RPC Supabase (simulation Orange Money).
/// Lorsque l'API Orange Money sera disponible, seule cette classe sera modifiée.
class OrangeMoneyPaymentService implements PaymentService {
  final AbonnementRepository _repository;

  OrangeMoneyPaymentService(this._repository);

  @override
  Future<PaiementResult> paySubscription({
    required String pmeId,
    required double amount,
  }) async {
    // TODO(orange-money): Appeler l'API Orange Money ici avant de confirmer.
    // Exemple futur :
    // final omResponse = await _orangeMoneyClient.initiatePayment(...);
    // if (!omResponse.success) throw PaymentFailedException(omResponse.message);
    // return _repository.processSubscriptionPayment(
    //   pmeId: pmeId,
    //   amount: amount,
    //   transactionId: omResponse.transactionId,
    // );

    return _repository.processSubscriptionPayment(
      pmeId: pmeId,
      amount: amount,
    );
  }
}

class PaymentFailedException implements Exception {
  final String message;
  PaymentFailedException(this.message);

  @override
  String toString() => message;
}
