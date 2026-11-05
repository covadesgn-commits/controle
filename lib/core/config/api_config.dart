import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

enum AppEnvironment {
  emulator,
  localNetwork,
  publicRemote,
}

class ApiConfig {
  // 📍 Adresse IP locale de développement sur Wi-Fi (si besoin de test local)
  static const String localNetworkIp = '192.168.1.113';
  
  // 🔌 Port du serveur backend Node.js
  static const int defaultPort = 5000;

  // 🌐 URL de production officielle du serveur backend CoVaDeS sur Render
  static const String publicRemoteUrl = 'https://covades-backend-1.onrender.com';

  /// Détermine automatiquement l'URL de base optimale selon le contexte
  static String get baseUrl {
    // 1. Priorité aux arguments passés au build (--dart-define=API_URL=...)
    const dartDefineUrl = String.fromEnvironment('API_URL');
    if (dartDefineUrl.isNotEmpty) {
      return dartDefineUrl.trim();
    }

    // 2. Priorité aux variables d'environnement (.env)
    final envUrl = dotenv.env['BACKEND_URL'];
    if (envUrl != null && envUrl.trim().isNotEmpty) {
      return envUrl.trim();
    }

    // 3. Basculement automatique selon la plateforme et l'environnement
    if (kIsWeb) {
      return kReleaseMode ? publicRemoteUrl : 'http://localhost:$defaultPort';
    }

    // Sur Android ou iOS, par défaut cibler le serveur distant officiel Render
    // pour garantir la connectivité partout (4G, Wi-Fi différent, etc.)
    return publicRemoteUrl;
  }

  /// Permet de basculer facilement l'URL dynamiquement
  static String getUrlForEnvironment(AppEnvironment env, {String? customIp, String? customUrl}) {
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
