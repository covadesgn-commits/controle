import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/citoyen/presentation/widgets/voice_note_player.dart';
import 'package:mobile/features/pme/domain/models/pme_models.dart';

void main() {
  group('Phase 3: Waste Reporting with Voice Note Tests', () {
    test('WasteReport.fromJson maps voiceNoteUrl and voiceNoteDuration correctly', () {
      final json = {
        '_id': 'rep123',
        'citizen': {'_id': 'cit1', 'name': 'Mamadou', 'phone': '621112233'},
        'category': 'plastique',
        'size': 'grand',
        'description': 'Déchets en bordure de route',
        'voiceNoteUrl': 'https://res.cloudinary.com/demo/video/upload/audio_123.m4a',
        'voiceNoteDuration': 42,
        'photos': ['https://example.com/photo.jpg'],
        'location': {
          'coordinates': [-13.67, 9.53],
          'address': 'Kipé Centre',
          'commune': 'Ratoma',
        },
        'status': 'reçu',
        'priority': 'haute',
        'createdAt': '2026-09-30T10:00:00Z',
      };

      final report = WasteReport.fromJson(json);

      expect(report.id, 'rep123');
      expect(report.citizenName, 'Mamadou');
      expect(report.voiceNoteUrl, 'https://res.cloudinary.com/demo/video/upload/audio_123.m4a');
      expect(report.voiceNoteDuration, 42);
      expect(report.category, 'plastique');
    });

    testWidgets('VoiceNotePlayer renders play button and duration label', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VoiceNotePlayer(
              audioUrl: 'https://example.com/audio.m4a',
              durationSeconds: 35,
            ),
          ),
        ),
      );

      expect(find.text('Message vocal citoyen'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });
  });
}
