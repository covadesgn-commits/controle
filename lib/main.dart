import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/locale_provider.dart';
import 'core/services/api_client.dart';
import 'core/services/token_storage_service.dart'; 
import 'core/utils/router.dart';
import 'core/constants/app_constants.dart';  
import 'package:intl/date_symbol_data_local.dart';
import 'shared/widgets/realtime_notification_banner.dart';

Future<void> main() async { 
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: AppBootstrap(),
    ),
  );
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late final Future<void> _bootstrapFuture = _bootstrap();

  Future<void> _bootstrap() async {
    try {
      await dotenv.load(fileName: ".env");
    } on EmptyEnvFileError {
      // Sans URL embarquée, ApiConfig utilisera le repli de production en release.
    } on FileNotFoundError {
      // Idem si le fichier .env est absent du build.
    }
    await TokenStorageService.init();
    // Session expirée (401) -> retour au login avec un message.
    ApiClient.onUnauthorized = () {
      goRouter.go('/login?reason=session_expired');
    };
    // Locale data is useful but not required to render first frame.
    await initializeDateFormatting('fr_FR', null);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Text('Erreur d\'initialisation: ${snapshot.error}'),
              ),
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: _StartupPlaceholder(),
          );
        }

        return const MyApp();
      },
    );
  }
}

class _StartupPlaceholder extends StatelessWidget {
  const _StartupPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      routerConfig: goRouter,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return RealtimeNotificationBannerHost(child: child);
      },
      debugShowCheckedModeBanner: false,
    ); 
  }
}
