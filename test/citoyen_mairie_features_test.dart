import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/features/citoyen/presentation/screens/citoyen_notifications_screen.dart';
import 'package:mobile/core/providers/notifications_provider.dart';
import 'package:mobile/shared/models/app_notification.dart';

void main() {
  group('Citoyen Notifications Detail Reader Widget Test', () {
    testWidgets('Tapping on a notification tile opens details modal bottom sheet', (WidgetTester tester) async {
      final sampleNotification = AppNotification(
        id: 'notif_123',
        userId: 'citizen_1',
        title: 'Signalement en cours de traitement',
        message: 'La PME locale a validé votre signalement et est en route pour la collecte des déchets.',
        type: 'report_status',
        isRead: false,
        createdAt: DateTime(2026, 9, 23, 14, 45),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userNotificationsProvider.overrideWith((ref) async => [sampleNotification]),
          ],
          child: const MaterialApp(
            home: CitoyenNotificationsScreen(),
          ),
        ),
      );

      // Wait for provider to load
      await tester.pumpAndSettle();

      // Check that notification is visible in list
      expect(find.text('Signalement en cours de traitement'), findsOneWidget);

      // Tap on the notification card to open details
      await tester.tap(find.text('Signalement en cours de traitement'));
      await tester.pumpAndSettle();

      // Verify details bottom sheet opened with full message & close button
      expect(find.text('Fermer'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();

      // Modal closed
      expect(find.text('Fermer'), findsNothing);
    });
  });

  group('Mairie Locality Matching Logic', () {
    String cleanCommune(String raw) {
      return raw
          .replaceAll(RegExp(r'^mairie\s+(de\s+|d\x27)?', caseSensitive: false), '')
          .replaceAll(RegExp(r'^commune\s+(de\s+|d\x27)?', caseSensitive: false), '')
          .trim();
    }

    bool doesMairieMatchReport({required String mairieCommune, required String reportCommune}) {
      final cMairie = cleanCommune(mairieCommune).toLowerCase();
      final cReport = cleanCommune(reportCommune).toLowerCase();
      return cMairie == cReport;
    }

    test('Strict commune matching for Ratoma reports and Ratoma Mairie', () {
      expect(doesMairieMatchReport(mairieCommune: 'Mairie de Ratoma', reportCommune: 'Ratoma'), isTrue);
      expect(doesMairieMatchReport(mairieCommune: 'Commune de Ratoma', reportCommune: 'Ratoma'), isTrue);
      expect(doesMairieMatchReport(mairieCommune: 'Ratoma', reportCommune: 'Ratoma'), isTrue);
    });

    test('Reports from Dixinn do not match Mairie of Ratoma', () {
      expect(doesMairieMatchReport(mairieCommune: 'Mairie de Ratoma', reportCommune: 'Dixinn'), isFalse);
      expect(doesMairieMatchReport(mairieCommune: 'Commune de Matoto', reportCommune: 'Ratoma'), isFalse);
    });
  });
}
