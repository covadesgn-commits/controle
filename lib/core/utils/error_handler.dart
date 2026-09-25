import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHandler {
  /// Maps a technical error to a clear, user-friendly French message.
  static String getErrorMessage(dynamic error) {
    if (error is DioException) {
      return _handleDioException(error);
    }

    if (error is AuthException) {
      return _handleAuthException(error);
    }
    
    if (error is PostgrestException) {
      return _handlePostgrestException(error);
    }

    final errorString = error.toString().toLowerCase();

    // Specific database constraint mappings
    if (errorString.contains('users_phone_key') || 
        errorString.contains('duplicate key value violates unique constraint "users_phone_key"')) {
      return 'Ce numéro de téléphone est déjà utilisé par un autre compte.';
    }

    if (errorString.contains('users_email_key') || 
        errorString.contains('duplicate key value violates unique constraint "users_email_key"')) {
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
        if (serverMsg.toLowerCase().contains('invalid credentials')) {
          return 'Email / Nom d\'utilisateur ou mot de passe incorrect.';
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

  static String _handleAuthException(AuthException e) {
    final message = e.message.toLowerCase();

    if (message.contains('invalid login credentials') || 
        message.contains('invalid email or password')) {
      return 'Email ou mot de passe incorrect.';
    }

    if (message.contains('email not confirmed')) {
      return 'Veuillez confirmer votre adresse email avant de vous connecter.';
    }

    if (message.contains('already registered') || 
        message.contains('user already exists')) {
      return 'Un compte avec cet email existe déjà.';
    }

    if (message.contains('password should be') || 
        message.contains('password is too short')) {
      return 'Le mot de passe est trop court (min. 6 caractères).';
    }

    if (message.contains('users_phone_key')) {
      return 'Ce numéro de téléphone est déjà utilisé.';
    }

    return e.message;
  }

  static String _handlePostgrestException(PostgrestException e) {
    final message = e.message.toLowerCase();

    if (message.contains('users_phone_key')) {
      return 'Ce numéro de téléphone est déjà utilisé.';
    }

    return 'Impossible de charger les informations. Veuillez vérifier votre connexion.';
  }
}
