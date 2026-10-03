import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/features/pme/domain/models/pme_models.dart';
import 'package:mobile/features/pme/presentation/screens/pme_signalement_detail_screen.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('PME Signalements & Workflow Model Tests', () {
    test('WasteReport.fromJson maps locality, citizen phone and status correctly', () {
      final json = {
        '_id': 'rep_12345',
        'citizen': {
          '_id': 'cit_999',
          'name': 'Mamadou Diallo',
          'phone': '625041692',
        },
        'category': 'plastique',
        'size': 'grand',
        'priority': 'haute',
        'description': 'Important tas de bouteilles au bord de la route',
        'status': 'reçu',
        'location': {
          'commune': 'Ratoma',
          'quartier': 'Nongo',
          'address': 'Carrefour Nongo',
          'coordinates': [-13.6234, 9.6012],
        },
        'photos': ['https://example.com/waste.jpg'],
        'createdAt': '2026-09-23T07:30:00.000Z',
      };

      final report = WasteReport.fromJson(json);

      expect(report.id, 'rep_12345');
      expect(report.citizenName, 'Mamadou Diallo');
      expect(report.citizenPhone, '625041692');
      expect(report.category, 'plastique');
      expect(report.commune, 'Ratoma');
      expect(report.quartier, 'Nongo');
      expect(report.status, 'reçu');
      expect(report.priority, 'haute');
      expect(report.location.latitude, closeTo(9.6012, 0.001));
      expect(report.location.longitude, closeTo(-13.6234, 0.001));
    });
  });

  group('PmeSignalementDetailScreen UI Widget Test', () {
    testWidgets('Renders interactive pipeline and citizen details without overflow', (tester) async {
      final sampleReport = WasteReport(
        id: 'rep_test',
        citizenId: 'cit_1',
        citizenName: 'Aissatou Barry',
        citizenPhone: '622001122',
        category: 'organique',
        size: 'moyen',
        description: 'Déchets de marché à évacuer urgemment',
        photos: [],
        location: const LatLng(9.60, -13.62),
        address: 'Marché Taouyah',
        commune: 'Ratoma',
        quartier: 'Taouyah',
        status: 'reçu',
        priority: 'urgente',
        createdAt: DateTime.now(),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PmeSignalementDetailScreen(arguments: sampleReport),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Détail du signalement'), findsOneWidget);
      expect(find.text("Avancement de l'intervention"), findsOneWidget);
      expect(find.text('Déchet ORGANIQUE'), findsOneWidget);
      expect(find.text('Aissatou Barry'), findsOneWidget);
      expect(find.text('622001122'), findsOneWidget);
      expect(find.text('Prendre en charge ce signalement'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
