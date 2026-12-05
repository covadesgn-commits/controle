/// **ZttModel**
/// 
/// **Rôle Métier :**
/// Représente une Zone de Transit et de Tri (ZTT). La ZTT reçoit les déchets précollectés par les PME,
/// les trie par type de matériau (plastique, verre, métal) et les met à disposition pour les usines de recyclage.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)**. Jointure entre `public.users` et `public.ztt_info`.
/// 
/// **Flux de données :**
/// 1. **API backend (Lecture) :** Données jointes entre `users` et `ztt_info` (MongoDB).
/// 2. **Factory `fromJson` :** Parse le résultat JSON en typant les champs de tri (capacité, nom du gérant).
/// 3. **Flutter (Consommation) :** Utilisé pour le profil et l'interface de saisie des entrées de déchets de la ZTT.
class ZttModel {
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

  // Spécifique ZTT (ztt_info)
  final String? centerName;
  final int? capacity;
  final String? managerName;
  final String? ifu;

  ZttModel({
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
    this.centerName,
    this.capacity,
    this.managerName,
    this.ifu,
  });

  factory ZttModel.fromJson(Map<String, dynamic> json) {
    final zttInfo = json['ztt_info'] as Map<String, dynamic>?;

    return ZttModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'ztt',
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
      
      // Données de la table ztt_info
      centerName: zttInfo != null ? zttInfo['centername'] as String? : json['centername'] as String?,
      capacity: zttInfo != null ? zttInfo['capacity'] as int? : json['capacity'] as int?,
      managerName: zttInfo != null ? zttInfo['manager_name'] as String? : json['manager_name'] as String?,
      ifu: zttInfo != null ? zttInfo['ifu'] as String? : json['ifu'] as String?,
    );
  }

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

  Map<String, dynamic> toZttInfoJson() {
    return {
      'user_id': id,
      'centername': centerName,
      'capacity': capacity,
      'manager_name': managerName,
      'ifu': ifu,
    };
  }

  ZttModel copyWith({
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
    String? centerName,
    int? capacity,
    String? managerName,
    String? ifu,
  }) {
    return ZttModel(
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
      centerName: centerName ?? this.centerName,
      capacity: capacity ?? this.capacity,
      managerName: managerName ?? this.managerName,
      ifu: ifu ?? this.ifu,
    );
  }
}
