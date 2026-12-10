import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/realtime_notification_service.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class NodeAuthRepository implements AuthRepository {
  final ApiClient _apiClient = ApiClient();
  final _authStateController = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  NodeAuthRepository() {
    _initUser();
  }

  Future<void> _initUser() async {
    final token = await TokenStorageService.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final response = await _apiClient.get('/api/auth/me');
        if (response.data['success'] == true) {
          _currentUser = AppUser.fromJson(response.data['data']);
          _authStateController.add(_currentUser);
          await TokenStorageService.saveUserData(jsonEncode(_currentUser!.toJson()));
          unawaited(RealtimeNotificationService().connect(token: token));
          return;
        }
      } catch (e) {
        // Blocage 4 — token rejeté par le serveur (401) : la session est
        // morte, on ne ressuscite pas l'ancien compte depuis le cache.
        // Sans cela, l'appli affiche l'ancien utilisateur alors que le
        // token est invalide, et le socket créé avec ce token mort
        // retente ensuite en boucle (blocage 5). Une erreur réseau
        // (pas de 401) garde le repli sur le cache, pour l'hors-ligne.
        if (e is DioException && e.response?.statusCode == 401) {
          await TokenStorageService.clearToken();
          RealtimeNotificationService().disconnect();
          _currentUser = null;
          _authStateController.add(null);
          return;
        }
        // Token invalid or network issue, fallback to stored user data if any
        final cachedData = await TokenStorageService.getUserData();
        if (cachedData != null) {
          try {
            _currentUser = AppUser.fromJson(cachedData);
            _authStateController.add(_currentUser);
            return;
          } catch (_) {}
        }
      }
    }
    _currentUser = null;
    _authStateController.add(null);
  }

  @override
  Future<AppUser?> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? metadata,
  }) async {
    final name = metadata?['name'] ?? 
                 metadata?['full_name'] ?? 
                 metadata?['business_name'] ?? 
                 metadata?['center_name'] ?? 
                 metadata?['factory_name'] ?? 
                 email.split('@').first;
    final phone = metadata?['phone'] ?? metadata?['contact_phone'] ?? '0000000000';
    final role = metadata?['role'] ?? 'citizen';
    final city = metadata?['location_city'] ?? metadata?['city'] ?? 'Labé';
    final commune = metadata?['location_commune'] ?? metadata?['commune'] ?? 'Labé Centre';
    final quartier = metadata?['location_quartier'] ?? metadata?['quartier'] ?? '';
    final address = metadata?['location_address'] ?? (quartier.isNotEmpty ? '$quartier, $commune' : commune);

    final payload = {
      ...(metadata ?? {}),
      'name': name,
      'email': email.trim().toLowerCase(),
      'password': password,
      'phone': phone,
      'role': role,
      'location': {
        'city': city,
        'commune': commune,
        'quartier': quartier,
        'address': address
      }
    };

    final response = await _apiClient.post('/api/auth/register', data: payload);
    if (response.data['success'] == true) {
      // Pas de connexion automatique : le compte vient d'être créé mais il
      // n'est pas encore actif tant que le numéro n'a pas été vérifié par
      // le code OTP. L'écran d'inscription redirige vers /verify-otp.
      return null;
    }
    throw Exception(response.data['message'] ?? 'Erreur d\'inscription');
  }

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post('/api/auth/login', data: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });

    if (response.data['success'] == true) {
      final data = response.data['data'];
      final token = data['token'] as String;
      await TokenStorageService.saveToken(token);

      // Fetch complete profile via /api/auth/me
      final meResponse = await _apiClient.get('/api/auth/me');
      if (meResponse.data['success'] == true) {
        _currentUser = AppUser.fromJson(meResponse.data['data']);
      } else {
        _currentUser = AppUser.fromJson(data['user']);
      }

      await TokenStorageService.saveUserData(jsonEncode(_currentUser!.toJson()));
      _authStateController.add(_currentUser);
      // Blocage 5 — ré-authentification temps réel : détruire d'abord
      // l'ancien socket (token précédent ou invalide) puis reconnecter
      // avec le nouveau token.
      RealtimeNotificationService().disconnect();
      unawaited(RealtimeNotificationService().connect(token: token));
      return _currentUser;
    }
    throw Exception(response.data['message'] ?? 'Échec de connexion');
  }

  @override
  Future<String> forgotPassword({required String phone}) async {
    final response = await _apiClient.post('/api/auth/forgot-password', data: {
      'phone': phone.trim(),
    });

    if (response.data['success'] == true) {
      final data = (response.data['data'] as Map?)?.cast<String, dynamic>() ?? {};
      return data['message']?.toString() ??
          'Un code de réinitialisation a été envoyé par SMS.';
    }

    throw Exception(
        response.data['message'] ?? 'Impossible d\'envoyer le code de réinitialisation.');
  }

  @override
  Future<String> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    final response = await _apiClient.post('/api/auth/reset-password', data: {
      'phone': phone.trim(),
      'otp': otp.trim(),
      'newPassword': newPassword,
    });

    if (response.data['success'] == true) {
      final data = (response.data['data'] as Map?)?.cast<String, dynamic>() ?? {};
      return data['message']?.toString() ??
          'Mot de passe réinitialisé avec succès.';
    }

    throw Exception(response.data['message'] ?? 'Code invalide ou expiré.');
  }

  @override
  Future<OtpVerificationResult> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await _apiClient.post('/api/auth/verify-otp', data: {
      'phone': phone.trim(),
      'otp': otp.trim(),
    });

    if (response.data['success'] == true) {
      final data = (response.data['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final token = data['token']?.toString();
      final pendingValidation = data['pendingValidation'] == true;
      final rawUser = data['user'];
      AppUser? user = rawUser is Map
          ? AppUser.fromJson(Map<String, dynamic>.from(rawUser))
          : null;

      if (token != null && token.isNotEmpty && !pendingValidation) {
        await TokenStorageService.saveToken(token);
        try {
          final meResponse = await _apiClient.get('/api/auth/me');
          if (meResponse.data['success'] == true && meResponse.data['data'] != null) {
            user = AppUser.fromJson(Map<String, dynamic>.from(meResponse.data['data'] as Map));
          }
        } catch (_) {}

        if (user != null) {
          _currentUser = user;
          await TokenStorageService.saveUserData(jsonEncode(_currentUser!.toJson()));
          _authStateController.add(_currentUser);
          // Blocage 5 — ré-authentification temps réel (voir signIn).
          RealtimeNotificationService().disconnect();
          unawaited(RealtimeNotificationService().connect(token: token));
        }
      }

      return OtpVerificationResult(
        user: user,
        token: token,
        pendingValidation: pendingValidation,
        message: data['message']?.toString() ?? 'Numéro vérifié avec succès.',
      );
    }

    throw Exception(response.data['message'] ?? 'Code OTP invalide ou expiré.');
  }

  @override
  Future<String> resendOtp({required String phone}) async {
    final response = await _apiClient.post('/api/auth/resend-otp', data: {
      'phone': phone.trim(),
    });

    if (response.data['success'] == true) {
      final data = (response.data['data'] as Map?)?.cast<String, dynamic>() ?? {};
      return data['message']?.toString() ?? 'Un nouveau code OTP a été envoyé.';
    }

    throw Exception(response.data['message'] ?? 'Impossible de renvoyer le code OTP.');
  }

  @override
  Future<AppUser> updateProfile({
    String? name,
    String? email,
    Map<String, dynamic>? location,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null && name.trim().isNotEmpty) payload['name'] = name.trim();
    if (email != null && email.trim().isNotEmpty) {
      payload['email'] = email.trim().toLowerCase();
    }
    if (location != null && location.isNotEmpty) {
      // Préserve le type et les coordonnées existantes : le backend remplace
      // le sous-document location tel quel (PUT /api/auth/profile).
      try {
        final meResponse = await _apiClient.get('/api/auth/me');
        if (meResponse.data['success'] == true && meResponse.data['data'] != null) {
          final current = Map<String, dynamic>.from(
              (meResponse.data['data']['location'] as Map?)?.cast<String, dynamic>() ?? {});
          current.addAll(location);
          payload['location'] = current;
        } else {
          payload['location'] = location;
        }
      } catch (_) {
        payload['location'] = location;
      }
    }

    final response = await _apiClient.put('/api/auth/profile', data: payload);
    if (response.data['success'] == true && response.data['data'] != null) {
      final user = AppUser.fromJson(
          Map<String, dynamic>.from(response.data['data'] as Map));
      _currentUser = user;
      await TokenStorageService.saveUserData(jsonEncode(user.toJson()));
      _authStateController.add(user);
      return user;
    }
    throw Exception(
        response.data['message'] ?? 'Impossible de mettre à jour le profil.');
  }

  @override
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _apiClient.put('/api/auth/change-password', data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });

    if (response.data['success'] == true) {
      final data = (response.data['data'] as Map?)?.cast<String, dynamic>() ?? {};
      return data['message']?.toString() ?? 'Mot de passe modifié avec succès.';
    }

    throw Exception(
        response.data['message'] ?? 'Impossible de changer le mot de passe.');
  }

  @override
  Future<void> signOut() async {
    RealtimeNotificationService().disconnect();
    await TokenStorageService.clearToken();
    _currentUser = null;
    _authStateController.add(null);
  }

  @override
  AppUser? getCurrentUser() {
    return _currentUser;
  }

  @override
  Future<String?> getUserRole(String userId) async {
    if (_currentUser != null && _currentUser!.id == userId) {
      return _currentUser!.role;
    }
    try {
      final response = await _apiClient.get('/api/auth/me');
      if (response.data['success'] == true) {
        final user = AppUser.fromJson(response.data['data']);
        return user.role;
      }
    } catch (_) {}
    return _currentUser?.role;
  }

  @override
  Stream<AppUser?> get authStateChanges => _authStateController.stream;
}
