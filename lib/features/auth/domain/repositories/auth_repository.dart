import '../entities/app_user.dart';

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

  Future<void> signOut();

  AppUser? getCurrentUser();

  Future<String?> getUserRole(String userId);

  Stream<AppUser?> get authStateChanges;
}
