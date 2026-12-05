import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/token_storage_service.dart';

// Auth Screens
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/profile_selection_screen.dart';
import '../../features/auth/presentation/screens/success_screen.dart';

// Admin Screens
import '../../features/admin/presentation/screens/admin_home_screen.dart';

// Citoyen Screens
import '../../features/citoyen/presentation/screens/citoyen_shell_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_home_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_prestation_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_marketplace_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_profil_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_notifications_screen.dart';
import '../../features/citoyen/presentation/screens/pme_subscription_screen.dart';
import '../../features/citoyen/presentation/screens/report_waste_screen.dart';
import '../../features/citoyen/presentation/screens/product_detail_screen.dart';
import '../../features/citoyen/presentation/screens/cart_screen.dart';
import '../../features/citoyen/presentation/screens/citoyen_orders_screen.dart';
import '../../features/abonnements/presentation/screens/subscription_summary_screen.dart';

// Mairie Screens
import '../../features/mairie/presentation/screens/mairie_dashboard_screen.dart';
import '../../features/mairie/presentation/screens/mairie_notifications_screen.dart';
import '../../features/mairie/presentation/screens/mairie_map_screen.dart';
import '../../features/mairie/presentation/screens/mairie_stats_screen.dart';
import '../../features/mairie/presentation/screens/mairie_profil_screen.dart';
import '../../features/mairie/presentation/screens/mairie_shell_screen.dart';
import '../../features/mairie/presentation/screens/mairie_pmes_screen.dart';
import '../../features/mairie/presentation/screens/mairie_suivi_screen.dart';
import '../../features/mairie/presentation/screens/mairie_ztts_screen.dart';

// Shared & Chat Screens
import '../../shared/screens/chat_screen.dart';
import '../../shared/screens/chat_conversations_screen.dart';

// Usine Screens
import '../../features/usine/presentation/screens/usine_shell_screen.dart';
import '../../features/usine/presentation/screens/usine_home_screen.dart';
import '../../features/usine/presentation/screens/usine_matieres_screen.dart';
import '../../features/usine/presentation/screens/usine_production_screen.dart';
import '../../features/usine/presentation/screens/usine_commandes_screen.dart';
import '../../features/usine/presentation/screens/usine_profil_screen.dart';
import '../../features/usine/presentation/screens/usine_matiere_detail_screen.dart';
import '../../features/usine/domain/models/available_material.dart';
import '../../features/usine/presentation/screens/usine_commande_detail_screen.dart';
import '../../features/usine/presentation/screens/usine_notifications_screen.dart';

// PME Screens
import '../../features/pme/presentation/screens/pme_shell_screen.dart';
import '../../features/pme/presentation/screens/pme_home_screen.dart';
import '../../features/pme/presentation/screens/pme_map_screen.dart';
import '../../features/pme/presentation/screens/pme_signalement_detail_screen.dart';
import '../../features/pme/presentation/screens/pme_clients_screen.dart';
import '../../features/pme/presentation/screens/pme_entreprise_screen.dart';
import '../../features/pme/presentation/screens/pme_notifications_screen.dart';
import '../../features/pme/presentation/screens/pme_signalements_screen.dart';
import '../../features/pme/presentation/screens/pme_finances_screen.dart';

// ZTT Screens
import '../../features/ztt/presentation/screens/ztt_shell_screen.dart';
import '../../features/ztt/presentation/screens/ztt_home_screen.dart';
import '../../features/ztt/presentation/screens/ztt_history_screen.dart';
import '../../features/ztt/presentation/screens/ztt_factory_screen.dart';
import '../../features/ztt/presentation/screens/ztt_profil_screen.dart';
import '../../features/ztt/presentation/screens/ztt_sorting_form_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

String getHomeRouteForRole(String? role) {
  final r = role?.toLowerCase().trim() ?? 'citizen';
  if (r == 'admin') return '/admin';
  if (r == 'mairie') return '/mairie';
  if (r == 'usine' || r == 'factory') return '/usine';
  if (r == 'pme') return '/dashboard-pme';
  if (r == 'ztt') return '/dashboard-ztt';
  return '/dashboard-citoyen'; // Par défaut : citoyen/citizen
}

String? calculateAuthRedirect({
  required bool isLoggedIn,
  required String matchedLocation,
  required String fullUri,
  String? role,
  String? redirectQueryParam,
}) {
  final homeRoute = getHomeRouteForRole(role);

  final isGoingToLogin = matchedLocation == '/login';
  final isGoingToRegister = matchedLocation.startsWith('/register');
  final isGoingToVerifyOtp = matchedLocation == '/verify-otp';
  final isGoingToForgotPassword = matchedLocation == '/forgot-password';
  final isGoingToSplash = matchedLocation == '/splash';
  final isGoingToProfile = matchedLocation == '/profile_selection';
  final isGoingToQuickActions = matchedLocation == '/quick_actions';
  final isGoingToSuccess = matchedLocation == '/success';

  if (!isLoggedIn &&
      !isGoingToLogin &&
      !isGoingToRegister &&
      !isGoingToVerifyOtp &&
      !isGoingToForgotPassword &&
      !isGoingToSplash &&
      !isGoingToProfile &&
      !isGoingToQuickActions &&
      !isGoingToSuccess) {
    if (fullUri.isNotEmpty && fullUri != '/' && fullUri != '/splash') {
      return '/login?redirect=${Uri.encodeComponent(fullUri)}';
    }
    return '/splash';
  }

  if (isLoggedIn &&
      (isGoingToLogin ||
          isGoingToRegister ||
          isGoingToVerifyOtp ||
          isGoingToForgotPassword ||
          isGoingToSplash ||
          isGoingToProfile ||
          isGoingToSuccess ||
          matchedLocation == '/')) {
    if (redirectQueryParam != null &&
        redirectQueryParam.isNotEmpty &&
        redirectQueryParam.startsWith('/')) {
      return redirectQueryParam;
    }
    return homeRoute;
  }

  return null;
}

final goRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  redirect: (BuildContext context, GoRouterState state) {
    return calculateAuthRedirect(
      isLoggedIn: TokenStorageService.isLoggedIn,
      matchedLocation: state.matchedLocation,
      fullUri: state.uri.toString(),
      role: TokenStorageService.userRole,
      redirectQueryParam: state.uri.queryParameters['redirect'],
    );
  },
  routes: [
    GoRoute(
      path: '/pme_notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PmeNotificationsScreen(),
    ),
    
    // Dashboard Shell Route for Usine
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return UsineShellScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/usine',
              builder: (context, state) => const UsineHomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/usine/matieres',
              builder: (context, state) => const UsineMatieresScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/usine/production',
              builder: (context, state) => const UsineProductionScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/usine/commandes',
              builder: (context, state) => const UsineCommandesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/usine/profil',
              builder: (context, state) => const UsineProfilScreen(),
            ),
          ],
        ),
      ],
    ),

    // Dashboard Shell Route for ZTT
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return ZttShellScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-ztt',
              builder: (context, state) => const ZttHomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-ztt/trier',
              builder: (context, state) => const ZttHistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-ztt/usines',
              builder: (context, state) => const ZttFactoriesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-ztt/profil',
              builder: (context, state) => const ZttProfilScreen(),
            ),
          ],
        ),
      ],
    ),

    // Dashboard Shell Route for Mairie
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MairieShellScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/mairie',
              builder: (context, state) => const MairieDashboardScreen(),
              routes: [
                GoRoute(
                  path: 'reports',
                  builder: (context, state) => const MairieSuiviScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/mairie/carte',
              builder: (context, state) => const MairieMapScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/mairie/stats',
              builder: (context, state) => const MairieStatsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/mairie/profil',
              builder: (context, state) => const MairieProfilScreen(),
            ),
          ],
        ),
      ],
    ),

    // Dashboard Shell Route for PME (5 branches complètes : Accueil, Carte, Interventions, Clients, Entreprise)
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return PmeShellScreen(navigationShell: navigationShell);
      },
      branches: [
        // 0. Accueil
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-pme',
              builder: (context, state) => const PmeHomeScreen(),
              routes: [
                GoRoute(
                  path: 'signalements',
                  builder: (context, state) => const PmeSignalementsScreen(),
                  routes: [
                    GoRoute(
                      path: 'details',
                      builder: (context, state) => PmeSignalementDetailScreen(arguments: state.extra),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        // 1. Carte des signalements
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-pme/carte',
              builder: (context, state) => const PmeMapScreen(),
              routes: [
                GoRoute(
                  path: 'details',
                  builder: (context, state) => PmeSignalementDetailScreen(arguments: state.extra),
                ),
              ],
            ),
          ],
        ),

        // 2. Interventions & Collectes
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-pme/interventions',
              builder: (context, state) => const PmeSignalementsScreen(),
              routes: [
                GoRoute(
                  path: 'details',
                  builder: (context, state) => PmeSignalementDetailScreen(arguments: state.extra),
                ),
              ],
            ),
          ],
        ),

        // 3. Clients & Abonnements
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-pme/clients',
              builder: (context, state) => const PmeClientsScreen(),
            ),
          ],
        ),

        // 4. Entreprise & Profil
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-pme/entreprise',
              builder: (context, state) => const PmeEntrepriseScreen(),
            ),
          ],
        ),
      ],
    ),

    // Dashboard Shell Route for Citizens
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return CitoyenShellScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard-citoyen',
              builder: (context, state) => const CitoyenHomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/prestation',
              builder: (context, state) => const CitoyenPrestationScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/marketplace',
              builder: (context, state) => const CitoyenMarketplaceScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profil',
              builder: (context, state) => const CitoyenProfilScreen(),
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: '/dashboard-ztt/form',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ZttSortingFormScreen(),
    ),
    GoRoute(
      path: '/main',
      redirect: (context, state) => getHomeRouteForRole(TokenStorageService.userRole),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminHomeScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/verify-otp',
      builder: (context, state) {
        final phone = state.uri.queryParameters['phone'] ?? '';
        return OtpVerificationScreen(initialPhone: phone);
      },
    ),
    GoRoute(
      path: '/success',
      builder: (context, state) => const SuccessScreen(),
    ),
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/profile_selection',
      builder: (context, state) => const ProfileSelectionScreen(),
    ),
    GoRoute(
      path: '/quick_actions',
      redirect: (context, state) => '/profile_selection',
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register/:role',
      builder: (context, state) {
        final role = state.pathParameters['role'] ?? 'citizen';
        return RegisterScreen(role: role);
      },
    ),
    
    // Sub-screens
    GoRoute(
      path: '/subscription',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PmeSubscriptionScreen(),
      routes: [
        GoRoute(
          path: 'summary',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final pme = state.extra as Map<String, dynamic>? ?? {};
            return SubscriptionSummaryScreen(pme: pme);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/report_waste',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ReportWasteScreen(),
    ),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CitoyenNotificationsScreen(),
    ),
    GoRoute(
      path: '/marketplace/product-detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final product = state.extra as Map<String, dynamic>? ?? {};
        return ProductDetailScreen(product: product);
      },
    ),
    GoRoute(
      path: '/cart',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: '/citoyen/commandes',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CitoyenOrdersScreen(),
    ),
    GoRoute(
      path: '/mairie/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MairieNotificationsScreen(),
    ),
    GoRoute(
      path: '/mairie/pmes',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MairiePmesScreen(),
    ),
    GoRoute(
      path: '/usine/matiere_detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        if (state.extra is AvailableMaterial) {
          final m = state.extra as AvailableMaterial;
          return UsineMatiereDetailScreen(
            id: m.id,
            type: m.material,
            quantity: '${m.quantity} ${m.unit}',
            provenance: m.zttInfo?['name'] ?? m.zttInfo?['companyName'] ?? 'ZTT Partenaire',
            date: '',
            pricePerUnit: m.pricePerUnit,
            initialStatus: m.status,
          );
        }
        final extras = state.extra as Map<String, dynamic>? ?? {};
        return UsineMatiereDetailScreen(
          id: (extras['id'] ?? extras['_id'] ?? '').toString(),
          type: (extras['type'] ?? extras['material'] ?? '').toString(),
          quantity: (extras['quantity'] ?? '').toString(),
          provenance: (extras['provenance'] ?? 'ZTT Partenaire').toString(),
          date: (extras['date'] ?? '').toString(),
          pricePerUnit: (extras['pricePerUnit'] as num?)?.toDouble() ?? 0.0,
          initialStatus: (extras['status'] ?? 'disponible').toString(),
        );
      },
    ),
    GoRoute(
      path: '/usine/commande_detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final extras = (state.extra as Map<String, dynamic>?) ?? {};
        return UsineCommandeDetailScreen(
          order: extras,
        );
      },
    ),
    GoRoute(
      path: '/usine/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const UsineNotificationsScreen(),
    ),
    GoRoute(
      path: '/pme_notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PmeNotificationsScreen(),
    ),
    GoRoute(
      path: '/mairie/ztts',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MairieZttsScreen(),
    ),
    GoRoute(
      path: '/dashboard-pme/finances',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PmeFinancesScreen(),
    ),
    GoRoute(
      path: '/conversations',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ChatConversationsScreen(),
    ),
    GoRoute(
      path: '/chat',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final qp = state.uri.queryParameters;
        final extra = state.extra as Map<String, dynamic>?;
        final contactId = qp['contactId'] ?? extra?['contactId'] ?? '';
        final contactName = qp['contactName'] ?? extra?['contactName'] ?? 'Contact';
        final contactRole = qp['contactRole'] ?? extra?['contactRole'];
        return ChatScreen(
          contactId: contactId,
          contactName: contactName,
          contactRole: contactRole,
        );
      },
    ),
  ],
);
