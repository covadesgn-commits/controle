/// **PmeModel**
/// 
/// **Rôle Métier :**
/// Représente une PME de précollecte de déchets. Une PME a un rôle d'acteur intermédiaire, abonnant des
/// citoyens pour collecter leurs déchets et les acheminer vers les centres de tri (ZTT).
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)**. Ce modèle combine les informations d'authentification et de localisation de
/// la table `public.users` avec les données spécifiques à l'entreprise (IFU, RCCM, numéro de licence) de la table `public.pme_info`.
/// 
/// **Flux de données :**
/// 1. **API backend (Lecture) :** Données jointes entre `users` et `pme_info` (MongoDB).
/// 2. **Factory `fromJson` / `fromJoinedJson` :** Instanciation de `PmeModel` en passant le JSON combiné.
/// 3. **Flutter (Consommation) :** Utilisé pour l'abonnement côté citoyen et le dashboard côté PME.
class PmeModel {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String role;
  final String? locationAddress;
  final String? locationCommune;
  final String? locationQuartier;
  final double? latitude;
  final double? longitude;
  final bool isPhoneVerified;
  final String? avatar;
  final bool isActive;
  final DateTime? createdAt;

  // Spécifique PME (pme_info)
  final String? businessName;
  final String? licenseNumber;
  final String? ifu;
  final String? rccm;
  final String? representativeName;
  final String? zoneId;

  PmeModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.role,
    this.locationAddress,
    this.locationCommune,
    this.locationQuartier,
    this.latitude,
    this.longitude,
    this.isPhoneVerified = false,
    this.avatar,
    this.isActive = true,
    this.createdAt,
    this.businessName,
    this.licenseNumber,
    this.ifu,
    this.rccm,
    this.representativeName,
    this.zoneId,
  });

  /// Instancie un `PmeModel` à partir d'une structure JSON issue de l'API backend.
  /// Souvent, l'API retourne les champs de `pme_info` sous forme d'une sous-clé imbriquée (ex: `pme_info: {...}`).
  factory PmeModel.fromJson(Map<String, dynamic> json) {
    // Si la jointure est imbriquée :
    final pmeInfo = json['pme_info'] as Map<String, dynamic>?;

    return PmeModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'pme',
      locationAddress: json['location_address'] as String?,
      locationCommune: json['location_commune'] as String?,
      locationQuartier: json['location_quartier'] as String?,
      latitude: (json['location_coordinates_lat'] as num?)?.toDouble(),
      longitude: (json['location_coordinates_lng'] as num?)?.toDouble(),
      isPhoneVerified: json['isphoneverified'] as bool? ?? false,
      avatar: json['avatar'] as String?,
      isActive: json['isactive'] as bool? ?? true,
      createdAt: json['createdat'] != null 
          ? DateTime.tryParse(json['createdat'] as String) 
          : null,
      
      // Données de la table pme_info
      businessName: pmeInfo != null ? pmeInfo['businessname'] as String? : json['businessname'] as String?,
      licenseNumber: pmeInfo != null ? pmeInfo['licensenumber'] as String? : json['licensenumber'] as String?,
      ifu: pmeInfo != null ? pmeInfo['ifu'] as String? : json['ifu'] as String?,
      rccm: pmeInfo != null ? pmeInfo['rccm'] as String? : json['rccm'] as String?,
      representativeName: pmeInfo != null ? pmeInfo['representative_name'] as String? : json['representative_name'] as String?,
      zoneId: pmeInfo != null ? pmeInfo['zone_id'] as String? : json['zone_id'] as String?,
    );
  }

  /// Sérialise le modèle principal pour `public.users`.
  Map<String, dynamic> toUserJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'location_address': locationAddress,
      'location_commune': locationCommune,
      'location_quartier': locationQuartier,
      'location_coordinates_lat': latitude,
      'location_coordinates_lng': longitude,
      'isphoneverified': isPhoneVerified,
      'avatar': avatar,
      'isactive': isActive,
      'createdat': createdAt?.toIso8601String(),
    };
  }

  /// Sérialise la partie spécifique à `public.pme_info`.
  Map<String, dynamic> toPmeInfoJson() {
    return {
      'user_id': id,
      'zone_id': zoneId,
      'licensenumber': licenseNumber,
      'businessname': businessName,
      'ifu': ifu,
      'rccm': rccm,
      'representative_name': representativeName,
    };
  }

  PmeModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? role,
    String? locationAddress,
    String? locationCommune,
    String? locationQuartier,
    double? latitude,
    double? longitude,
    bool? isPhoneVerified,
    String? avatar,
    bool? isActive,
    DateTime? createdAt,
    String? businessName,
    String? licenseNumber,
    String? ifu,
    String? rccm,
    String? representativeName,
    String? zoneId,
  }) {
    return PmeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      locationAddress: locationAddress ?? this.locationAddress,
      locationCommune: locationCommune ?? this.locationCommune,
      locationQuartier: locationQuartier ?? this.locationQuartier,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      avatar: avatar ?? this.avatar,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      businessName: businessName ?? this.businessName,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      ifu: ifu ?? this.ifu,
      rccm: rccm ?? this.rccm,
      representativeName: representativeName ?? this.representativeName,
      zoneId: zoneId ?? this.zoneId,
    );
  }
}
