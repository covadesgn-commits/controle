import 'package:dio/dio.dart';

class ErrorHandler {
  /// Maps a technical error to a clear, user-friendly French message.
  static String getErrorMessage(dynamic error) {
    if (error is DioException) {
      return _handleDioException(error);
    }

    final errorString = error.toString().toLowerCase();

    // Specific database constraint mappings
    if (errorString.contains('phone') && errorString.contains('duplicate') ||
        errorString.contains('users_phone_key')) {
      return 'Ce numéro de téléphone est déjà utilisé par un autre compte.';
    }

    if (errorString.contains('email') && errorString.contains('duplicate') ||
        errorString.contains('users_email_key')) {
      return 'Cette adresse email est déjà utilisée.';
    }

    if (errorString.contains('network') || errorString.contains('connection') || errorString.contains('socketexception')) {
      return 'Problème de connexion au serveur CoVaDeS. Veuillez vérifier votre réseau.';
    }

    if (errorString.contains('timeout')) {
      return 'Le délai d\'attente est dépassé. Veuillez réessayer.';
    }

    return 'Une erreur est survenue. Veuillez réessayer.';
  }

  static String _handleDioException(DioException e) {
    // 1. Check if backend returned a clean JSON message { message: '...' }
    if (e.response != null && e.response?.data is Map) {
      final data = e.response?.data as Map;
      if (data['message'] != null && data['message'].toString().isNotEmpty) {
        final serverMsg = data['message'].toString();
        if (serverMsg.toLowerCase().contains('invalid credentials') ||
            serverMsg.toLowerCase().contains('mot de passe incorrect')) {
          // Connexion par téléphone, pas par email.
          return 'Numéro de téléphone ou mot de passe incorrect.';
        }
        return serverMsg;
      }
    }

    // 2. Map status codes
    final statusCode = e.response?.statusCode;
    if (statusCode == 400) {
      return 'Données saisies invalides. Veuillez vérifier votre formulaire.';
    }
    if (statusCode == 401) {
      return 'Identifiants incorrects ou session expirée.';
    }
    if (statusCode == 403) {
      return 'Vous n\'avez pas l\'autorisation d\'effectuer cette action.';
    }
    if (statusCode == 404) {
      return 'Information demandée introuvable.';
    }
    if (statusCode == 500 || statusCode == 502 || statusCode == 503) {
      return 'Le serveur CoVaDeS rencontre un problème temporaire. Veuillez réessayer.';
    }

    // 3. Network or connection errors
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Le serveur ne répond pas. Vérifiez votre connexion internet.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return 'Impossible de se connecter au serveur backend.';
    }

    return 'Une erreur de communication est survenue.';
  }
}

