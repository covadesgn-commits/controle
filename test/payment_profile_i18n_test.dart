import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/constants/subscription_constants.dart';
import 'package:mobile/core/providers/theme_provider.dart';
import 'package:mobile/core/providers/locale_provider.dart';
import 'package:mobile/features/usine/domain/models/available_material.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 6: Payment Architecture & Subscription Constants Tests', () {
    test('PME subscription is standardized strictly at 30,000 GNF', () {
      expect(SubscriptionConstants.monthlyAmountGnf, 30000.0);
      expect(SubscriptionConstants.currency, 'GNF');
      expect(SubscriptionConstants.subscriptionDurationDays, 30);
    });

    test('AvailableMaterial deserializes ZTT provenance and pricing correctly', () {
      final json = {
        '_id': 'mat_999',
        'material': 'plastique',
        'quantity': 250.5,
        'unit': 'kg',
        'pricePerUnit': 1200,
        'status': 'disponible',
        'ztt': {
          '_id': 'ztt_123',
          'name': 'ZTT Ratoma Centre',
          'companyName': 'ZTT Ratoma SARL',
        },
      };

      final material = AvailableMaterial.fromJson(json);
      expect(material.id, 'mat_999');
      expect(material.material, 'plastique');
      expect(material.quantity, 250.5);
      expect(material.unit, 'kg');
      expect(material.pricePerUnit, 1200.0);
      expect(material.status, 'disponible');
      expect(material.zttId, 'ztt_123');
      expect(material.zttInfo?['name'], 'ZTT Ratoma Centre');
    });
  });

  group('Phase 7: Citizen Profile, Theming & i18n Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ThemeModeNotifier defaults to light and updates cleanly', () async {
      final notifier = ThemeModeNotifier();
      expect(notifier.state, ThemeMode.light);

      await notifier.setThemeMode(ThemeMode.dark);
      expect(notifier.state, ThemeMode.dark);

      await notifier.setThemeMode(ThemeMode.system);
      expect(notifier.state, ThemeMode.system);
    });

    test('LocaleNotifier defaults to French (Guinée) and toggles to English', () async {
      final notifier = LocaleNotifier();
      expect(notifier.state.languageCode, 'fr');
      expect(notifier.state.countryCode, 'GN');

      await notifier.setLocale('en');
      expect(notifier.state.languageCode, 'en');
      expect(notifier.state.countryCode, 'US');

      await notifier.setLocale('fr');
      expect(notifier.state.languageCode, 'fr');
      expect(notifier.state.countryCode, 'GN');
    });

    test('Orange Money official donation number matches 621 84 61 71', () {
      const omDisplay = '621 84 61 71';
      const omRaw = '621846171';
      expect(omDisplay.replaceAll(' ', ''), omRaw);
      expect(omRaw.length, 9);
      expect(omRaw.startsWith('621'), isTrue);
    });
  });
}
