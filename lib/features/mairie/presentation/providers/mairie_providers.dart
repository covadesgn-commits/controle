import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../../core/utils/french_labels.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/node_mairie_repository.dart';
import '../../domain/models/mairie_map_marker.dart';

export '../../data/repositories/node_mairie_repository.dart' show mairieRepositoryProvider;

final mairieRecentReportsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getRecentReports();
});

final mapMarkersProvider = FutureProvider<List<MairieMapMarker>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(mairieRepositoryProvider);
  final rawMarkers = await repository.getMapMarkers();
  
  return rawMarkers.map((m) {
    final typeStr = m['marker_type'];
    if (typeStr == 'report') return MairieMapMarker.fromReport(m);
    if (typeStr == 'pme') return MairieMapMarker.fromEntity(m, MarkerType.pme);
    return MairieMapMarker.fromEntity(m, MarkerType.ztt);
  }).toList();
});

final mairieTotalReportsCountProvider = FutureProvider<int>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return 0;
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getTotalReportsCount();
});

final mairiePendingReportsCountProvider = FutureProvider<int>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return 0;
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getPendingReportsCount();
});

final mairieResolvedReportsCountProvider = FutureProvider<int>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return 0;
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getResolvedReportsCount();
});

final mairieServicesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getMunicipalServices();
});

final mairieProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté (blocage 10
  // « profil mairie = identité du compte seed » a la même racine).
  // Correctif V2 blocage 10 : l'ancien provider appelait /api/auth/me une
  // seule fois et gardait la valeur toute la vie de l'app. Après
  // déconnexion + login avec un autre compte mairie (même session),
  // l'accueil et le profil affichaient toujours le premier compte
  // (« Mairie de Labé Centre / +224621110001 / Hôtel de Ville »). En
  // dépendant du compte connecté, tout changement de compte (login,
  // logout, vérification OTP) recalcule le profil via /api/auth/me.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return null;
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getProfile();
});

final mairiePmesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getPmesInCommune();
});

final mairieZttsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getZttsInCommune();
});

final mairieGlobalStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return {};
  final repository = ref.watch(mairieRepositoryProvider);
  return repository.getGlobalStats();
});

final mairieRecentActivitiesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  final reports = await ref.watch(mairieRecentReportsProvider.future);

  return reports.map((report) {
    final status = (report['status'] ?? 'nouveau').toString();
    final category = (report['category'] ?? 'déchets').toString();
    final address = (report['location_address'] ?? 'Localisation non renseignée').toString();

    return {
      'type': 'Signalement',
      'title': category,
      'description': '${FrenchLabels.status(status)} - $address',
      'date': report['createdat'],
      'priority': report['priority'] ?? 'moyenne',
    };
  }).toList();
});
