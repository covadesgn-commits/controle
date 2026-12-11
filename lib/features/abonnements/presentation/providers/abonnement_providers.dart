import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/providers/location_provider.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/abonnement_model.dart';
import '../../data/repositories/node_abonnement_repository.dart';
import '../../domain/repositories/abonnement_repository.dart';
import '../../domain/services/payment_service.dart';

export '../../../../core/providers/location_provider.dart';

final abonnementRepositoryProvider = Provider<AbonnementRepository>((ref) {
  return NodeAbonnementRepository();
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return OrangeMoneyPaymentService(ref.watch(abonnementRepositoryProvider));
});

final availablePMEsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté (la commune
  // lue dans les données stockées serait sinon celle de l'ancien compte).
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(abonnementRepositoryProvider);
  
  // 1. Lire la commune enregistrée dans le profil citoyen
  String? commune;
  final userData = await TokenStorageService.getUserData();
  if (userData != null) {
    if (userData['location'] is Map) {
      commune = userData['location']['commune']?.toString();
    }
    commune ??= userData['commune']?.toString();
  }

  // 2. Fallback position GPS si renseignée
  if (commune == null || commune.isEmpty) {
    final location = ref.watch(citizenLocationProvider);
    commune = location?.commune;
  }

  final finalCommune = (commune != null && commune.isNotEmpty) ? commune : GuineaGeography.defaultCommune;

  return repository.getAvailablePMEs(
    commune: finalCommune,
  );
});

final activeAbonnementProvider = FutureProvider<AbonnementModel?>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  final repository = ref.watch(abonnementRepositoryProvider);
  return repository.getActiveAbonnement();
});

final pmeDetailsProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, pmeId) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  final repository = ref.watch(abonnementRepositoryProvider);
  return repository.getPmeDetails(pmeId);
});
