/// Modèle d'abonnement citoyen → PME (table `abonnements` ou API Node.js).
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
    String pmeId = '';

    // Extrait de l'objet PME (MongoDB populated) ou Supabase `users`
    final pmeRaw = json['pme'] ?? json['users'];
    if (pmeRaw is Map) {
      pmeName = (pmeRaw['name'] ?? pmeRaw['businessName'] ?? pmeRaw['business_name'])?.toString();
      pmeId = (pmeRaw['_id'] ?? pmeRaw['id'] ?? '').toString();
    } else if (pmeRaw is String) {
      pmeId = pmeRaw;
    }

    if (pmeId.isEmpty) {
      pmeId = (json['pme_id'] ?? json['pmeId'] ?? '').toString();
    }

    final idVal = (json['_id'] ?? json['id'] ?? '').toString();

    final citoyenIdVal = json['citizen'] is Map 
        ? (json['citizen']['_id'] ?? json['citizen']['id'] ?? '').toString()
        : (json['citizen'] ?? json['citoyen_id'] ?? json['citizenId'] ?? '').toString();

    final montantVal = (json['amount'] ?? json['montant'] as num?)?.toDouble() ?? 30000.0;
    final statusVal = (json['status'] ?? json['statut'] ?? 'active').toString();

    final datePaiementStr = (json['startDate'] ?? json['date_paiement'] ?? json['createdAt'] ?? json['created_at'])?.toString();
    final dateExpStr = (json['endDate'] ?? json['date_expiration'])?.toString();
    final createdAtStr = (json['createdAt'] ?? json['created_at'])?.toString();

    return AbonnementModel(
      id: idVal,
      citoyenId: citoyenIdVal,
      pmeId: pmeId,
      montant: montantVal,
      statut: statusVal,
      datePaiement: datePaiementStr != null ? DateTime.tryParse(datePaiementStr) : null,
      dateExpiration: dateExpStr != null ? DateTime.tryParse(dateExpStr) : null,
      transactionId: (json['transactionId'] ?? json['transaction_id'])?.toString(),
      createdAt: createdAtStr != null ? DateTime.tryParse(createdAtStr) : null,
      pmeName: pmeName,
    );
  }
}
