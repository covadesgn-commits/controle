import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/node_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return NodeAuthRepository();
});

final authStateProvider = StreamProvider<AppUser?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges;
});

final currentUserProvider = Provider<AppUser?>((ref) {
  final asyncState = ref.watch(authStateProvider);
  return asyncState.value ?? ref.watch(authRepositoryProvider).getCurrentUser();
});

final userRoleProvider = FutureProvider<String?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.getUserRole(user.id);
});
