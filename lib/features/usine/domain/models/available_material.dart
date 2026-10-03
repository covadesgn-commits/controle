class AvailableMaterial {
  final String id;
  final String material;
  final double quantity;
  final String unit;
  final double pricePerUnit;
  final String zttId;
  final Map<String, dynamic>? zttInfo;
  final String status;

  AvailableMaterial({
    required this.id,
    required this.material,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    required this.zttId,
    this.zttInfo,
    required this.status,
  });

  factory AvailableMaterial.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? zttInfo;
    String zttId = '';

    final zttRaw = json['ztt'] ?? json['users'];
    if (zttRaw is Map<String, dynamic>) {
      zttInfo = zttRaw;
      zttId = (zttRaw['_id'] ?? zttRaw['id'] ?? '').toString();
    } else if (zttRaw != null) {
      zttId = zttRaw.toString();
    }
    if (zttId.isEmpty) {
      zttId = (json['ztt_id'] ?? json['zttId'] ?? '').toString();
    }

    return AvailableMaterial(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      material: (json['material'] ?? 'Matière').toString(),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: (json['unit'] ?? 'kg').toString(),
      pricePerUnit: (json['pricePerUnit'] ?? json['priceperunit'] as num?)?.toDouble() ?? 0.0,
      zttId: zttId,
      zttInfo: zttInfo,
      status: (json['status'] ?? 'disponible').toString(),
    );
  }

  String get zttName => zttInfo?['name'] ?? zttInfo?['centerName'] ?? zttInfo?['companyName'] ?? 'ZTT Partenaire';
}
