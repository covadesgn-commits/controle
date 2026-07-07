class FactoryModel {
  final String id;
  final String name;
  final String description;
  final List<String> specializedWasteTypes;
  final String address;
  final String phone;
  final String email;

  FactoryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.specializedWasteTypes,
    required this.address,
    required this.phone,
    required this.email,
  });

  factory FactoryModel.fromJson(Map<String, dynamic> json) {
    final info = json['factory_info'];
    Map<String, dynamic>? infoMap;
    if (info is Map) {
      infoMap = Map<String, dynamic>.from(info);
    } else if (info is List && info.isNotEmpty && info.first is Map) {
      infoMap = Map<String, dynamic>.from(info.first as Map);
    }

    final materials = infoMap?['materialsaccepted'] ?? json['specialized_waste_types'];

    return FactoryModel(
      id: json['id'] as String,
      name: infoMap?['factoryname'] as String? ?? json['name'] as String? ?? '',
      description: infoMap?['industrytype'] as String? ?? json['description'] as String? ?? '',
      specializedWasteTypes: materials is List
          ? materials.map((e) => e.toString()).toList()
          : List<String>.from(json['specialized_waste_types'] ?? []),
      address: infoMap?['address'] as String? ?? json['location_address'] as String? ?? json['address'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
    );
  }
}
