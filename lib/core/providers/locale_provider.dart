import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kLocalePreferenceKey = 'covades_locale_preference';

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('fr', 'GN')) {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_kLocalePreferenceKey);
      if (code == 'en') {
        state = const Locale('en', 'US');
      } else {
        state = const Locale('fr', 'GN');
      }
    } catch (_) {
      state = const Locale('fr', 'GN');
    }
  }

  Future<void> setLocale(String languageCode) async {
    if (languageCode == 'en') {
      state = const Locale('en', 'US');
    } else {
      state = const Locale('fr', 'GN');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocalePreferenceKey, languageCode);
    } catch (_) {}
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});
