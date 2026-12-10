import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/node_admin_repository.dart';

export '../../data/repositories/node_admin_repository.dart'
    show adminRepositoryProvider;

final adminStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getSystemStats();
});

final adminUsersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllUsers();
});

final adminPendingValidationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getPendingValidations();
});
