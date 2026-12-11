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
  });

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

    return PmeProfile(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      avatar: json['avatar'],
      businessName: infoJson?['businessName'] ?? infoJson?['businessname'],
      licenseNumber: infoJson?['licenseNumber'] ?? infoJson?['licensenumber'],
      ifu: infoJson?['ifu'],
      rccm: infoJson?['rccm'],
      representativeName: infoJson?['representativeName'] ?? infoJson?['representative_name'],
      locationAddress: address?.toString(),
      locationCommune: commune?.toString(),
      locationQuartier: quartier?.toString(),
      latitude: lat,
      longitude: lng,
      zoneId: (infoJson?['zone'] is Map ? infoJson!['zone']['_id'] : infoJson?['zone'])?.toString() ?? infoJson?['zone_id']?.toString(),
    );
  }
}

// ─── PME Collector ──────────────────────────────────────────────────────────
/// Collecteur rattaché à la PME (GET /api/pme/collectors).
/// L'API renvoie nom, téléphone, email et rôle ; ni zone ni statut ne sont
/// exposés par cet endpoint.
class PmeCollector {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String role;

  PmeCollector({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.role = 'collector',
  });

  factory PmeCollector.fromJson(Map<String, dynamic> json) {
    return PmeCollector(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Collecteur').toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      role: (json['role'] ?? 'collector').toString(),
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
  final String subscriptionStatus; // 'active', 'inactive'
  final String paymentStatus;      // 'A jour', 'En retard', 'Non payé'
  final double monthlyRate;
  final DateTime? lastPaymentDate;
  final DateTime subscribedAt;

  PmeClient({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    required this.subscriptionStatus,
    required this.paymentStatus,
    required this.monthlyRate,
    this.lastPaymentDate,
    required this.subscribedAt,
  });

  factory PmeClient.fromJson(Map<String, dynamic> json) {
    final citizen = json['citizen'] ?? json['citoyen'] ?? json['users'];
    Map<String, dynamic> user = {};
    if (citizen is Map) {
      user = Map<String, dynamic>.from(citizen);
    }

    final payments = json['payments'] as List<dynamic>? ?? [];

    String paymentStatus = 'Non payé';
    DateTime? lastPaymentDate;
    if (payments.isNotEmpty) {
      final latest = payments.first as Map<String, dynamic>;
      final dateStr = (latest['createdAt'] ?? latest['createdat'] ?? latest['datePaiement'])?.toString();
      lastPaymentDate = dateStr != null ? DateTime.tryParse(dateStr) : null;

      if (lastPaymentDate != null) {
        final daysSince = DateTime.now().difference(lastPaymentDate).inDays;
        if (daysSince <= 35) {
          paymentStatus = 'A jour';
        } else if (daysSince <= 60) {
          paymentStatus = 'En retard';
        } else {
          paymentStatus = 'Non payé';
        }
      }
    }

    final addressStr = user['location']?['address'] ?? user['location_address'] ?? json['address'];
    final subAtStr = (json['startDate'] ?? json['createdAt'] ?? json['createdat'])?.toString();

    return PmeClient(
      id: (user['_id'] ?? user['id'] ?? json['_id'] ?? json['id'] ?? json['citizen_id'] ?? json['citizen'] ?? '').toString(),
      name: (user['name'] ?? json['name'] ?? 'Inconnu').toString(),
      phone: (user['phone'] ?? json['phone'])?.toString(),
      email: (user['email'] ?? json['email'])?.toString(),
      address: addressStr?.toString(),
      subscriptionStatus: (json['status'] ?? json['statut'] ?? 'active').toString(),
      paymentStatus: paymentStatus,
      monthlyRate: (json['amount'] ?? json['montant'] as num?)?.toDouble() ?? 30000.0,
      lastPaymentDate: lastPaymentDate,
      subscribedAt: subAtStr != null ? DateTime.tryParse(subAtStr) ?? DateTime.now() : DateTime.now(),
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

  PmePaymentHistoryItem({
    required this.id,
    this.citoyenName,
    required this.montant,
    required this.statut,
    this.createdAt,
    this.reference,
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
      statut: (json['status'] ?? json['statut'] ?? 'pending').toString(),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr) : null,
      reference: json['reference']?.toString(),
    );
  }
}

// ─── Facture PME ─────────────────────────────────────────────────────────────
// Factures dérivées des abonnements (GET /api/pme/invoices, 200, 6 factures).
// Correctif V2 blocage 14 : aucun écran « Factures » n'existait dans l'app.
class PmeInvoice {
  final String id;
  final String reference;
  final String? citoyenName;
  final String? citizenPhone;
  final double amount;
  final String status;
  final DateTime? issueDate;
  final DateTime? dueDate;
  final String? paymentMethod;

  PmeInvoice({
    required this.id,
    required this.reference,
    this.citoyenName,
    this.citizenPhone,
    required this.amount,
    required this.status,
    this.issueDate,
    this.dueDate,
    this.paymentMethod,
  });

  factory PmeInvoice.fromJson(Map<String, dynamic> json) {
    String? citoyenName = json['citoyenName']?.toString();
    final citizen = json['citizen'] ?? json['citoyen'];
    if (citoyenName == null && citizen is Map) {
      citoyenName = citizen['name']?.toString();
    }
    DateTime? parseDate(dynamic v) {
      final s = v?.toString();
      return s != null ? DateTime.tryParse(s) : null;
    }

    return PmeInvoice(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      reference: (json['reference'] ?? json['invoiceNumber'] ?? '').toString(),
      citoyenName: citoyenName,
      citizenPhone:
          (json['citizenPhone'] ?? (citizen is Map ? citizen['phone'] : null))?.toString(),
      amount: (json['amount'] ?? json['montant'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] ?? json['statut'] ?? 'pending').toString(),
      issueDate: parseDate(json['issueDate'] ?? json['createdAt']),
      dueDate: parseDate(json['dueDate'] ?? json['endDate']),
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
