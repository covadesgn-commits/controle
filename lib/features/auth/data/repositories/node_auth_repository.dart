import 'dart:async';
import 'dart:convert';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class NodeAuthRepository implements AuthRepository {
  final ApiClient _apiClient;
  final _authStateController = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  NodeAuthRepository({ApiClient? apiClient, bool autoInit = true})
      : _apiClient = apiClient ?? ApiClient() {
    if (autoInit) {
      _initUser();
    }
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
          return;
        }
      } catch (e) {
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
    final city = metadata?['location_city'] ?? metadata?['city'] ?? 'Conakry';
    final commune = metadata?['location_commune'] ?? metadata?['commune'] ?? 'Kaloum';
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
        'address': address,
      }
    };

    final response = await _apiClient.post('/api/auth/register', data: payload);
    if (response.data['success'] == true) {
      if (role == 'pme' || role == 'ztt') {
        // PMEs and ZTTs require Mairie validation before active login
        return null;
      }
      try {
        return await signIn(email: email, password: password);
      } catch (_) {
        return null;
      }
    }
    throw Exception(response.data['message'] ?? 'Erreur d\'inscription');
  }

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    final cleanId = email.trim();
    final isEmail = cleanId.contains('@');
    final response = await _apiClient.post('/api/auth/login', data: {
      'phone': cleanId,
      'email': isEmail ? cleanId.toLowerCase() : cleanId,
      'identifier': cleanId,
      'password': password,
    });

    if (response.data['success'] == true) {
      final data = response.data['data'] as Map<String, dynamic>;
      final token = data['token'] as String;
      await TokenStorageService.saveToken(token);

      // Fetch complete profile via /api/auth/me
      try {
        final meResponse = await _apiClient.get('/api/auth/me');
        if (meResponse.data['success'] == true && meResponse.data['data'] != null) {
          _currentUser = AppUser.fromJson(Map<String, dynamic>.from(meResponse.data['data'] as Map));
        } else {
          _currentUser = AppUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
        }
      } catch (_) {
        _currentUser = AppUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
      }

      await TokenStorageService.saveUserData(jsonEncode(_currentUser!.toJson()));
      _authStateController.add(_currentUser);
      return _currentUser;
    }
    throw Exception(response.data['message'] ?? 'Échec de connexion');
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
  Future<void> signOut() async {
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
