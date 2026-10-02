import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/citoyen/presentation/providers/cart_provider.dart';

void main() {
  group('Phase 5: Marketplace Citoyen Cart & Orders Unit Tests', () {
    late CartNotifier notifier;

    setUp(() {
      notifier = CartNotifier();
    });

    test('Cart starts empty', () {
      expect(notifier.state.isEmpty, isTrue);
      expect(notifier.state.totalQuantity, 0);
      expect(notifier.state.totalAmount, 0.0);
    });

    test('Add regular product to cart computes subtotal properly', () {
      final product = {
        'id': 'prod_123',
        'name': 'Pavé Écologique 10x20',
        'category': 'pavés',
        'price': 15000,
        'rawPrice': 15000,
        'stock': 50,
        'unit': 'm²',
      };

      notifier.addItem(product, quantity: 2);

      expect(notifier.state.items.length, 1);
      final item = notifier.state.items.first;
      expect(item.productId, 'prod_123');
      expect(item.name, 'Pavé Écologique 10x20');
      expect(item.quantity, 2);
      expect(item.price, 15000.0);
      expect(item.subtotal, 30000.0);
      expect(notifier.state.totalQuantity, 2);
      expect(notifier.state.totalAmount, 30000.0);
    });

    test('Add promotional product uses promoPrice or discount', () {
      final promoProduct = {
        'id': 'prod_promo',
        'name': 'Brique compressée',
        'price': 20000,
        'rawPrice': 20000,
        'isOnPromo': true,
        'promoPrice': 16000,
        'stock': 100,
      };

      notifier.addItem(promoProduct, quantity: 3);

      final item = notifier.state.items.first;
      expect(item.price, 16000.0);
      expect(item.subtotal, 48000.0);
      expect(notifier.state.totalAmount, 48000.0);
    });

    test('Adding same product increments quantity without exceeding stock', () {
      final product = {
        'id': 'prod_stock',
        'name': 'Chaise Recyclée',
        'price': 45000,
        'rawPrice': 45000,
        'stock': 5,
      };

      notifier.addItem(product, quantity: 3);
      notifier.addItem(product, quantity: 4); // Total requested 7, but stock is 5

      expect(notifier.state.items.length, 1);
      expect(notifier.state.items.first.quantity, 5);
      expect(notifier.state.totalAmount, 5 * 45000.0);
    });

    test('Update and remove items from cart', () {
      final p1 = {'id': 'p1', 'name': 'Item 1', 'price': 10000, 'rawPrice': 10000, 'stock': 10};
      final p2 = {'id': 'p2', 'name': 'Item 2', 'price': 5000, 'rawPrice': 5000, 'stock': 10};

      notifier.addItem(p1, quantity: 1);
      notifier.addItem(p2, quantity: 2);

      expect(notifier.state.items.length, 2);
      expect(notifier.state.totalQuantity, 3);

      // Update quantity
      notifier.updateQuantity('p2', 4);
      expect(notifier.state.items.firstWhere((i) => i.productId == 'p2').quantity, 4);

      // Decrement to 0 removes
      notifier.updateQuantity('p1', 0);
      expect(notifier.state.items.length, 1);
      expect(notifier.state.items.first.productId, 'p2');

      // Clear cart
      notifier.clear();
      expect(notifier.state.isEmpty, isTrue);
    });

    test('toOrderItem format matches backend expected schema', () {
      final item = CartItem(
        productId: '65a0b1c2d3e4f50123456789',
        name: 'Pavé recyclé',
        price: 12000,
        rawPrice: 12000,
        quantity: 10,
      );

      final payload = item.toOrderItem();
      expect(payload['productId'], '65a0b1c2d3e4f50123456789');
      expect(payload['quantity'], 10);
    });
  });
}
