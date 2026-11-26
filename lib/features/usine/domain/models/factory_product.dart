class FactoryProduct {
  final String id;
  final String factoryId;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String category;
  final String? imageUrl;
  final bool isPublished;
  final bool? _isAvailable;
  final bool isOnPromo;
  final double promoDiscount;
  final double promoPrice;
  final DateTime? createdat;

  bool get isAvailable => _isAvailable ?? (stock > 0);

  FactoryProduct({
    required this.id,
    required this.factoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.category,
    this.imageUrl,
    this.isPublished = true,
    bool? isAvailable,
    this.isOnPromo = false,
    this.promoDiscount = 0.0,
    this.promoPrice = 0.0,
    this.createdat,
  }) : _isAvailable = isAvailable;

  /// Returns effective price (promotional price if active, otherwise standard price)
  double get effectivePrice {
    if (isOnPromo) {
      if (promoPrice > 0) return promoPrice;
      if (promoDiscount > 0) return price * (1 - promoDiscount / 100);
    }
    return price;
  }

  factory FactoryProduct.fromJson(Map<String, dynamic> json) {
    String factoryId = '';
    final factoryRaw = json['factory'];
    if (factoryRaw is Map) {
      factoryId = (factoryRaw['_id'] ?? factoryRaw['id'] ?? '').toString();
    } else if (factoryRaw != null) {
      factoryId = factoryRaw.toString();
    }
    if (factoryId.isEmpty) {
      factoryId = (json['factory_id'] ?? json['factoryId'] ?? '').toString();
    }

    final stock = (json['stock'] as num?)?.toInt() ?? 0;
    final dateStr = (json['createdAt'] ?? json['createdat'])?.toString();
    final publishedRaw = json['isPublished'] ?? json['ispublished'];
    final availableRaw = json['isAvailable'] ?? json['isavailable'];
    final isPromo = (json['isOnPromo'] ?? json['is_on_promo'] ?? false) == true;
    final discount = (json['promoDiscount'] ?? json['promo_discount'] as num?)?.toDouble() ?? 0.0;
    final pPrice = (json['promoPrice'] ?? json['promo_price'] as num?)?.toDouble() ?? 0.0;

    return FactoryProduct(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      factoryId: factoryId,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      stock: stock,
      category: (json['category'] ?? 'outil').toString(),
      imageUrl: (json['images'] as List?)?.isNotEmpty == true ? (json['images'] as List).first.toString() : null,
      isPublished: publishedRaw is bool ? publishedRaw : true,
      isAvailable: availableRaw is bool ? availableRaw : null,
      isOnPromo: isPromo,
      promoDiscount: discount,
      promoPrice: pPrice,
      createdat: dateStr != null ? DateTime.tryParse(dateStr) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final effectiveP = promoPrice > 0
        ? promoPrice
        : (isOnPromo && promoDiscount > 0 ? price * (1 - promoDiscount / 100) : price);

    return {
      'factory_id': factoryId,
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      'category': category,
      'images': imageUrl != null ? [imageUrl] : [],
      'isPublished': isPublished,
      'isAvailable': isAvailable,
      'currency': 'GNF',
      'isOnPromo': isOnPromo,
      'promoDiscount': promoDiscount,
      'promoPrice': effectiveP,
    };
  }
}
