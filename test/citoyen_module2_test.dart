import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/services/api_client.dart';
import 'package:mobile/core/theme/theme.dart';
import 'package:mobile/features/abonnements/data/models/abonnement_model.dart';
import 'package:mobile/features/abonnements/domain/repositories/abonnement_repository.dart';
import 'package:mobile/features/abonnements/domain/services/payment_service.dart';
import 'package:mobile/features/abonnements/presentation/providers/abonnement_providers.dart';
import 'package:mobile/features/citoyen/data/repositories/citoyen_repository.dart';
import 'package:mobile/features/citoyen/presentation/providers/cart_provider.dart';
import 'package:mobile/features/citoyen/presentation/providers/citoyen_providers.dart';
import 'package:mobile/features/citoyen/presentation/screens/citoyen_marketplace_screen.dart';
import 'package:mobile/features/citoyen/presentation/screens/citoyen_orders_screen.dart';
import 'package:mobile/features/citoyen/presentation/screens/citoyen_prestation_screen.dart';
import 'package:mobile/features/citoyen/presentation/screens/citoyen_profil_screen.dart';
import 'package:mobile/features/citoyen/presentation/screens/product_detail_screen.dart';

class _FakeCitoyenApiClient implements ApiClient {
  final Future<Response<dynamic>> Function(String path, Map<String, dynamic>? query)? onGet;
  final Future<Response<dynamic>> Function(String path, dynamic data)? onPost;
  final Future<Response<dynamic>> Function(String path, dynamic data)? onPut;

  _FakeCitoyenApiClient({this.onGet, this.onPost, this.onPut});

  @override
  Dio get dio => throw UnimplementedError();

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    if (onGet != null) return onGet!(path, queryParameters);
    throw UnimplementedError();
  }

  @override
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    if (onPost != null) return onPost!(path, data);
    throw UnimplementedError();
  }

  @override
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    if (onPut != null) return onPut!(path, data);
    throw UnimplementedError();
  }

  @override
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }
}

class _DummyAbonnementRepo implements AbonnementRepository {
  @override
  Future<void> cancelActiveAbonnement() async {}

  @override
  Future<AbonnementModel?> getActiveAbonnement() async => null;

  @override
  Future<List<Map<String, dynamic>>> getAvailablePMEs({
    required String commune,
    String? quartier,
    String? administrativeAddress,
  }) async =>
      [];

  @override
  Future<List<AbonnementModel>> getCitizenAbonnements() async => [];

  @override
  Future<Map<String, dynamic>?> getPmeDetails(String pmeId) async => null;

  @override
  Future<PaiementResult> processSubscriptionPayment({
    required String pmeId,
    required double amount,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> sendPrestationRequest({
    required String pmeId,
    required String eventType,
    required String wasteType,
    required String peopleCount,
    required String city,
    required String commune,
    String? notes,
  }) async {}
}

void main() {
  group('Module 2 — CitoyenRepository & PaymentService Backend V1.0 Contracts', () {
    test('getMyPrestations calls GET /api/abonnements/my-prestations', () async {
      final api = _FakeCitoyenApiClient(
        onGet: (path, _) async {
          expect(path, '/api/abonnements/my-prestations');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': [
                {
                  '_id': 'prest_1',
                  'eventType': 'Mariage',
                  'wasteType': 'Boissons en verre',
                  'peopleCount': '300',
                  'status': 'accepted',
                  'location': {'city': 'Conakry', 'commune': 'Ratoma'},
                  'pme': {'name': 'CleanConakry PME'},
                }
              ],
            },
          );
        },
      );

      final repo = CitoyenRepository(api);
      final list = await repo.getMyPrestations();
      expect(list, hasLength(1));
      expect(list.first['eventType'], 'Mariage');
      expect(list.first['status'], 'accepted');
    });

    test('updateProfile and changePassword send exact /api/auth payloads', () async {
      final api = _FakeCitoyenApiClient(
        onPut: (path, data) async {
          if (path == '/api/auth/profile') {
            expect(data['name'], 'Mamadou Camara');
            expect(data['email'], 'mamadou@covades.gn');
            expect(data['location']['commune'], 'Dixinn');
            return Response(
              requestOptions: RequestOptions(path: path),
              statusCode: 200,
              data: {
                'success': true,
                'data': {'_id': 'u1', 'name': 'Mamadou Camara'},
              },
            );
          }
          expect(path, '/api/auth/change-password');
          expect(data['currentPassword'], 'oldPass123');
          expect(data['newPassword'], 'newPass456');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': {'message': 'Password changed successfully'},
            },
          );
        },
      );

      final repo = CitoyenRepository(api);
      final updated = await repo.updateProfile(
        name: 'Mamadou Camara',
        email: 'mamadou@covades.gn',
        location: {'city': 'Conakry', 'commune': 'Dixinn'},
      );
      expect(updated['name'], 'Mamadou Camara');

      final msg = await repo.changePassword(
        currentPassword: 'oldPass123',
        newPassword: 'newPass456',
      );
      expect(msg, 'Password changed successfully');
    });

    test('createPayment and verifyPayment respect POST /api/payments and /verify schemas', () async {
      final api = _FakeCitoyenApiClient(
        onPost: (path, data) async {
          if (path == '/api/payments') {
            expect(data['amount'], 30000.0);
            expect(data['type'], 'orange_money');
            expect(data['purpose'], 'subscription');
            expect(
              data['relatedEntity'],
              {'type': 'subscription', 'id': '65a0b1c2d3e4f50123456789'},
            );
            expect(data['phoneNumber'], '622112233');
            return Response(
              requestOptions: RequestOptions(path: path),
              statusCode: 201,
              data: {
                'success': true,
                'data': {
                  'payment': {'_id': 'pay_1', 'status': 'pending'},
                  'transactionId': 'OM_SIM_999',
                },
              },
            );
          }
          expect(path, '/api/payments/pay_1/verify');
          expect(data['transactionId'], 'OM_SIM_999');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': {'status': 'completed'},
            },
          );
        },
      );

      final related = {'type': 'subscription', 'id': '65a0b1c2d3e4f50123456789'};
      final service = OrangeMoneyPaymentService(_DummyAbonnementRepo(), api);
      final created = await service.createPayment(
        amount: 30000.0,
        type: 'orange_money',
        purpose: 'subscription',
        relatedEntity: related,
        phoneNumber: '622112233',
      );
      expect(created['transactionId'], 'OM_SIM_999');

      final repo = CitoyenRepository(api);
      final createdFromRepo = await repo.createPayment(
        amount: 30000.0,
        type: 'orange_money',
        purpose: 'subscription',
        relatedEntity: related,
        phoneNumber: '622112233',
      );
      expect(createdFromRepo['transactionId'], 'OM_SIM_999');

      final verified = await service.verifyPayment(
        paymentId: 'pay_1',
        transactionId: 'OM_SIM_999',
      );
      expect(verified['status'], 'completed');
    });

    test('getProducts parses /api/marketplace/products with materials and ratings', () async {
      final api = _FakeCitoyenApiClient(
        onGet: (path, _) async {
          expect(path, '/api/marketplace/products');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': [
                {
                  '_id': 'prod_1',
                  'name': 'Pavé Plastique Éco',
                  'category': 'briques',
                  'price': 20000,
                  'stock': 15,
                  'unit': 'm²',
                  'isOnPromo': true,
                  'promoDiscount': 15,
                  'promoPrice': 17000,
                  'recycledMaterialPercentage': 95,
                  'materials': ['plastique'],
                  'rating': {'average': 4.8, 'count': 12},
                  'sales': {'totalSold': 40},
                }
              ],
            },
          );
        },
      );

      final repo = CitoyenRepository(api);
      final products = await repo.getProducts();
      expect(products, hasLength(1));
      expect(products.first['recycledMaterialPercentage'], 95.0);
      expect(products.first['materials'], ['plastique']);
      expect(products.first['ratingAverage'], 4.8);
      expect(products.first['totalSold'], 40);
    });
  });

  group('Module 2 — Citoyen & Marketplace Widget Tests', () {
    final sampleProducts = [
      {
        'id': 'prod_1',
        'name': 'Pavé Plastique Éco',
        'title': 'Pavé Plastique Éco',
        'category': 'briques',
        'description': 'Pavé haute résistance fabriqué à Conakry.',
        'rawPrice': 20000.0,
        'price': '20000 GNF',
        'isOnPromo': true,
        'promoDiscount': 20.0,
        'promoPrice': 16000.0,
        'stock': 12,
        'unit': 'm²',
        'recycledMaterialPercentage': 95.0,
        'materials': ['plastique'],
      },
      {
        'id': 'prod_2',
        'name': 'Banc Urbain Recyclé',
        'title': 'Banc Urbain Recyclé',
        'category': 'meuble',
        'description': 'Mobilier extérieur durable.',
        'rawPrice': 120000.0,
        'price': '120000 GNF',
        'isOnPromo': false,
        'promoDiscount': 0.0,
        'promoPrice': 0.0,
        'stock': 4,
        'unit': 'unité',
        'recycledMaterialPercentage': 80.0,
        'materials': ['plastique', 'métal'],
      },
    ];

    testWidgets('CitoyenMarketplaceScreen renders promo banner, circular categories and filters by category',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productsProvider.overrideWith((ref) async => sampleProducts),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CitoyenMarketplaceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('OFFRE -20%'), findsOneWidget);
      expect(find.text('Pavé Plastique Éco'), findsWidgets);
      expect(find.text('Banc Urbain Recyclé'), findsOneWidget);

      // Filter by "Meubles"
      await tester.tap(find.text('Meubles'));
      await tester.pumpAndSettle();
      expect(find.text('Banc Urbain Recyclé'), findsOneWidget);
      expect(find.text('Pavé Plastique Éco'), findsNothing);
    });

    testWidgets('ProductDetailScreen renders specs, materials and adds selected quantity to cart',
        (WidgetTester tester) async {
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.lightTheme,
                home: ProductDetailScreen(product: sampleProducts.first),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pavé Plastique Éco'), findsOneWidget);
      expect(find.text('12 en stock'), findsOneWidget);
      expect(find.text('95% recyclé'), findsOneWidget);
      expect(find.text('Matières valorisées'), findsOneWidget);

      // Increment quantity to 2 and add to cart
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ajouter au panier'));
      await tester.pumpAndSettle();

      expect(container.read(cartProvider).totalQuantity, 2);
    });

    testWidgets('CitoyenPrestationScreen displays Mes demandes tab from myPrestationsProvider',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myPrestationsProvider.overrideWith(
              (ref) async => [
                {
                  '_id': 'pr_1',
                  'eventType': 'Conférence',
                  'wasteType': 'Papier',
                  'peopleCount': '150',
                  'status': 'accepted',
                  'location': {'commune': 'Kaloum'},
                  'pme': {'name': 'PME Kaloum Propre'},
                }
              ],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CitoyenPrestationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mes demandes'));
      await tester.pumpAndSettle();

      expect(find.text('Conférence'), findsOneWidget);
      expect(find.text('PME : PME Kaloum Propre'), findsOneWidget);
      expect(find.text('Acceptée'), findsOneWidget);
    });

    testWidgets('CitoyenOrdersScreen renders with theme.dart and status badges',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myOrdersProvider.overrideWith(
              (ref) async => [
                {
                  '_id': '65a0b1c2d3e4f50123456789',
                  'orderStatus': 'shipped',
                  'totalAmount': 32000,
                  'paymentMethod': 'orange_money',
                  'shippingAddress': {'commune': 'Ratoma', 'address': 'Kipé'},
                  'items': [
                    {'name': 'Pavé Plastique Éco', 'quantity': 2, 'price': 16000}
                  ],
                }
              ],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CitoyenOrdersScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('En livraison'), findsOneWidget);
      expect(find.text('Pavé Plastique Éco'), findsOneWidget);
    });

    testWidgets('CitoyenProfilScreen renders in dark theme with edit and password actions',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith(
              (ref) async => {
                'name': 'Fatoumata Diallo',
                'phone': '622445566',
                'email': 'f.diallo@covades.gn',
                'city': 'Conakry',
                'commune': 'Ratoma',
              },
            ),
            reportCountProvider.overrideWith((ref) async => 3),
            activeAbonnementProvider.overrideWith((ref) async => null),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CitoyenProfilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fatoumata Diallo'), findsOneWidget);
      expect(find.text('Ratoma, Conakry'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Modifier mes informations'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('Modifier mes informations'), findsOneWidget);
      expect(find.text('Changer mon mot de passe'), findsOneWidget);
    });
  });
}
