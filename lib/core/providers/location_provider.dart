import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/location_service.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Localisation GPS détectée du citoyen (commune, quartier, adresse).
final citizenLocationProvider = StateProvider<CitizenLocation?>((ref) => null);
