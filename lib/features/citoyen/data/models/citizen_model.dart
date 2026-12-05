/// **CitizenModel**
/// 
/// **Rôle Métier :**
/// Ce modèle représente le profil d'un Citoyen dans l'écosystème CoVaDeS. Il contient les informations de
/// contact, d'authentification de base (nom, téléphone, email), ainsi que les coordonnées géographiques
/// nécessaires pour identifier sa zone de collecte et suggérer des PME proches.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)**. Il sert de structure de transfert de données (DTO) pour traduire les réponses
/// brutes JSON issues de l'API backend en objets fortement typés utilisables par la couche Présentation (UI/Riverpod).
/// 
/// **Flux de données :**
/// 1. **API backend (Lecture) :** L'API retourne un enregistrement JSON de la collection `users` (MongoDB).
/// 2. **Factory `fromJson` :** Convertit ce JSON en instance de `CitizenModel`.
/// 3. **Flutter (Consommation) :** Utilisé dans les providers d'état (ex: `authProvider`, `profileProvider`) et affiché dans les écrans (ex: `citoyen_profil_screen.dart`).
/// 4. **API backend (Écriture) :** Les modifications locales du profil sont sérialisées via `toJson` pour être envoyées à l'API backend.
class CitizenModel {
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

  CitizenModel({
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
  });

  /// Instancie un `CitizenModel` à partir d'une réponse JSON brute de l'API backend.
  factory CitizenModel.fromJson(Map<String, dynamic> json) {
    return CitizenModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Anonyme',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'citoyen',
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
    );
  }

  /// Sérialise le modèle en format JSON pour insertion ou mise à jour via l'API backend.
  Map<String, dynamic> toJson() {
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

  /// Méthode d'utilité permettant de copier une instance de `CitizenModel` en modifiant
  /// uniquement certains attributs (très utile avec l'état immuable de Riverpod).
  CitizenModel copyWith({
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
  }) {
    return CitizenModel(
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
    );
  }
}
