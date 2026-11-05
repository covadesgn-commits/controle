import 'package:dio/dio.dart';

class ErrorHandler {
  /// Maps a technical error to a clear, user-friendly French message.
  static String getErrorMessage(dynamic error) {
    if (error is DioException) {
      return _handleDioException(error);
    }

    final errorString = error.toString().toLowerCase();

    // Specific database constraint mappings
    if ((errorString.contains('phone') && errorString.contains('duplicate')) ||
        errorString.contains('users_phone_key') ||
        errorString.contains('numéro de téléphone existe déjà')) {
      return 'Ce numéro de téléphone est déjà associé à un compte CoVaDeS.';
    }

    if ((errorString.contains('email') && errorString.contains('duplicate')) ||
        errorString.contains('users_email_key') ||
        errorString.contains('adresse email est déjà')) {
      return 'Cette adresse email est déjà utilisée.';
    }

    if (errorString.contains('en attente de validation')) {
      return 'Votre compte est en attente de validation par la Mairie de votre localité.';
    }

    if (errorString.contains('rejetée par la mairie')) {
      return error.toString();
    }

    if (errorString.contains('network') || 
        errorString.contains('connection') || 
        errorString.contains('socketexception') ||
        errorString.contains('failed host lookup')) {
      return 'Impossible de joindre le serveur CoVaDeS. Vérifiez votre connexion Internet.';
    }

    if (errorString.contains('timeout')) {
      return 'Le délai d\'attente est dépassé. Le serveur se réveille, veuillez réessayer dans quelques instants.';
    }

    return error.toString().replaceAll('Exception:', '').trim();
  }

  static String _handleDioException(DioException e) {
    // 1. Extraire le message JSON renvoyé par le backend si disponible
    if (e.response != null && e.response?.data is Map) {
      final data = e.response?.data as Map;
      if (data['message'] != null && data['message'].toString().isNotEmpty) {
        final serverMsg = data['message'].toString();
        if (serverMsg.toLowerCase().contains('invalid credentials')) {
          return 'Numéro de téléphone ou mot de passe incorrect.';
        }
        return serverMsg;
      }
      if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
        final firstErr = (data['errors'] as List).first;
        if (firstErr is Map && firstErr['msg'] != null) {
          return firstErr['msg'].toString();
        }
      }
    }

    // 2. Gestion selon le code HTTP
    final statusCode = e.response?.statusCode;
    if (statusCode == 400) {
      return 'Données saisies invalides. Veuillez vérifier votre saisie.';
    }
    if (statusCode == 401) {
      return 'Identifiants incorrects ou session expirée.';
    }
    if (statusCode == 403) {
      return 'Accès refusé. Votre compte est peut-être en attente de validation municipale.';
    }
    if (statusCode == 404) {
      return 'Information demandée introuvable sur le serveur.';
    }
    if (statusCode == 500 || statusCode == 502 || statusCode == 503) {
      return 'Le serveur CoVaDeS rencontre un problème temporaire. Veuillez patienter et réessayer.';
    }

    // 3. Erreurs réseau et délais
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Le serveur met du temps à répondre (réveil du service en cours). Veuillez patienter quelques secondes et réessayer.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return 'Impossible de se connecter au serveur CoVaDeS. Vérifiez votre connexion Internet.';
    }

    return 'Une erreur de communication avec le serveur est survenue.';
  }
}
