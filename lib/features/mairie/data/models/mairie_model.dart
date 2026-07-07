/// **MairieModel**
/// 
/// **Rôle Métier :**
/// Représente une entité municipale (Mairie). Elle a un rôle de superviseur dans CoVaDeS,
/// accédant aux statistiques globales de déchets signalés et collectés dans sa commune.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)**. Jointure entre `public.users` et `public.mairie_info`.
class MairieModel {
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

  // Spécifique Mairie (mairie_info)
  final String? commune;
  final String? department;
  final String? mairieCode;
  final String? managerName;

  MairieModel({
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
    this.commune,
    this.department,
    this.mairieCode,
    this.managerName,
  });

  factory MairieModel.fromJson(Map<String, dynamic> json) {
    final mairieInfo = json['mairie_info'] as Map<String, dynamic>?;

    return MairieModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'mairie',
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
      
      // Données de la table mairie_info
      commune: mairieInfo != null ? mairieInfo['commune'] as String? : json['commune'] as String?,
      department: mairieInfo != null ? mairieInfo['department'] as String? : json['department'] as String?,
      mairieCode: mairieInfo != null ? mairieInfo['mairie_code'] as String? : json['mairie_code'] as String?,
      managerName: mairieInfo != null ? mairieInfo['manager_name'] as String? : json['manager_name'] as String?,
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

  Map<String, dynamic> toMairieInfoJson() {
    return {
      'user_id': id,
      'commune': commune,
      'department': department,
      'mairie_code': mairieCode,
      'manager_name': managerName,
    };
  }

  MairieModel copyWith({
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
    String? commune,
    String? department,
    String? mairieCode,
    String? managerName,
  }) {
    return MairieModel(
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
      commune: commune ?? this.commune,
      department: department ?? this.department,
      mairieCode: mairieCode ?? this.mairieCode,
      managerName: managerName ?? this.managerName,
    );
  }
}
