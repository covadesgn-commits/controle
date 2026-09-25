import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';

void main() {
  group('Charte Couleur Officielle CoVaDeS (#538D22 Vert Naturel)', () {
    test('Vérification des codes couleurs exacts de la palette autorisée', () {
      expect(AppColors.primary, const Color(0xFF538D22));
      expect(AppColors.primaryLighter, const Color(0xFFC8E5A9));
      expect(AppColors.primaryLight, const Color(0xFF9CCC65));
      expect(AppColors.primaryDark, const Color(0xFF3E6E18));
      expect(AppColors.primaryDarker, const Color(0xFF2E5212));
      expect(AppColors.primaryDarkest, const Color(0xFF1F360D));

      expect(AppColors.brandGradient, [
        const Color(0xFF538D22),
        const Color(0xFF9CCC65),
      ]);
    });

    test('Configuration du thème clair AppTheme.lightTheme', () {
      final light = AppTheme.lightTheme;
      expect(light.brightness, Brightness.light);
      expect(light.colorScheme.primary, AppColors.primary);
      expect(light.scaffoldBackgroundColor, AppColors.background);
      expect(light.elevatedButtonTheme.style?.backgroundColor?.resolve({}), AppColors.primary);
    });

    test('Configuration du thème AppTheme (fond blanc et vert naturel)', () {
      final theme = AppTheme.lightTheme;
      expect(theme.scaffoldBackgroundColor, Colors.white);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(AppColors.background, Colors.white);
      expect(AppColors.white, Colors.white);
    });

    testWidgets('Getters contextuels garantissant un fond blanc pur', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) {
              expect(AppColors.getBackgroundColor(context), Colors.white);
              expect(AppColors.getSurfaceColor(context), Colors.white);
              expect(AppColors.getTextPrimaryColor(context), AppColors.textPrimary);
              return const SizedBox();
            },
          ),
        ),
      );
    });
  });
}
