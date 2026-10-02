import '../../data/models/abonnement_model.dart';

/// Contrat domaine pour la gestion des abonnements citoyens → PME.
abstract class AbonnementRepository {
  /// Filtre les PME par zone géographique du citoyen.
  Future<List<Map<String, dynamic>>> getAvailablePMEs({
    required String commune,
    String? quartier,
    String? administrativeAddress,
  });

  /// Vérifie si le citoyen a déjà un abonnement actif.
  Future<AbonnementModel?> getActiveAbonnement();

  /// Récupère les détails d'une PME pour l'écran récapitulatif.
  Future<Map<String, dynamic>?> getPmeDetails(String pmeId);

  /// Traite le paiement et crée l'abonnement via l'API backend.
  Future<PaiementResult> processSubscriptionPayment({
    required String pmeId,
    required double amount,
  });

  /// Transmet une demande de prestation pour un événement à la PME sélectionnée.
  Future<void> sendPrestationRequest({
    required String pmeId,
    required String eventType,
    required String wasteType,
    required String peopleCount,
    required String city,
    required String commune,
    String? notes,
  });

  /// Historique des abonnements du citoyen.
  Future<List<AbonnementModel>> getCitizenAbonnements();

  /// Résilie l'abonnement actif du citoyen connecté.
  Future<void> cancelActiveAbonnement();
}

/// Résultat d'un paiement d'abonnement.
class PaiementResult {
  final String abonnementId;
  final String paiementId;
  final String reference;
  final String transactionId;
  final double montant;
  final String statut;
  final String? pmeOrangeMoney;

  PaiementResult({
    required this.abonnementId,
    required this.paiementId,
    required this.reference,
    required this.transactionId,
    required this.montant,
    required this.statut,
    this.pmeOrangeMoney,
  });

  factory PaiementResult.fromJson(Map<String, dynamic> json) {
    return PaiementResult(
      abonnementId: json['abonnement_id'] as String,
      paiementId: json['paiement_id'] as String,
      reference: json['reference'] as String? ?? '',
      transactionId: json['transaction_id'] as String? ?? '',
      montant: (json['montant'] as num?)?.toDouble() ?? 0,
      statut: json['statut'] as String? ?? 'completed',
      pmeOrangeMoney: json['pme_orange_money'] as String?,
    );
  }
}

class AlreadySubscribedException implements Exception {
  final String message;
  AlreadySubscribedException([this.message = 'Vous avez déjà un abonnement actif.']);

  @override
  String toString() => message;
}

class NoActiveSubscriptionException implements Exception {
  final String message;
  NoActiveSubscriptionException([this.message = 'Aucun abonnement actif trouvé.']);

  @override
  String toString() => message;
}
