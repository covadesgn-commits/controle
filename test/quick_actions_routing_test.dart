import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/services/token_storage_service.dart';
import 'package:mobile/features/auth/presentation/screens/quick_actions_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorageService.init();
    await TokenStorageService.clearToken();
  });

  group('QuickActionsPage & Routing Tests', () {
    testWidgets('Renders all 6 shortcut action items correctly', (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/quick_actions',
        routes: [
          GoRoute(
            path: '/quick_actions',
            builder: (context, state) => const QuickActionsPage(),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => Scaffold(
              body: Text('Login screen redirect: ${state.uri.queryParameters['redirect']}'),
            ),
          ),
          GoRoute(
            path: '/report_waste',
            builder: (context, state) => const Scaffold(
              body: Text('Report Waste Screen'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Check title and badge
      expect(find.text('Accès Rapide'), findsOneWidget);
      expect(find.text('Services & Raccourcis'), findsOneWidget);

      // Check all 6 shortcuts
      expect(find.text('Signaler un déchet'), findsOneWidget);
      expect(find.text("S'abonner à une PME"), findsOneWidget);
      expect(find.text('Marketplace'), findsOneWidget);
      expect(find.text('Suivi des collectes'), findsOneWidget);
      expect(find.text('Recyclage & Valorisation'), findsOneWidget);
      expect(find.text('Mon espace'), findsOneWidget);
    });

    testWidgets('Unauthenticated user clicking shortcut is redirected to login with redirect parameter', (WidgetTester tester) async {
      await TokenStorageService.clearToken();

      final router = GoRouter(
        initialLocation: '/quick_actions',
        routes: [
          GoRoute(
            path: '/quick_actions',
            builder: (context, state) => const QuickActionsPage(),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => Scaffold(
              body: Text('Login screen redirect: ${state.uri.queryParameters['redirect']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Tap on 'Signaler un déchet'
      await tester.tap(find.text('Signaler un déchet'));
      await tester.pumpAndSettle();

      // Should have navigated to login with redirect parameter
      expect(find.text('Login screen redirect: /report_waste'), findsOneWidget);
    });

    testWidgets('Authenticated user clicking shortcut is redirected directly to the target route', (WidgetTester tester) async {
      await TokenStorageService.saveToken('valid_jwt_token');
      await TokenStorageService.saveUserData({'role': 'citizen', 'name': 'Mamadou'});

      final router = GoRouter(
        initialLocation: '/quick_actions',
        routes: [
          GoRoute(
            path: '/quick_actions',
            builder: (context, state) => const QuickActionsPage(),
          ),
          GoRoute(
            path: '/report_waste',
            builder: (context, state) => const Scaffold(
              body: Text('Report Waste Screen'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Tap on 'Signaler un déchet'
      await tester.tap(find.text('Signaler un déchet'));
      await tester.pumpAndSettle();

      // Should have navigated directly to report_waste
      expect(find.text('Report Waste Screen'), findsOneWidget);
    });
  });
}
