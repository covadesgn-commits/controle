/// Lot livre par une PME au ZTT, en attente de pesee / reception.
/// Source : GET /api/ztt/deliveries (signalements au statut `livrée_ztt`,
/// sans entree ZTT). Le signalement ne porte pas de poids : c'est le ZTT
/// qui pese le lot a la reception (POST /api/ztt/entries).
class ZttDelivery {
  final String id;
  final String category;
  final String commune;
  final String address;
  final String citizenName;
  final String pmeName;
  final DateTime? deliveredDate;

  const ZttDelivery({
    required this.id,
    required this.category,
    required this.commune,
    required this.address,
    required this.citizenName,
    required this.pmeName,
    this.deliveredDate,
  });

  factory ZttDelivery.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    final citizen = json['citizen'] as Map<String, dynamic>?;
    final pme = json['assignedPME'] as Map<String, dynamic>?;
    final deliveredRaw = json['deliveredToZTTDate']?.toString();
    return ZttDelivery(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      category: (json['category'] ?? 'Dechets').toString(),
      commune: (location?['commune'] ?? '').toString(),
      address: (location?['address'] ?? '').toString(),
      citizenName: (citizen?['name'] ?? '').toString(),
      pmeName: (pme?['name'] ?? '').toString(),
      deliveredDate: deliveredRaw != null ? DateTime.tryParse(deliveredRaw) : null,
    );
  }
}
