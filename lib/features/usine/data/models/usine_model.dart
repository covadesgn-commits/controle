/// **UsineModel**
/// 
/// **Rôle Métier :**
/// Représente une Usine de recyclage ou de transformation. Elle achète des matériaux triés
/// provenant des centres ZTT et les transforme en nouveaux produits, qu'elle peut ensuite vendre sur la marketplace.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)**. Jointure entre `public.users` et `public.factory_info`.
class UsineModel {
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

  // Spécifique Usine (factory_info)
  final String? factoryName;
  final String? industryType;
  final List<String>? materialsAccepted;
  final String? address;
  final String? managerName;
  final String? ifu;
  final String? rccm;

  UsineModel({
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
    this.factoryName,
    this.industryType,
    this.materialsAccepted,
    this.address,
    this.managerName,
    this.ifu,
    this.rccm,
  });

  factory UsineModel.fromJson(Map<String, dynamic> json) {
    final factoryInfo = json['factory_info'] as Map<String, dynamic>?;

    return UsineModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'usine',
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
      
      // Données de la table factory_info
      factoryName: factoryInfo != null ? factoryInfo['factoryname'] as String? : json['factoryname'] as String?,
      industryType: factoryInfo != null ? factoryInfo['industrytype'] as String? : json['industrytype'] as String?,
      materialsAccepted: factoryInfo != null 
          ? List<String>.from(factoryInfo['materialsaccepted'] ?? []) 
          : (json['materialsaccepted'] != null ? List<String>.from(json['materialsaccepted']) : null),
      address: factoryInfo != null ? factoryInfo['address'] as String? : json['address'] as String?,
      managerName: factoryInfo != null ? factoryInfo['manager_name'] as String? : json['manager_name'] as String?,
      ifu: factoryInfo != null ? factoryInfo['ifu'] as String? : json['ifu'] as String?,
      rccm: factoryInfo != null ? factoryInfo['rccm'] as String? : json['rccm'] as String?,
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

  Map<String, dynamic> toFactoryInfoJson() {
    return {
      'user_id': id,
      'factoryname': factoryName,
      'industrytype': industryType,
      'materialsaccepted': materialsAccepted,
      'address': address,
      'manager_name': managerName,
      'ifu': ifu,
      'rccm': rccm,
    };
  }

  UsineModel copyWith({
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
    String? factoryName,
    String? industryType,
    List<String>? materialsAccepted,
    String? address,
    String? managerName,
    String? ifu,
    String? rccm,
  }) {
    return UsineModel(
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
      factoryName: factoryName ?? this.factoryName,
      industryType: industryType ?? this.industryType,
      materialsAccepted: materialsAccepted ?? this.materialsAccepted,
      address: address ?? this.address,
      managerName: managerName ?? this.managerName,
      ifu: ifu ?? this.ifu,
      rccm: rccm ?? this.rccm,
    );
  }
}
