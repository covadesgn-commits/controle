import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_colors.dart';

void main() {
  Widget buildAucunePmeDialog(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Aucune PME disponible',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.getTextPrimaryColor(context),
              ),
            ),
          ),
        ],
      ),
      content: const SingleChildScrollView(
        child: Text(
          'Aucune PME inscrite et agréée n\'a été trouvée pour la commune de Kaloum (Conakry).\n\nVous pouvez choisir une autre commune voisine ou nous contacter.',
          style: TextStyle(height: 1.4),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {},
          child: const Text('Fermer'),
        ),
      ],
    );
  }

  Widget buildDemandeTransmiseDialog(BuildContext context, String pmeName, String pmePhone) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demande transmise !',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.getTextPrimaryColor(context),
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Text(
          'Votre demande de prestation a été enregistrée avec succès dans la base de données de CoVaDeS.\n\nLa PME $pmeName a été notifiée et prendra contact avec vous au numéro associé à votre profil.\n\nVous pouvez également la joindre directement au $pmePhone.',
          style: const TextStyle(height: 1.4),
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () {},
          child: const Text('Compris', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  final testSizes = [
    const Size(320, 568), // Petit écran mobile (iPhone SE / compact)
    const Size(360, 640), // Écran moyen Android standard
    const Size(412, 915), // Grand écran (Samsung Galaxy A35 / Pixel)
  ];

  for (final size in testSizes) {
    testWidgets('Validation Dialog 1: Aucune PME disponible sans overflow sur ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: buildAucunePmeDialog(context),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Vérifier qu'aucune exception d'overflow n'est levée
      expect(tester.takeException(), isNull);
      expect(find.text('Aucune PME disponible'), findsOneWidget);
      expect(find.text('Fermer'), findsOneWidget);
    });

    testWidgets('Validation Dialog 2: Demande transmise sans overflow sur ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: buildDemandeTransmiseDialog(context, 'EcoCollect Guinée PME', '628445566'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Vérifier qu'aucune exception d'overflow n'est levée
      expect(tester.takeException(), isNull);
      expect(find.text('Demande transmise !'), findsOneWidget);
      expect(find.text('Compris'), findsOneWidget);
    });
  }
}
