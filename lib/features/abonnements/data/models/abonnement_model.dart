/// Modèle d'abonnement citoyen → PME (table `abonnements`).
class AbonnementModel {
  final String id;
  final String citoyenId;
  final String pmeId;
  final double montant;
  final String statut;
  final DateTime? datePaiement;
  final DateTime? dateExpiration;
  final String? transactionId;
  final DateTime? createdAt;
  final String? pmeName;

  AbonnementModel({
    required this.id,
    required this.citoyenId,
    required this.pmeId,
    this.montant = 30000,
    this.statut = 'active',
    this.datePaiement,
    this.dateExpiration,
    this.transactionId,
    this.createdAt,
    this.pmeName,
  });

  bool get isActive => statut == 'active';

  factory AbonnementModel.fromJson(Map<String, dynamic> json) {
    String? pmeName;
    final users = json['users'];
    if (users is Map) {
      pmeName = users['name'] as String?;
    }

    return AbonnementModel(
      id: json['id'] as String,
      citoyenId: json['citoyen_id'] as String? ?? '',
      pmeId: json['pme_id'] as String? ?? '',
      montant: (json['montant'] as num?)?.toDouble() ?? 30000,
      statut: json['statut'] as String? ?? 'active',
      datePaiement: json['date_paiement'] != null
          ? DateTime.tryParse(json['date_paiement'] as String)
          : null,
      dateExpiration: json['date_expiration'] != null
          ? DateTime.tryParse(json['date_expiration'] as String)
          : null,
      transactionId: json['transaction_id'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      pmeName: pmeName,
    );
  }
}
