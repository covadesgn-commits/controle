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

  Future<void> signOut();

  AppUser? getCurrentUser();

  Future<String?> getUserRole(String userId);

  Stream<AppUser?> get authStateChanges;
}
