import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';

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
  });
}
