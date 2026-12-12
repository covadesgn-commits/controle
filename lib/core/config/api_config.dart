import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

enum AppEnvironment { emulator, localNetwork, publicRemote }

class ApiConfig {
  // 📍 Adresse IP locale de votre machine réseau (Wi-Fi)
  static const String localNetworkIp = '192.168.1.113';

  // 🔌 Port du serveur backend Node.js
  static const int defaultPort = 5000;

  // 🌐 URL par défaut du serveur distant ou Ngrok (si applicable)
  static const String publicRemoteUrl =
      'https://covades-backend-1.onrender.com';

  /// Détermine automatiquement l'URL de base optimale selon le contexte
  static String get baseUrl {
    // 1. Priorité aux arguments passés au build (--dart-define=API_URL=...)
    const dartDefineUrl = String.fromEnvironment('API_URL');
    if (dartDefineUrl.isNotEmpty) {
      return dartDefineUrl;
    }

    // 2. Priorité aux variables d'environnement (.env)
    final envUrl = dotenv.isInitialized ? dotenv.env['BACKEND_URL'] : null;
    if (envUrl != null && envUrl.isNotEmpty) {
      return envUrl;
    }

    // 3. En release, ne jamais retomber sur une adresse locale de développement.
    if (kReleaseMode) {
      return publicRemoteUrl;
    }

    // 4. Basculement automatique selon la plateforme et l'appareil (debug/profile)
    if (kIsWeb) {
      return 'http://localhost:$defaultPort';
    }

    if (Platform.isAndroid || Platform.isIOS) {
      // 📱 Pour les tests sur téléphone physique connecté en Wi-Fi :
      // Utilise directement l'IP local de votre PC (ex: http://192.168.1.113:5000)
      return 'http://$localNetworkIp:$defaultPort';
    }

    return 'http://localhost:$defaultPort';
  }

  /// Permet de basculer facilement l'URL dynamiquement
  static String getUrlForEnvironment(
    AppEnvironment env, {
    String? customIp,
    String? customUrl,
  }) {
    switch (env) {
      case AppEnvironment.emulator:
        return 'http://10.0.2.2:$defaultPort';
      case AppEnvironment.localNetwork:
        final ip = customIp ?? localNetworkIp;
        return 'http://$ip:$defaultPort';
      case AppEnvironment.publicRemote:
        return customUrl ?? publicRemoteUrl;
    }
  }
}
