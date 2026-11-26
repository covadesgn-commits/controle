class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool isPhoneVerified;
  final String validationStatus;
  final bool isActive;
  final String? rejectionReason;
  final String? locationCommune;
  final String? locationQuartier;
  final String? locationAddress;
  final String? avatar;
  final Map<String, dynamic>? pmeInfo;
  final Map<String, dynamic>? zttInfo;
  final Map<String, dynamic>? factoryInfo;
  final Map<String, dynamic>? mairieInfo;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.isPhoneVerified = false,
    this.validationStatus = 'approved',
    this.isActive = true,
    this.rejectionReason,
    this.locationCommune,
    this.locationQuartier,
    this.locationAddress,
    this.avatar,
    this.pmeInfo,
    this.zttInfo,
    this.factoryInfo,
    this.mairieInfo,
  });

  Map<String, dynamic> get userMetadata => {
    'role': role,
    'name': name,
    'full_name': name,
    'phone': phone,
    'commune': locationCommune,
    'quartier': locationQuartier,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>? ?? {};
    return AppUser(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: (json['role'] ?? 'citoyen').toString(),
      isPhoneVerified: json['isPhoneVerified'] == true,
      validationStatus: (json['validationStatus'] ?? 'approved').toString(),
      isActive: json['isActive'] != false,
      rejectionReason: json['rejectionReason']?.toString(),
      locationCommune: location['commune']?.toString(),
      locationQuartier: location['quartier']?.toString(),
      locationAddress: location['address']?.toString(),
      avatar: json['avatar']?.toString(),
      pmeInfo: json['pmeInfo'] as Map<String, dynamic>?,
      zttInfo: json['zttInfo'] as Map<String, dynamic>?,
      factoryInfo: json['factoryInfo'] as Map<String, dynamic>?,
      mairieInfo: json['mairieInfo'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'isPhoneVerified': isPhoneVerified,
      'validationStatus': validationStatus,
      'isActive': isActive,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      'avatar': avatar,
      'location': {
        'commune': locationCommune,
        'quartier': locationQuartier,
        'address': locationAddress,
      },
      'pmeInfo': pmeInfo,
      'zttInfo': zttInfo,
      'factoryInfo': factoryInfo,
      'mairieInfo': mairieInfo,
    };
  }
}
