 import 'dart:async';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../constants/guinea_geography.dart';

/// Résultat de la géolocalisation d'un citoyen en Guinée (pilote Labé).
class CitizenLocation {
  final double latitude;
  final double longitude;
  final String commune;
  final String? quartier;
  final String? administrativeAddress;

  const CitizenLocation({
    required this.latitude,
    required this.longitude,
    required this.commune,
    this.quartier,
    this.administrativeAddress,
  });
}

/// Service centralisé de géolocalisation — GPS uniquement, pas de saisie manuelle.
class LocationService {
  /// Toutes les communes de Guinée (la détection ne se limite plus à Conakry).
  static List<String> get guineaCommunes =>
      GuineaGeography.citiesAndCommunes.values.expand((c) => c).toList();

  /// Communes de Conakry (conservé pour compatibilité).
  static const List<String> conakryCommunes = [
    'Kaloum',
    'Dixinn',
    'Matam',
    'Ratoma',
    'Matoto',
  ];

  /// Demande la permission et récupère la position GPS + commune/quartier.
  Future<CitizenLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationException(
        'Les services de localisation sont désactivés. Activez le GPS dans les paramètres de votre appareil.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw LocationException(
        'La permission de localisation est requise pour trouver les PME de votre zone.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Les permissions de localisation sont définitivement refusées. Activez-les dans les paramètres de l\'application.',
      );
    }

    // Timeout (blocage V2 n°13) : sans lui, getCurrentPosition peut rester
    // bloqué indéfiniment (spinner infini sur « Activer ma position »).
    late final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw LocationException(
        'Impossible de récupérer votre position. Vérifiez le GPS ou choisissez Labé Centre.',
      );
    }

    final resolved = await _resolveAdministrativeArea(position);
    return CitizenLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      commune: resolved.commune,
      quartier: resolved.quartier,
      administrativeAddress: resolved.administrativeAddress,
    );
  }

  Future<({String commune, String? quartier, String? administrativeAddress})>
      _resolveAdministrativeArea(Position position) async {
    String commune = GuineaGeography.defaultCommune;
    String? quartier;
    String? administrativeAddress;

    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 10));
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        quartier = place.subLocality ?? place.thoroughfare;
        administrativeAddress = [
          place.street,
          place.subLocality,
          place.locality,
        ].where((s) => s != null && s.isNotEmpty).join(', ');

        final locality = place.locality ?? place.subAdministrativeArea;
        for (final c in guineaCommunes) {
          if (locality != null && locality.toLowerCase().contains(c.toLowerCase())) {
            commune = c;
            break;
          }
        }
      }
    } catch (_) {
      commune = _communeFromCoordinates(position.latitude, position.longitude);
    }

    return (commune: commune, quartier: quartier, administrativeAddress: administrativeAddress);
  }

  String _communeFromCoordinates(double latitude, double longitude) {
    // Zone du pilote : Labé (lat 11.0–11.6, lng -12.6–-12.0).
    if (latitude >= 11.0 &&
        latitude <= 11.6 &&
        longitude >= -12.6 &&
        longitude <= -12.0) {
      return GuineaGeography.defaultCommune;
    }
    if (latitude < 9.52) return 'Kaloum';
    if (latitude < 9.54) return 'Dixinn';
    if (latitude < 9.56) return 'Matam';
    if (latitude < 9.59) return 'Ratoma';
    if (latitude <= 10.0) return 'Matoto';
    // Hors des zones connues (ex. GPS d'émulateur) : repli pilote, pas Matoto.
    return GuineaGeography.defaultCommune;
  }

  /// Extrait une commune de Guinée depuis un texte libre (prestation événementielle).
  static String? extractCommuneFromText(String text) {
    final normalized = text.trim().toLowerCase();
    for (final commune in guineaCommunes) {
      if (normalized.contains(commune.toLowerCase())) {
        return commune;
      }
    }
    return null;
  }
}

class LocationException implements Exception {
  final String message;
  LocationException(this.message);

  @override
  String toString() => message;
}
