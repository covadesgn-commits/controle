import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/theme.dart';
import 'package:mobile/shared/widgets/covades_animated_entry.dart';
import 'package:mobile/shared/widgets/covades_search_bar.dart';
import 'package:mobile/shared/widgets/covades_state_view.dart';
import 'package:mobile/shared/widgets/covades_status_badge.dart';

void main() {
  group('Phase 1: Foundations, Design System & Theme Tests', () {
    test('Primary color is strictly CoVaDeS solid green #538D22', () {
      expect(AppColors.primary, const Color(0xFF538D22));
      expect(AppColors.primaryDark, const Color(0xFF3E6E18));
      expect(AppColors.primaryLight, const Color(0xFF9CCC65));
    });

    test('Light theme creates clean Material 3 theme without gradients', () {
      final light = AppTheme.lightTheme;
      expect(light.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(light.colorScheme.primary, const Color(0xFF538D22));
      expect(light.scaffoldBackgroundColor, AppColors.background);
    });

    test('Dark theme creates clean Material 3 theme without glows', () {
      final dark = AppTheme.darkTheme;
      expect(dark.useMaterial3, isTrue);
      expect(dark.brightness, Brightness.dark);
      expect(dark.colorScheme.primary, const Color(0xFF538D22));
      expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(dark.cardTheme.color, AppColors.darkCard);
    });

    testWidgets('Adaptive color getters respond correctly to brightness', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Theme(
            data: AppTheme.lightTheme,
            child: Builder(
              builder: (context) {
                expect(AppColors.getBackgroundColor(context), AppColors.background);
                expect(AppColors.getSurfaceColor(context), AppColors.white);
                expect(AppColors.getTextPrimaryColor(context), AppColors.textPrimary);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Theme(
            data: AppTheme.darkTheme,
            child: Builder(
              builder: (context) {
                expect(AppColors.getBackgroundColor(context), AppColors.darkBackground);
                expect(AppColors.getSurfaceColor(context), AppColors.darkSurface);
                expect(AppColors.getTextPrimaryColor(context), AppColors.darkTextPrimary);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    test('Centralized theme tokens AppSpacing, AppRadius and AppMotion expose consistent values', () {
      expect(AppSpacing.lg, 16.0);
      expect(AppRadius.lg, 16.0);
      expect(AppRadius.pill, 999.0);
      expect(AppMotion.normal.inMilliseconds, 260);
    });

    testWidgets('Shared CovadesStatusBadge, StateViews, SearchBar and AnimatedEntry render cleanly',
        (WidgetTester tester) async {
      bool retried = false;
      bool filterTapped = false;
      final searchCtrl = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  CovadesSearchBar(
                    controller: searchCtrl,
                    hintText: 'Rechercher un produit',
                    onFilterTap: () => filterTapped = true,
                  ),
                  const CovadesStatusBadge(status: 'reçu'),
                  const CovadesStatusBadge(status: 'livrée_ztt'),
                  const CovadesStatusBadge(status: 'récupéré_usine'),
                  const CovadesStatusBadge(status: 'rejetée'),
                  CovadesAnimatedEntry(
                    child: CovadesEmptyView(
                      icon: Icons.recycling_rounded,
                      title: 'Aucun signalement',
                      message: 'Votre historique est vide pour le moment.',
                      actionLabel: 'Signaler',
                      onAction: () {},
                    ),
                  ),
                  CovadesErrorView(
                    message: 'Erreur réseau',
                    onRetry: () => retried = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('Valorisation'), findsOneWidget);
      expect(find.text('Validé'), findsOneWidget);
      expect(find.text('Annulé'), findsOneWidget);
      expect(find.text('Aucun signalement'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      expect(filterTapped, isTrue);

      await tester.ensureVisible(find.text('Réessayer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réessayer'));
      expect(retried, isTrue);

      searchCtrl.dispose();
    });
  });
}
