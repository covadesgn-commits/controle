import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class CartItem {
  final String productId;
  final String name;
  final double price; // Effective unit price in GNF
  final double rawPrice;
  final int quantity;
  final String? image;
  final String? factoryId;
  final String category;
  final int stock;
  final String unit;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.rawPrice,
    required this.quantity,
    this.image,
    this.factoryId,
    this.category = 'Recyclé',
    this.stock = 99,
    this.unit = 'unité',
  });

  double get subtotal => price * quantity;

  CartItem copyWith({
    String? productId,
    String? name,
    double? price,
    double? rawPrice,
    int? quantity,
    String? image,
    String? factoryId,
    String? category,
    int? stock,
    String? unit,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      rawPrice: rawPrice ?? this.rawPrice,
      quantity: quantity ?? this.quantity,
      image: image ?? this.image,
      factoryId: factoryId ?? this.factoryId,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
    );
  }

  Map<String, dynamic> toOrderItem() {
    return {
      'productId': productId,
      'quantity': quantity,
    };
  }
}

class CartState {
  final List<CartItem> items;

  const CartState({this.items = const []});

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount => items.fold(0.0, (sum, item) => sum + item.subtotal);

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;

  CartState copyWith({List<CartItem>? items}) {
    return CartState(items: items ?? this.items);
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addItem(Map<String, dynamic> product, {int quantity = 1}) {
    final String productId = (product['id'] ?? product['_id']).toString();
    final String name = (product['name'] ?? product['title'] ?? 'Produit').toString();
    
    // Effective price computation
    final double rawPrice = (product['rawPrice'] as num?)?.toDouble() ?? 
                            (product['price'] as num?)?.toDouble() ?? 0.0;
    final bool isOnPromo = product['isOnPromo'] == true;
    final double promoPrice = (product['promoPrice'] as num?)?.toDouble() ?? 0.0;
    final double promoDiscount = (product['promoDiscount'] as num?)?.toDouble() ?? 0.0;

    double effectivePrice = rawPrice;
    if (isOnPromo && promoPrice > 0) {
      effectivePrice = promoPrice;
    } else if (isOnPromo && promoDiscount > 0) {
      effectivePrice = rawPrice * (1 - promoDiscount / 100);
    }

    final int maxStock = (product['stock'] as num?)?.toInt() ?? 99;
    final String? image = product['image'] as String? ?? 
      ((product['images'] is List && (product['images'] as List).isNotEmpty)
        ? (product['images'] as List)[0]?.toString()
        : null);

    final String? factoryId = product['factory'] != null
      ? (product['factory'] is Map ? product['factory']['_id']?.toString() : product['factory']?.toString())
      : null;

    final existingIndex = state.items.indexWhere((item) => item.productId == productId);

    if (existingIndex >= 0) {
      final existingItem = state.items[existingIndex];
      final newQty = (existingItem.quantity + quantity).clamp(1, maxStock);
      final updatedList = List<CartItem>.from(state.items);
      updatedList[existingIndex] = existingItem.copyWith(quantity: newQty);
      state = state.copyWith(items: updatedList);
    } else {
      final newItem = CartItem(
        productId: productId,
        name: name,
        price: effectivePrice,
        rawPrice: rawPrice,
        quantity: quantity.clamp(1, maxStock),
        image: image,
        factoryId: factoryId,
        category: (product['category'] ?? 'Recyclé').toString(),
        stock: maxStock,
        unit: (product['unit'] ?? 'unité').toString(),
      );
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  void updateQuantity(String productId, int newQuantity) {
    if (newQuantity <= 0) {
      removeItem(productId);
      return;
    }
    final updatedList = state.items.map((item) {
      if (item.productId == productId) {
        return item.copyWith(quantity: newQuantity.clamp(1, item.stock));
      }
      return item;
    }).toList();
    state = state.copyWith(items: updatedList);
  }

  void removeItem(String productId) {
    state = state.copyWith(
      items: state.items.where((item) => item.productId != productId).toList(),
    );
  }

  void clear() {
    state = const CartState(items: []);
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  // Blocage 4 — cache de session : le panier appartient au compte
  // connecté. Quand l'utilisateur change, le notifier est recréé vide
  // au lieu de garder les articles de l'utilisateur précédent.
  ref.watch(currentUserProvider);
  return CartNotifier();
});
