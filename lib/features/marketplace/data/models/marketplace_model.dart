/// **MarketplaceModel**
/// 
/// **Rôle Métier :**
/// Ce modèle représente un produit recyclé en vente sur la marketplace de CoVaDeS. Ces produits
/// sont fabriqués par des usines à partir de matières premières issues des centres de tri ZTT,
/// bouclant ainsi la boucle de l'économie circulaire.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)** de la feature `marketplace`.
class MarketplaceModel {
  final String id;
  final String factoryId;
  final String name;
  final String? description;
  final List<String> images;
  final double price;
  final String currency; // 'XOF' par défaut
  final int stock;
  final String category;
  final List<String> materials;
  final bool isAvailable;
  final bool isPublished;
  final DateTime? publishedDate;
  final double ratingAverage;
  final int ratingCount;
  final int salesTotalSold;
  final double salesTotalRevenue;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  MarketplaceModel({
    required this.id,
    required this.factoryId,
    required this.name,
    this.description,
    required this.images,
    required this.price,
    this.currency = 'XOF',
    this.stock = 0,
    required this.category,
    required this.materials,
    this.isAvailable = true,
    this.isPublished = true,
    this.publishedDate,
    this.ratingAverage = 0.0,
    this.ratingCount = 0,
    this.salesTotalSold = 0,
    this.salesTotalRevenue = 0.0,
    this.createdAt,
    this.updatedAt,
  });

  factory MarketplaceModel.fromJson(Map<String, dynamic> json) {
    return MarketplaceModel(
      id: json['id'] as String,
      factoryId: json['factory_id'] as String? ?? json['factoryId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      images: json['images'] != null ? List<String>.from(json['images'] as List) : [],
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'XOF',
      stock: json['stock'] as int? ?? 0,
      category: json['category'] as String? ?? 'Inconnu',
      materials: json['materials'] != null ? List<String>.from(json['materials'] as List) : [],
      isAvailable: json['isavailable'] as bool? ?? json['isAvailable'] as bool? ?? true,
      isPublished: json['ispublished'] as bool? ?? json['isPublished'] as bool? ?? true,
      publishedDate: json['publisheddate'] != null 
          ? DateTime.tryParse(json['publisheddate'] as String) 
          : (json['publishedDate'] != null ? DateTime.tryParse(json['publishedDate'] as String) : null),
      ratingAverage: (json['rating_average'] as num?)?.toDouble() ?? (json['ratingAverage'] as num?)?.toDouble() ?? 0.0,
      ratingCount: json['rating_count'] as int? ?? json['ratingCount'] as int? ?? 0,
      salesTotalSold: json['sales_totalsold'] as int? ?? json['sales_totalSold'] as int? ?? 0,
      salesTotalRevenue: (json['sales_totalrevenue'] as num?)?.toDouble() ?? (json['sales_totalRevenue'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['createdat'] != null 
          ? DateTime.tryParse(json['createdat'] as String) 
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null),
      updatedAt: json['updatedat'] != null 
          ? DateTime.tryParse(json['updatedat'] as String) 
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'] as String) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'factory_id': factoryId,
      'name': name,
      'description': description,
      'images': images,
      'price': price,
      'currency': currency,
      'stock': stock,
      'category': category,
      'materials': materials,
      'isavailable': isAvailable,
      'ispublished': isPublished,
      'publisheddate': publishedDate?.toIso8601String(),
      'rating_average': ratingAverage,
      'rating_count': ratingCount,
      'sales_totalsold': salesTotalSold,
      'sales_totalrevenue': salesTotalRevenue,
      'createdat': createdAt?.toIso8601String(),
      'updatedat': updatedAt?.toIso8601String(),
    };
  }

  MarketplaceModel copyWith({
    String? id,
    String? factoryId,
    String? name,
    String? description,
    List<String>? images,
    double? price,
    String? currency,
    int? stock,
    String? category,
    List<String>? materials,
    bool? isAvailable,
    bool? isPublished,
    DateTime? publishedDate,
    double? ratingAverage,
    int? ratingCount,
    int? salesTotalSold,
    double? salesTotalRevenue,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MarketplaceModel(
      id: id ?? this.id,
      factoryId: factoryId ?? this.factoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      images: images ?? this.images,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      stock: stock ?? this.stock,
      category: category ?? this.category,
      materials: materials ?? this.materials,
      isAvailable: isAvailable ?? this.isAvailable,
      isPublished: isPublished ?? this.isPublished,
      publishedDate: publishedDate ?? this.publishedDate,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      salesTotalSold: salesTotalSold ?? this.salesTotalSold,
      salesTotalRevenue: salesTotalRevenue ?? this.salesTotalRevenue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
