import 'package:latlong2/latlong.dart';

// ─── PME Profile ────────────────────────────────────────────────────────────
class PmeProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatar;
  final String? businessName;
  final String? licenseNumber;
  final String? ifu;
  final String? rccm;
  final String? representativeName;
  final String? locationAddress;
  final String? locationCommune;
  final String? locationQuartier;
  final double? latitude;
  final double? longitude;
  final String? zoneId;
  final String? zoneName;
  final String validationStatus; // 'pending', 'approved', 'rejected'
  final bool isActive;
  final String? rejectionReason;
  final String? assignedMairieName;

  PmeProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatar,
    this.businessName,
    this.licenseNumber,
    this.ifu,
    this.rccm,
    this.representativeName,
    this.locationAddress,
    this.locationCommune,
    this.locationQuartier,
    this.latitude,
    this.longitude,
    this.zoneId,
    this.zoneName,
    this.validationStatus = 'approved',
    this.isActive = true,
    this.rejectionReason,
    this.assignedMairieName,
  });

  bool get isApproved => validationStatus == 'approved' && isActive;
  bool get isPending => validationStatus == 'pending' || !isActive;
  bool get isRejected => validationStatus == 'rejected';

  factory PmeProfile.fromJson(
    Map<String, dynamic> json,
    Map<String, dynamic>? infoJson,
  ) {
    double? lat;
    double? lng;
    final loc = json['location'];
    if (loc is Map) {
      if (loc['coordinates'] is List && (loc['coordinates'] as List).length >= 2) {
        lng = ((loc['coordinates'] as List)[0] as num?)?.toDouble();
        lat = ((loc['coordinates'] as List)[1] as num?)?.toDouble();
      } else {
        lat = (loc['lat'] ?? loc['latitude'] as num?)?.toDouble();
        lng = (loc['lng'] ?? loc['longitude'] as num?)?.toDouble();
      }
    }
    lat ??= (json['location_coordinates_lat'] as num?)?.toDouble();
    lng ??= (json['location_coordinates_lng'] as num?)?.toDouble();

    final address = (loc is Map ? loc['address'] : null) ?? json['location_address'];
    final commune = (loc is Map ? loc['commune'] : null) ?? json['location_commune'];
    final quartier = (loc is Map ? loc['quartier'] : null) ?? json['location_quartier'];

    String? zoneId;
    String? zoneName;
    final zoneRaw = infoJson?['zone'];
    if (zoneRaw is Map) {
      zoneId = (zoneRaw['_id'] ?? zoneRaw['id'])?.toString();
      zoneName = zoneRaw['name']?.toString();
    } else if (zoneRaw != null) {
      zoneId = zoneRaw.toString();
    }

    String? mairieName;
    final mairieRaw = json['assignedMairie'];
    if (mairieRaw is Map) {
      mairieName = mairieRaw['name']?.toString();
    }

    final valStatus = (json['validationStatus'] ?? infoJson?['validationStatus'] ?? 'approved').toString();
    final active = json['isActive'] == true || json['isactive'] == true;

    return PmeProfile(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      avatar: json['avatar'],
      businessName: infoJson?['businessName'] ?? infoJson?['businessname'] ?? json['name'],
      licenseNumber: infoJson?['licenseNumber'] ?? infoJson?['licensenumber'],
      ifu: infoJson?['ifu'],
      rccm: infoJson?['rccm'],
      representativeName: infoJson?['representativeName'] ?? infoJson?['representative_name'],
      locationAddress: address?.toString(),
      locationCommune: commune?.toString(),
      locationQuartier: quartier?.toString(),
      latitude: lat,
      longitude: lng,
      zoneId: zoneId,
      zoneName: zoneName,
      validationStatus: valStatus,
      isActive: active,
      rejectionReason: (json['rejectionReason'] ?? infoJson?['rejectionReason'])?.toString(),
      assignedMairieName: mairieName,
    );
  }
}

// ─── PME Client (citizen subscriber) ────────────────────────────────────────
class PmeClient {
  final String id;          // citizen user id
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? commune;
  final String? quartier;
  final String subscriptionStatus; // 'active', 'inactive'
  final String paymentStatus;      // 'A jour', 'En retard', 'Non payé'
  final double monthlyRate;
  final DateTime? lastPaymentDate;
  final DateTime subscribedAt;
  final String? reference;

  PmeClient({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.commune,
    this.quartier,
    required this.subscriptionStatus,
    required this.paymentStatus,
    required this.monthlyRate,
    this.lastPaymentDate,
    required this.subscribedAt,
    this.reference,
  });

  factory PmeClient.fromJson(Map<String, dynamic> json) {
    final citizen = json['citizen'] ?? json['citoyen'] ?? json['users'];
    Map<String, dynamic> user = {};
    if (citizen is Map) {
      user = Map<String, dynamic>.from(citizen);
    }

    final payments = json['payments'] as List<dynamic>? ?? [];

    String paymentStatus = (json['paymentStatus'] ?? 'A jour').toString();
    DateTime? lastPaymentDate;
    if (payments.isNotEmpty) {
      final latest = payments.first as Map<String, dynamic>;
      final dateStr = (latest['createdAt'] ?? latest['createdat'] ?? latest['datePaiement'])?.toString();
      lastPaymentDate = dateStr != null ? DateTime.tryParse(dateStr) : null;
    }

    final addressStr = json['address'] ?? user['location']?['address'] ?? user['location_address'];
    final communeStr = json['commune'] ?? user['location']?['commune'];
    final quartierStr = json['quartier'] ?? user['location']?['quartier'];
    final subAtStr = (json['subscribedAt'] ?? json['startDate'] ?? json['createdAt'])?.toString();

    return PmeClient(
      id: (json['id'] ?? json['_id'] ?? user['_id'] ?? user['id'] ?? '').toString(),
      name: (json['name'] ?? user['name'] ?? 'Citoyen').toString(),
      phone: (json['phone'] ?? user['phone'])?.toString(),
      email: (json['email'] ?? user['email'])?.toString(),
      address: addressStr?.toString(),
      commune: communeStr?.toString(),
      quartier: quartierStr?.toString(),
      subscriptionStatus: (json['subscriptionStatus'] ?? json['status'] ?? 'active').toString(),
      paymentStatus: paymentStatus,
      monthlyRate: (json['monthlyRate'] ?? json['amount'] ?? json['montant'] as num?)?.toDouble() ?? 30000.0,
      lastPaymentDate: lastPaymentDate,
      subscribedAt: subAtStr != null ? DateTime.tryParse(subAtStr) ?? DateTime.now() : DateTime.now(),
      reference: json['reference']?.toString(),
    );
  }
}

// ─── PME Prestation (événementielle) ─────────────────────────────────────────
class PmePrestation {
  final String id;
  final String citizenName;
  final String? citizenPhone;
  final String eventType;
  final String wasteType;
  final String peopleCount;
  final String address;
  final String commune;
  final String? quartier;
  final String status; // 'pending', 'accepted', 'rejected', 'completed'
  final String? rejectionReason;
  final String? notes;
  final DateTime eventDate;
  final DateTime createdAt;

  PmePrestation({
    required this.id,
    required this.citizenName,
    this.citizenPhone,
    required this.eventType,
    required this.wasteType,
    required this.peopleCount,
    required this.address,
    required this.commune,
    this.quartier,
    required this.status,
    this.rejectionReason,
    this.notes,
    required this.eventDate,
    required this.createdAt,
  });

  factory PmePrestation.fromJson(Map<String, dynamic> json) {
    final citizen = json['citizen'] is Map ? json['citizen'] as Map<String, dynamic> : {};
    final loc = json['location'] is Map ? json['location'] as Map<String, dynamic> : {};

    final evDateStr = json['eventDate']?.toString();
    final crDateStr = json['createdAt']?.toString();

    return PmePrestation(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      citizenName: (citizen['name'] ?? json['citizenName'] ?? 'Citoyen').toString(),
      citizenPhone: citizen['phone']?.toString(),
      eventType: (json['eventType'] ?? 'Événement').toString(),
      wasteType: (json['wasteType'] ?? 'Déchets divers').toString(),
      peopleCount: (json['peopleCount'] ?? '').toString(),
      address: (loc['address'] ?? '').toString(),
      commune: (loc['commune'] ?? 'Conakry').toString(),
      quartier: loc['quartier']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      notes: json['notes']?.toString(),
      eventDate: evDateStr != null ? DateTime.tryParse(evDateStr) ?? DateTime.now() : DateTime.now(),
      createdAt: crDateStr != null ? DateTime.tryParse(crDateStr) ?? DateTime.now() : DateTime.now(),
    );
  }
}

// ─── PME Revenue Stats ───────────────────────────────────────────────────────
class PmeStats {
  final int activeClients;
  final int newSubscribersThisMonth;
  final int expiredSubscriptions;
  final double dailyRevenue;
  final double monthlyRevenue;
  final double totalRevenue;
  final int totalCollections;
  final double totalBalance;

  const PmeStats({
    required this.activeClients,
    required this.newSubscribersThisMonth,
    required this.expiredSubscriptions,
    required this.dailyRevenue,
    required this.monthlyRevenue,
    required this.totalRevenue,
    required this.totalCollections,
    required this.totalBalance,
  });
}

// ─── PME Payment History Item ────────────────────────────────────────────────
class PmePaymentHistoryItem {
  final String id;
  final String? citoyenName;
  final double montant;
  final String statut;
  final DateTime? createdAt;
  final String? reference;
  final String? paymentMethod;

  PmePaymentHistoryItem({
    required this.id,
    this.citoyenName,
    required this.montant,
    required this.statut,
    this.createdAt,
    this.reference,
    this.paymentMethod,
  });

  factory PmePaymentHistoryItem.fromJson(Map<String, dynamic> json) {
    String? citoyenName;
    final citizen = json['citizen'] ?? json['citoyen'] ?? json['users'];
    if (citizen is Map) citoyenName = citizen['name']?.toString();

    final dateStr = (json['createdAt'] ?? json['created_at'])?.toString();

    return PmePaymentHistoryItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      citoyenName: citoyenName,
      montant: (json['amount'] ?? json['montant'] as num?)?.toDouble() ?? 0.0,
      statut: (json['status'] ?? json['statut'] ?? 'payé').toString(),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr) : null,
      reference: json['reference']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
    );
  }
}

// ─── Waste Report ────────────────────────────────────────────────────────────
class WasteReport {
  final String id;
  final String citizenId;
  final String? citizenName;
  final String? citizenPhone;
  final String category;
  final String size;
  final String? description;
  final String? voiceNoteUrl;
  final int voiceNoteDuration;
  final List<String> photos;
  final LatLng location;
  final String? address;
  final String? commune;
  final String? quartier;
  final String status;
  final String priority;
  final DateTime createdAt;

  WasteReport({
    required this.id,
    required this.citizenId,
    this.citizenName,
    this.citizenPhone,
    required this.category,
    required this.size,
    this.description,
    this.voiceNoteUrl,
    this.voiceNoteDuration = 0,
    required this.photos,
    required this.location,
    this.address,
    this.commune,
    this.quartier,
    required this.status,
    required this.priority,
    required this.createdAt,
  });

  factory WasteReport.fromJson(Map<String, dynamic> json) {
    final citizen = json['citizen'] ?? json['users'];
    String? citizenName;
    String? citizenPhone;
    String citizenId = '';

    if (citizen is Map) {
      citizenName = citizen['name']?.toString();
      citizenPhone = citizen['phone']?.toString();
      citizenId = (citizen['_id'] ?? citizen['id'] ?? '').toString();
    } else if (citizen != null) {
      citizenId = citizen.toString();
    }
    if (citizenId.isEmpty) {
      citizenId = (json['citizen_id'] ?? json['citizenId'] ?? '').toString();
    }

    double lat = 0.0;
    double lng = 0.0;
    String? address;
    String? commune;
    String? quartier;

    final loc = json['location'];
    if (loc is Map) {
      address = loc['address']?.toString();
      commune = loc['commune']?.toString();
      quartier = loc['quartier']?.toString();
      if (loc['coordinates'] is List && (loc['coordinates'] as List).length >= 2) {
        lng = ((loc['coordinates'] as List)[0] as num?)?.toDouble() ?? 0.0;
        lat = ((loc['coordinates'] as List)[1] as num?)?.toDouble() ?? 0.0;
      } else {
        lat = (loc['lat'] ?? loc['latitude'] as num?)?.toDouble() ?? 0.0;
        lng = (loc['lng'] ?? loc['longitude'] as num?)?.toDouble() ?? 0.0;
      }
    }

    lat = lat != 0.0 ? lat : ((json['location_coordinates_lat'] as num?)?.toDouble() ?? 0.0);
    lng = lng != 0.0 ? lng : ((json['location_coordinates_lng'] as num?)?.toDouble() ?? 0.0);

    address ??= json['location_address']?.toString();
    commune ??= json['location_commune']?.toString();
    quartier ??= json['location_quartier']?.toString();

    final dateStr = (json['createdAt'] ?? json['createdat'])?.toString();

    return WasteReport(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      citizenId: citizenId,
      citizenName: citizenName,
      citizenPhone: citizenPhone,
      category: (json['category'] ?? '').toString(),
      size: (json['size'] ?? 'moyen').toString(),
      description: json['description']?.toString(),
      voiceNoteUrl: (json['voiceNoteUrl'] ?? json['voice_note_url'])?.toString(),
      voiceNoteDuration: (json['voiceNoteDuration'] ?? json['voice_note_duration'] as num?)?.toInt() ?? 0,
      photos: List<String>.from(json['photos'] ?? []),
      location: LatLng(lat, lng),
      address: address,
      commune: commune,
      quartier: quartier,
      status: (json['status'] ?? 'reçu').toString(),
      priority: (json['priority'] ?? 'moyenne').toString(),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr) ?? DateTime.now() : DateTime.now(),
    );
  }
}

// ─── PME Notification ────────────────────────────────────────────────────────
class PmeNotification {
  final String id;
  final String title;
  final String message;
  final bool isRead;
  final String type;
  final DateTime createdAt;

  PmeNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.type,
    required this.createdAt,
  });

  factory PmeNotification.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['createdAt'] ?? json['createdat'])?.toString();
    return PmeNotification(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: json['isRead'] ?? json['isread'] ?? false,
      type: (json['type'] ?? 'info').toString(),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr) ?? DateTime.now() : DateTime.now(),
    );
  }
}
