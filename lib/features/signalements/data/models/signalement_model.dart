/// **SignalementModel**
/// 
/// **Rôle Métier :**
/// Ce modèle représente un signalement de déchets sauvages ou ménagers créé par un Citoyen.
/// Il contient la catégorie de déchets (plastique, organique, etc.), les photos associées, la localisation
/// GPS précise, et le statut d'affectation et de collecte par la PME.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)** de la feature `signalements`.
/// 
/// **Flux de données :**
/// 1. **Création :** Un citoyen remplit le formulaire et le modèle est généré avec les coordonnées GPS et envoyé en base via `toJson()`.
/// 2. **Notification :** Grâce à l'affectation automatique, la PME concernée reçoit le signalement.
/// 3. **Collecte :** Le collecteur de la PME met à jour le statut (`accepté`, `en_route`, `collecté`), qui est renvoyé à l'API backend.
class SignalementModel {
  final String id;
  final String citizenId;
  final String category;
  final String size; // 'petit', 'moyen', 'grand'
  final String? description;
  final List<String> photos;
  final String locationType; // 'Point'
  final double longitude;
  final double latitude;
  final String? locationAddress;
  final String? locationCommune;
  final String? locationQuartier;
  final String status; // 'reçu', 'accepté', 'en_route', 'collecté'
  final String? assignedPmeId;
  final String? assignedCollectorId;
  final String? assignedZoneId;
  final DateTime? collectionDate;
  final String? collectionNotes;
  final DateTime? deliveredToZttDate;
  final String priority; // 'basse', 'moyenne', 'haute'
  final double estimatedWeight;
  final double actualWeight;
  final Map<String, dynamic>? factoryRecovery;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SignalementModel({
    required this.id,
    required this.citizenId,
    required this.category,
    this.size = 'moyen',
    this.description,
    required this.photos,
    this.locationType = 'Point',
    required this.longitude,
    required this.latitude,
    this.locationAddress,
    this.locationCommune,
    this.locationQuartier,
    this.status = 'reçu',
    this.assignedPmeId,
    this.assignedCollectorId,
    this.assignedZoneId,
    this.collectionDate,
    this.collectionNotes,
    this.deliveredToZttDate,
    this.priority = 'moyenne',
    this.estimatedWeight = 0.0,
    this.actualWeight = 0.0,
    this.factoryRecovery,
    this.createdAt,
    this.updatedAt,
  });

  factory SignalementModel.fromJson(Map<String, dynamic> json) {
    return SignalementModel(
      id: json['id'] as String,
      citizenId: json['citizen_id'] as String? ?? json['citizenId'] as String? ?? '',
      category: json['category'] as String? ?? '',
      size: json['size'] as String? ?? 'moyen',
      description: json['description'] as String?,
      photos: json['photos'] != null ? List<String>.from(json['photos'] as List) : [],
      locationType: json['location_type'] as String? ?? 'Point',
      longitude: (json['location_coordinates_lng'] as num?)?.toDouble() ?? 0.0,
      latitude: (json['location_coordinates_lat'] as num?)?.toDouble() ?? 0.0,
      locationAddress: json['location_address'] as String?,
      locationCommune: json['location_commune'] as String?,
      locationQuartier: json['location_quartier'] as String?,
      status: json['status'] as String? ?? 'reçu',
      assignedPmeId: json['assignedpmeid'] as String? ?? json['assignedPmeId'] as String?,
      assignedCollectorId: json['assignedcollectorid'] as String? ?? json['assignedCollectorId'] as String?,
      assignedZoneId: json['assignedzoneid'] as String? ?? json['assignedZoneId'] as String?,
      collectionDate: json['collectiondate'] != null 
          ? DateTime.tryParse(json['collectiondate'] as String) 
          : (json['collectionDate'] != null ? DateTime.tryParse(json['collectionDate'] as String) : null),
      collectionNotes: json['collectionnotes'] as String? ?? json['collectionNotes'] as String?,
      deliveredToZttDate: json['deliveredtozttdate'] != null 
          ? DateTime.tryParse(json['deliveredtozttdate'] as String) 
          : (json['deliveredToZTTDate'] != null ? DateTime.tryParse(json['deliveredToZTTDate'] as String) : null),
      priority: json['priority'] as String? ?? 'moyenne',
      estimatedWeight: (json['estimatedweight'] as num?)?.toDouble() ?? (json['estimatedWeight'] as num?)?.toDouble() ?? 0.0,
      actualWeight: (json['actualweight'] as num?)?.toDouble() ?? (json['actualWeight'] as num?)?.toDouble() ?? 0.0,
      factoryRecovery: json['factoryrecovery'] as Map<String, dynamic>? ?? json['factoryRecovery'] as Map<String, dynamic>?,
      createdAt: json['createdat'] != null 
          ? DateTime.tryParse(json['createdat'] as String) 
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null),
      updatedAt: json['updatedat'] != null 
          ? DateTime.tryParse(json['updatedat'] as String) 
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'] as String) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'citizen_id': citizenId,
      'category': category,
      'size': size,
      'description': description,
      'photos': photos,
      'location_type': locationType,
      'location_coordinates_lng': longitude,
      'location_coordinates_lat': latitude,
      'location_address': locationAddress,
      'location_commune': locationCommune,
      'location_quartier': locationQuartier,
      'status': status,
      'assignedpmeid': assignedPmeId,
      'assignedcollectorid': assignedCollectorId,
      'assignedzoneid': assignedZoneId,
      'collectiondate': collectionDate?.toIso8601String(),
      'collectionnotes': collectionNotes,
      'deliveredtozttdate': deliveredToZttDate?.toIso8601String(),
      'priority': priority,
      'estimatedweight': estimatedWeight,
      'actualweight': actualWeight,
      'factoryrecovery': factoryRecovery,
      'createdat': createdAt?.toIso8601String(),
      'updatedat': updatedAt?.toIso8601String(),
    };
  }

  SignalementModel copyWith({
    String? id,
    String? citizenId,
    String? category,
    String? size,
    String? description,
    List<String>? photos,
    String? locationType,
    double? longitude,
    double? latitude,
    String? locationAddress,
    String? locationCommune,
    String? locationQuartier,
    String? status,
    String? assignedPmeId,
    String? assignedCollectorId,
    String? assignedZoneId,
    DateTime? collectionDate,
    String? collectionNotes,
    DateTime? deliveredToZttDate,
    String? priority,
    double? estimatedWeight,
    double? actualWeight,
    Map<String, dynamic>? factoryRecovery,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SignalementModel(
      id: id ?? this.id,
      citizenId: citizenId ?? this.citizenId,
      category: category ?? this.category,
      size: size ?? this.size,
      description: description ?? this.description,
      photos: photos ?? this.photos,
      locationType: locationType ?? this.locationType,
      longitude: longitude ?? this.longitude,
      latitude: latitude ?? this.latitude,
      locationAddress: locationAddress ?? this.locationAddress,
      locationCommune: locationCommune ?? this.locationCommune,
      locationQuartier: locationQuartier ?? this.locationQuartier,
      status: status ?? this.status,
      assignedPmeId: assignedPmeId ?? this.assignedPmeId,
      assignedCollectorId: assignedCollectorId ?? this.assignedCollectorId,
      assignedZoneId: assignedZoneId ?? this.assignedZoneId,
      collectionDate: collectionDate ?? this.collectionDate,
      collectionNotes: collectionNotes ?? this.collectionNotes,
      deliveredToZttDate: deliveredToZttDate ?? this.deliveredToZttDate,
      priority: priority ?? this.priority,
      estimatedWeight: estimatedWeight ?? this.estimatedWeight,
      actualWeight: actualWeight ?? this.actualWeight,
      factoryRecovery: factoryRecovery ?? this.factoryRecovery,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
