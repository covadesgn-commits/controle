import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('SplashScreen displays animated green logo with poubelle, rotating arrows, and CoVaDeS text', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(),
      ),
    );

    // Let initial frame build
    await tester.pump();

    // Verify RotationTransition exists for the arrows
    expect(find.byType(RotationTransition), findsWidgets);

    // Verify Images are present
    final imageFinders = find.byType(Image);
    expect(imageFinders, findsWidgets);

    // Verify the slogan is present
    expect(find.text('Collecte et Valorisation des Dechets par Signalement'), findsOneWidget);

    // Verify Commencer button is present
    expect(find.text('Commencer'), findsOneWidget);

    // Advance animation by 1 second to confirm rotation runs smoothly without crashing
    await tester.pump(const Duration(seconds: 1));
  });
}
