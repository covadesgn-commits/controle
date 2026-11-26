import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/services/api_client.dart';
import 'package:mobile/core/services/token_storage_service.dart';
import 'package:mobile/core/theme/theme.dart';
import 'package:mobile/core/utils/router.dart';
import 'package:mobile/features/admin/presentation/screens/admin_home_screen.dart';
import 'package:mobile/features/auth/data/repositories/node_auth_repository.dart';
import 'package:mobile/features/auth/domain/entities/app_user.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:mobile/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:mobile/features/auth/presentation/screens/profile_selection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthApiClient implements ApiClient {
  final List<String> calledPaths = [];
  final Future<Response<dynamic>> Function(String path, dynamic data)? onPost;
  final Future<Response<dynamic>> Function(String path)? onGet;

  _FakeAuthApiClient({this.onPost, this.onGet});

  @override
  Dio get dio => throw UnimplementedError();

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    calledPaths.add('GET $path');
    if (onGet != null) return onGet!(path);
    throw UnimplementedError();
  }

  @override
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    calledPaths.add('POST $path');
    if (onPost != null) return onPost!(path, data);
    throw UnimplementedError();
  }

  @override
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }
}

class _StubAuthRepository implements AuthRepository {
  final Future<AppUser?> Function(String email, String password)? onSignIn;
  final Future<OtpVerificationResult> Function(String phone, String otp)? onVerifyOtp;
  final Future<String> Function(String phone)? onResendOtp;

  _StubAuthRepository({
    this.onSignIn,
    this.onVerifyOtp,
    this.onResendOtp,
  });

  @override
  Stream<AppUser?> get authStateChanges => const Stream.empty();

  @override
  AppUser? getCurrentUser() => null;

  @override
  Future<String?> getUserRole(String userId) async => null;

  @override
  Future<String> resendOtp({required String phone}) async {
    if (onResendOtp != null) return onResendOtp!(phone);
    return 'OTP resent';
  }

  @override
  Future<AppUser?> signIn({required String email, required String password}) async {
    if (onSignIn != null) return onSignIn!(email, password);
    return null;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser?> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? metadata,
  }) async =>
      null;

  @override
  Future<OtpVerificationResult> verifyOtp({required String phone, required String otp}) async {
    if (onVerifyOtp != null) return onVerifyOtp!(phone, otp);
    return const OtpVerificationResult();
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorageService.clearToken();
  });

  group('Module 1 — Auth Repository, OTP & User Model', () {
    test('AppUser.fromJson parses validationStatus, isActive, isPhoneVerified and rejectionReason', () {
      final user = AppUser.fromJson({
        '_id': 'u_1',
        'name': 'ZTT Ratoma',
        'email': '622000000@covades.gn',
        'phone': '622000000',
        'role': 'ztt',
        'isPhoneVerified': true,
        'validationStatus': 'pending',
        'isActive': false,
        'rejectionReason': 'Dossier incomplet',
      });

      expect(user.id, 'u_1');
      expect(user.role, 'ztt');
      expect(user.isPhoneVerified, isTrue);
      expect(user.validationStatus, 'pending');
      expect(user.isActive, isFalse);
      expect(user.rejectionReason, 'Dossier incomplet');
    });

    test('NodeAuthRepository.signUp never attempts auto-login for pme or ztt', () async {
      for (final role in ['pme', 'ztt']) {
        final fakeApi = _FakeAuthApiClient(
          onPost: (path, data) async => Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 201,
            data: {
              'success': true,
              'data': {
                'user': {'id': 'u1', 'role': role, 'validationStatus': 'pending', 'isActive': false},
              },
            },
          ),
        );

        final repo = NodeAuthRepository(apiClient: fakeApi, autoInit: false);
        final res = await repo.signUp(
          email: '622112233@covades.gn',
          password: 'password123',
          metadata: {'role': role, 'phone': '622112233', 'name': 'Structure Test'},
        );

        expect(res, isNull);
        expect(fakeApi.calledPaths, ['POST /api/auth/register']);
        expect(fakeApi.calledPaths.contains('POST /api/auth/login'), isFalse);
      }
    });

    test('NodeAuthRepository.verifyOtp handles active account and pendingValidation account', () async {
      // Case 1: pendingValidation == true -> no token saved
      final pendingApi = _FakeAuthApiClient(
        onPost: (path, data) async => Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'user': {
                'id': 'u_ztt',
                'name': 'ZTT Kaloum',
                'phone': '620111222',
                'role': 'ztt',
                'isPhoneVerified': true,
                'validationStatus': 'pending',
                'isActive': false,
              },
              'token': null,
              'pendingValidation': true,
              'message': 'Numéro vérifié. Votre compte reste en attente de validation.',
            },
          },
        ),
      );
      final pendingRepo = NodeAuthRepository(apiClient: pendingApi, autoInit: false);
      final pendingRes = await pendingRepo.verifyOtp(phone: '620111222', otp: '123456');

      expect(pendingRes.pendingValidation, isTrue);
      expect(pendingRes.token, isNull);
      expect(TokenStorageService.isLoggedIn, isFalse);

      // Case 2: active citizen -> token saved and /api/auth/me fetched
      final activeApi = _FakeAuthApiClient(
        onPost: (path, data) async => Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'user': {
                'id': 'u_cit',
                'name': 'Aissatou Bah',
                'phone': '620333444',
                'role': 'citizen',
                'isPhoneVerified': true,
              },
              'token': 'jwt_valid_token',
            },
          },
        ),
        onGet: (path) async => Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              '_id': 'u_cit',
              'name': 'Aissatou Bah',
              'phone': '620333444',
              'role': 'citizen',
              'isPhoneVerified': true,
            },
          },
        ),
      );
      final activeRepo = NodeAuthRepository(apiClient: activeApi, autoInit: false);
      final activeRes = await activeRepo.verifyOtp(phone: '620333444', otp: '654321');

      expect(activeRes.pendingValidation, isFalse);
      expect(activeRes.token, 'jwt_valid_token');
      expect(TokenStorageService.isLoggedIn, isTrue);
      expect(TokenStorageService.userRole, 'citizen');
    });

    test('NodeAuthRepository.resendOtp calls /api/auth/resend-otp', () async {
      final api = _FakeAuthApiClient(
        onPost: (path, data) async {
          expect(path, '/api/auth/resend-otp');
          expect(data['phone'], '620333444');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': {'message': 'OTP resent to your phone number'},
            },
          );
        },
      );
      final repo = NodeAuthRepository(apiClient: api, autoInit: false);
      final msg = await repo.resendOtp(phone: '620333444');
      expect(msg, 'OTP resent to your phone number');
    });
  });

  group('Module 1 — Router Redirection & Admin Support', () {
    test('getHomeRouteForRole maps all 6 roles including admin', () {
      expect(getHomeRouteForRole('admin'), '/admin');
      expect(getHomeRouteForRole('mairie'), '/mairie');
      expect(getHomeRouteForRole('usine'), '/usine');
      expect(getHomeRouteForRole('factory'), '/usine');
      expect(getHomeRouteForRole('pme'), '/dashboard-pme');
      expect(getHomeRouteForRole('ztt'), '/dashboard-ztt');
      expect(getHomeRouteForRole('citizen'), '/dashboard-citoyen');
    });

    test('calculateAuthRedirect allows /verify-otp unauthenticated and redirects admin to /admin', () {
      expect(
        calculateAuthRedirect(
          isLoggedIn: false,
          matchedLocation: '/verify-otp',
          fullUri: '/verify-otp',
        ),
        isNull,
      );

      expect(
        calculateAuthRedirect(
          isLoggedIn: true,
          matchedLocation: '/login',
          fullUri: '/login',
          role: 'admin',
        ),
        '/admin',
      );
    });
  });

  group('Module 1 — Widget Tests (Pending Guard, OTP, ProfileSelection, Admin)', () {
    testWidgets('LoginScreen displays pending validation dialog for ZTT/PME with OTP option',
        (WidgetTester tester) async {
      final stubRepo = _StubAuthRepository(
        onSignIn: (_, __) async => throw Exception(
          'Votre compte est en attente de validation par la Mairie de votre localité.',
        ),
      );

      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
          GoRoute(path: '/verify-otp', builder: (_, __) => const OtpVerificationScreen()),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(stubRepo)],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '622112233');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Se connecter'));
      await tester.pumpAndSettle();

      expect(find.text('Dossier en attente'), findsOneWidget);
      expect(find.text('Vérifier OTP'), findsOneWidget);
      expect(find.text('Compris'), findsOneWidget);
    });

    testWidgets('OtpVerificationScreen verifies pending account and triggers resend cooldown',
        (WidgetTester tester) async {
      bool resent = false;
      final stubRepo = _StubAuthRepository(
        onVerifyOtp: (phone, otp) async => const OtpVerificationResult(
          pendingValidation: true,
          message: 'Numéro vérifié. Votre compte reste en attente de validation.',
        ),
        onResendOtp: (phone) async {
          resent = true;
          return 'Code renvoyé';
        },
      );

      final router = GoRouter(
        initialLocation: '/verify-otp?phone=622112233',
        routes: [
          GoRoute(
            path: '/verify-otp',
            builder: (_, state) => OtpVerificationScreen(
              initialPhone: state.uri.queryParameters['phone'] ?? '',
            ),
          ),
          GoRoute(path: '/login', builder: (_, __) => const Scaffold(body: Text('LoginPage'))),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(stubRepo)],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Test resend OTP
      await tester.tap(find.text('Renvoyer le code OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(resent, isTrue);
      expect(find.textContaining('Renvoyer dans'), findsOneWidget);

      // Test verify OTP -> shows pending dialog
      await tester.enterText(find.byType(TextFormField).at(1), '123456');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Vérifier le code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Numéro vérifié'), findsOneWidget);

      await tester.tap(find.text('Retour à la connexion'));
      await tester.pumpAndSettle();
      expect(find.text('LoginPage'), findsOneWidget);
    });

    testWidgets('ProfileSelectionScreen renders 5 role cards and AdminHomeScreen renders admin workspace',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileSelectionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Citoyen'), findsOneWidget);
      expect(find.text('PME'), findsOneWidget);
      expect(find.text('ZTT'), findsOneWidget);
      expect(find.text('Usine'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Mairie'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mairie'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const AdminHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Espace Administrateur'), findsOneWidget);
      expect(find.text('Session Admin active'), findsOneWidget);
    });
  });
}
