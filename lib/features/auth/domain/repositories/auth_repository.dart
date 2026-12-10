import '../entities/app_user.dart';

class OtpVerificationResult {
  final AppUser? user;
  final String? token;
  final bool pendingValidation;
  final String message;

  const OtpVerificationResult({
    this.user,
    this.token,
    this.pendingValidation = false,
    this.message = '',
  });
}

abstract class AuthRepository {
  Future<AppUser?> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? metadata,
  });

  Future<AppUser?> signIn({
    required String email,
    required String password,
  });

  Future<OtpVerificationResult> verifyOtp({
    required String phone,
    required String otp,
  });

  Future<String> resendOtp({required String phone});

  Future<String> forgotPassword({required String phone});

  Future<String> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
  });

  /// Met à jour le profil de l'utilisateur connecté (nom, email, localisation).
  /// PUT /api/auth/profile — renvoie le profil à jour.
  Future<AppUser> updateProfile({
    String? name,
    String? email,
    Map<String, dynamic>? location,
  });

  /// Change le mot de passe de l'utilisateur connecté (vérifie l'ancien).
  /// PUT /api/auth/change-password — renvoie le message de succès.
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> signOut();

  AppUser? getCurrentUser();

  Future<String?> getUserRole(String userId);

  Stream<AppUser?> get authStateChanges;
}
