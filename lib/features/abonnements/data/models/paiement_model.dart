/// Modèle de paiement d'abonnement (table `paiements`).
class PaiementModel {
  final String id;
  final String? abonnementId;
  final String citoyenId;
  final String pmeId;
  final double montant;
  final String moyenPaiement;
  final String statut;
  final String? reference;
  final String? transactionId;
  final DateTime? createdAt;
  final String? citoyenName;

  PaiementModel({
    required this.id,
    this.abonnementId,
    required this.citoyenId,
    required this.pmeId,
    required this.montant,
    this.moyenPaiement = 'orange_money',
    this.statut = 'pending',
    this.reference,
    this.transactionId,
    this.createdAt,
    this.citoyenName,
  });

  factory PaiementModel.fromJson(Map<String, dynamic> json) {
    String? citoyenName;
    final users = json['users'];
    if (users is Map) {
      citoyenName = users['name'] as String?;
    }

    return PaiementModel(
      id: json['id'] as String,
      abonnementId: json['abonnement_id'] as String?,
      citoyenId: json['citoyen_id'] as String? ?? '',
      pmeId: json['pme_id'] as String? ?? '',
      montant: (json['montant'] as num?)?.toDouble() ?? 0,
      moyenPaiement: json['moyen_paiement'] as String? ?? 'orange_money',
      statut: json['statut'] as String? ?? 'pending',
      reference: json['reference'] as String?,
      transactionId: json['transaction_id'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      citoyenName: citoyenName,
    );
  }
}
