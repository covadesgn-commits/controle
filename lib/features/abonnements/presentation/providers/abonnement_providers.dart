import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/location_service.dart';
import '../../data/models/abonnement_model.dart';
import '../../data/repositories/supabase_abonnement_repository.dart';
import '../../domain/repositories/abonnement_repository.dart';
import '../../domain/services/payment_service.dart';

final abonnementRepositoryProvider = Provider<AbonnementRepository>((ref) {
  return SupabaseAbonnementRepository(Supabase.instance.client);
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return OrangeMoneyPaymentService(ref.watch(abonnementRepositoryProvider));
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Localisation GPS détectée du citoyen (commune, quartier, adresse).
final citizenLocationProvider = StateProvider<CitizenLocation?>((ref) => null);

final availablePMEsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(abonnementRepositoryProvider);
  final location = ref.watch(citizenLocationProvider);

  if (location == null) return [];

  return repository.getAvailablePMEs(
    commune: location.commune,
    quartier: location.quartier,
    administrativeAddress: location.administrativeAddress,
  );
});

final activeAbonnementProvider = FutureProvider<AbonnementModel?>((ref) async {
  final repository = ref.watch(abonnementRepositoryProvider);
  return repository.getActiveAbonnement();
});

final pmeDetailsProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, pmeId) async {
  final repository = ref.watch(abonnementRepositoryProvider);
  return repository.getPmeDetails(pmeId);
});
