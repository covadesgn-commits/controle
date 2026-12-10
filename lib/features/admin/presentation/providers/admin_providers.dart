import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/node_admin_repository.dart';

export '../../data/repositories/node_admin_repository.dart'
    show adminRepositoryProvider;

final adminStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return {};
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getSystemStats();
});

final adminUsersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllUsers();
});

final adminPendingValidationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getPendingValidations();
});
