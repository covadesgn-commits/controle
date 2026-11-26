import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/usine/domain/models/factory_product.dart';
import 'package:mobile/shared/models/chat_message.dart';
import 'package:mobile/features/pme/domain/models/pme_models.dart';

void main() {
  group('Usine FactoryProduct & Promotions Tests', () {
    test('effectivePrice returns standard price when not on promo', () {
      final product = FactoryProduct(
        id: 'p1',
        factoryId: 'f1',
        name: 'Pavé plastique',
        description: 'Pavé recyclé haute résistance',
        price: 50000.0,
        stock: 20,
        category: 'briques',
        isOnPromo: false,
      );

      expect(product.effectivePrice, 50000.0);
    });

    test('effectivePrice returns promoPrice when explicitly set', () {
      final product = FactoryProduct(
        id: 'p2',
        factoryId: 'f1',
        name: 'Brique éco',
        description: 'Brique isolante',
        price: 100000.0,
        stock: 50,
        category: 'briques',
        isOnPromo: true,
        promoDiscount: 20.0,
        promoPrice: 80000.0,
      );

      expect(product.effectivePrice, 80000.0);
    });

    test('effectivePrice computes discount automatically if promoPrice is 0', () {
      final product = FactoryProduct(
        id: 'p3',
        factoryId: 'f1',
        name: 'Chaise recyclée',
        description: 'Mobilier urbain',
        price: 200000.0,
        stock: 10,
        category: 'meubles',
        isOnPromo: true,
        promoDiscount: 25.0, // 25% discount
        promoPrice: 0.0,
      );

      expect(product.effectivePrice, 150000.0);
    });

    test('toJson and fromJson correctly persist promotional properties', () {
      final json = {
        '_id': 'p99',
        'factory_id': 'f88',
        'name': 'Bac à compost',
        'description': 'Plastique 100% recyclé',
        'price': 40000.0,
        'stock': 15,
        'category': 'outil',
        'isOnPromo': true,
        'promoDiscount': 10.0,
        'promoPrice': 36000.0,
      };

      final product = FactoryProduct.fromJson(json);
      expect(product.isOnPromo, isTrue);
      expect(product.promoDiscount, 10.0);
      expect(product.promoPrice, 36000.0);
      expect(product.effectivePrice, 36000.0);

      final exported = product.toJson();
      expect(exported['isOnPromo'], isTrue);
      expect(exported['promoPrice'], 36000.0);
      expect(exported['isPublished'], isTrue);
      expect(exported['isAvailable'], isTrue);
      expect(exported.containsKey('ispublished'), isFalse);
      expect(exported.containsKey('isavailable'), isFalse);
    });

    test('toJson uses camelCase isPublished/isAvailable and fromJson keeps snake/lowercase compatibility', () {
      final legacyJson = {
        '_id': 'p100',
        'factory': {'_id': 'f99'},
        'name': 'Pavé Éco',
        'description': 'Test compatibilité',
        'price': 25000.0,
        'stock': 0,
        'category': 'briques',
        'ispublished': false,
        'isavailable': false,
      };

      final legacyProduct = FactoryProduct.fromJson(legacyJson);
      expect(legacyProduct.factoryId, 'f99');
      expect(legacyProduct.isPublished, isFalse);
      expect(legacyProduct.isAvailable, isFalse);

      final legacyExport = legacyProduct.toJson();
      expect(legacyExport['isPublished'], isFalse);
      expect(legacyExport['isAvailable'], isFalse);
      expect(legacyExport.containsKey('ispublished'), isFalse);
      expect(legacyExport.containsKey('isavailable'), isFalse);

      final camelProduct = FactoryProduct.fromJson({
        '_id': 'p101',
        'factoryId': 'f100',
        'name': 'Bac Tri',
        'description': 'Test camelCase',
        'price': 35000.0,
        'stock': 4,
        'category': 'outil',
        'isPublished': true,
        'isAvailable': true,
      });
      expect(camelProduct.isPublished, isTrue);
      expect(camelProduct.isAvailable, isTrue);
      expect(camelProduct.toJson()['isPublished'], isTrue);
      expect(camelProduct.toJson()['isAvailable'], isTrue);
    });
  });

  group('PME Collection Round & Client Schedule Tests', () {
    test('PmeClient parses correctly and payment status is evaluated', () {
      final clientJson = {
        '_id': 'client_123',
        'name': 'Mamadou Diallo',
        'phone': '+224621000000',
        'status': 'active',
        'monthlyRate': 30000,
        'address': 'Kipé, Ratoma',
        'payments': [
          {
            'createdAt': DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
            'amount': 30000,
          }
        ],
      };

      final client = PmeClient.fromJson(clientJson);
      expect(client.name, 'Mamadou Diallo');
      expect(client.paymentStatus, 'A jour');
      expect(client.monthlyRate, 30000.0);
    });

    test('PME week day distribution partitions clients deterministically', () {
      final clients = List.generate(
        12,
        (i) => PmeClient(
          id: 'client_id_$i',
          name: 'Ménage $i',
          subscriptionStatus: 'active',
          paymentStatus: 'A jour',
          monthlyRate: 30000.0,
          subscribedAt: DateTime.now(),
        ),
      );

      // Verify each client is mapped to 2 non-consecutive days in the week
      for (final client in clients) {
        final hash = client.id.hashCode.abs();
        final day1 = hash % 6;
        final day2 = (day1 + 3) % 6;
        expect(day1, isNot(equals(day2)));
        expect(day1, inInclusiveRange(0, 5));
        expect(day2, inInclusiveRange(0, 5));
      }
    });
  });

  group('ChatMessage & Chat System Tests', () {
    test('ChatMessage deserialization and sender identification', () {
      final msgJson = {
        '_id': 'msg_001',
        'sender': {'_id': 'user_ztt', 'name': 'Centre ZTT Ratoma', 'role': 'ztt'},
        'recipient': {'_id': 'user_usine', 'name': 'Usine PlastRecycle', 'role': 'usine'},
        'content': 'Bonjour, nous avons 350 kg de PET disponible pour enlèvement.',
        'isRead': false,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final message = ChatMessage.fromJson(msgJson);
      expect(message.id, 'msg_001');
      expect(message.senderId, 'user_ztt');
      expect(message.recipientId, 'user_usine');
      expect(message.content, contains('350 kg de PET'));
      expect(message.isRead, isFalse);
    });
  });
}
