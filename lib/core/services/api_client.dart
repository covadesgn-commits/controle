import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'token_storage_service.dart';
import '../config/api_config.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio _dio;

  /// Appelé quand une requête authentifiée reçoit un 401 (session expirée).
  /// Enregistré par main.dart pour rediriger vers /login. Nullable pour
  /// éviter tout cycle d'import avec le routeur.
  static void Function()? onUnauthorized;

  /// Les 401 sur ces routes sont des erreurs de saisie (mauvais mot de
  /// passe, OTP expiré...), pas une session expirée : pas de redirection
  /// vers /login, pour que l'écran affiche son propre message d'erreur.
  static const _authPaths = [
    '/api/auth/login',
    '/api/auth/register',
    '/api/auth/verify-otp',
    '/api/auth/resend-otp',
    '/api/auth/forgot-password',
    '/api/auth/reset-password',
  ];

  bool _handlingUnauthorized = false;

  ApiClient._internal() {
    final baseUrl = _getBaseUrl();
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenStorageService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (kDebugMode) {
            print('❌ [ApiClient] Error: ${error.type} - ${error.message} on ${error.requestOptions.uri}');
            if (error.response != null) {
              print('❌ [ApiClient] Response data: ${error.response?.data}');
            }
          }
          // Session expirée : la requête portait un token (appel authentifié)
          // mais le serveur l'a rejeté (401). On efface le token et on renvoie
          // vers /login au lieu de laisser l'appli afficher des zéros ou une
          // erreur plein écran. Les 401 sans token (ex. login avec un mauvais
          // mot de passe) ne déclenchent rien.
          final hadAuthHeader =
              error.requestOptions.headers.containsKey('Authorization');
          final isAuthRequest = _authPaths.any(
            (p) => error.requestOptions.path.startsWith(p),
          );
          if (error.response?.statusCode == 401 &&
              hadAuthHeader &&
              !isAuthRequest &&
              !_handlingUnauthorized) {
            _handlingUnauthorized = true;
            await TokenStorageService.clearToken();
            onUnauthorized?.call();
            _handlingUnauthorized = false;
          }
          return handler.next(error);
        },
      ),
    );
  }

  String _getBaseUrl() {
    final url = ApiConfig.baseUrl;
    if (kDebugMode) {
      print('🌐 ApiClient Base URL: $url');
    }
    return url;
  }

  Dio get dio => _dio;

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.get(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.put(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }
}
