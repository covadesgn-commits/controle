import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/api_client.dart';

final mairieRepositoryProvider = Provider<MairieRepository>((ref) {
  return MairieRepository();
});

class MairieRepository {
  final ApiClient _apiClient = ApiClient();

  MairieRepository([dynamic _]);

  Future<List<Map<String, dynamic>>> getRecentReports() async {
    try {
      final response = await _apiClient.get('/api/mairie/reports');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = List<Map<String, dynamic>>.from(response.data['data']);
        return list.take(20).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<int> getTotalReportsCount() async {
    try {
      final response = await _apiClient.get('/api/mairie/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return (response.data['data']['totalReports'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  Future<int> getPendingReportsCount() async {
    try {
      final response = await _apiClient.get('/api/mairie/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return (response.data['data']['pendingReports'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  Future<int> getResolvedReportsCount() async {
    try {
      final response = await _apiClient.get('/api/mairie/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return (response.data['data']['resolvedReports'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  Future<List<Map<String, dynamic>>> getPmesInCommune() async {
    try {
      final response = await _apiClient.get('/api/mairie/pmes');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<void> validatePme(String pmeId, {required bool approved}) async {
    final response = await _apiClient.put('/api/mairie/pmes/$pmeId/validate', data: {
      'approved': approved,
    });
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de validation PME');
    }
  }

  Future<List<Map<String, dynamic>>> getZttsInCommune() async {
    try {
      final response = await _apiClient.get('/api/mairie/ztts');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<void> validateZtt(String zttId, {required bool approved}) async {
    final response = await _apiClient.put('/api/mairie/ztts/$zttId/validate', data: {
      'approved': approved,
    });
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de validation ZTT');
    }
  }

  Future<Map<String, dynamic>> getGlobalStats() async {
    try {
      final response = await _apiClient.get('/api/mairie/stats');
      if (response.data['success'] == true && response.data['data'] != null) {
        return Map<String, dynamic>.from(response.data['data']);
      }
    } catch (_) {}
    return {};
  }

  Future<void> assignZone(String pmeId, String zoneId) async {
    final response = await _apiClient.put('/api/mairie/pmes/$pmeId/zone', data: {
      'zoneId': zoneId,
    });
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec d\'assignation de zone');
    }
  }

  Future<List<Map<String, dynamic>>> getMunicipalServices() async {
    return [
      {
        'title': 'Validation des signalements',
        'description': 'Vérifier, prioriser et orienter les signalements vers les équipes terrain.',
        'icon': 'fact_check',
      },
      {
        'title': 'Coordination avec les PME',
        'description': 'Affecter les collectes aux partenaires et suivre leur exécution.',
        'icon': 'handshake',
      },
      {
        'title': 'Suivi des zones sensibles',
        'description': 'Identifier les quartiers avec un fort volume de déchets ou de plaintes.',
        'icon': 'map',
      },
      {
        'title': 'Communication citoyenne',
        'description': 'Notifier les habitants sur les opérations de nettoyage et campagnes locales.',
        'icon': 'campaign',
      },
    ];
  }

  Future<List<Map<String, dynamic>>> getMapMarkers() async {
    try {
      final response = await _apiClient.get('/api/mairie/map-markers');
      if (response.data['success'] == true && response.data['data'] != null) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> getZones() async {
    try {
      final response = await _apiClient.get('/api/mairie/map');
      if (response.data['success'] == true && response.data['data'] != null) {
        final data = response.data['data'];
        if (data['zones'] != null) {
          return List<Map<String, dynamic>>.from(data['zones']);
        }
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await _apiClient.get('/api/auth/me');
      if (response.data['success'] == true && response.data['data'] != null) {
        final u = response.data['data'];
        final info = u['mairieInfo'] ?? {};
        // Correctif V2 blocage 10 : l'identité affichée est celle du
        // compte connecté (nom, téléphone, adresse), jamais une valeur
        // en dur. Le nom de l'entité se construit depuis la commune du
        // compte (« Mairie de Labé Centre »), pas depuis un autre compte.
        final commune =
            (info['commune'] ?? u['location']?['commune'] ?? 'Labé Centre').toString();
        return {
          'name': u['name'] ?? 'Responsable mairie',
          'email': u['email'],
          'phone': u['phone'],
          'mairie_name': 'Mairie de $commune',
          'address': u['location']?['address'] ?? 'Adresse non renseignée',
          'commune': commune,
          'role_label': 'Compte Mairie',
        };
      }
    } catch (_) {}
    // Secours neutre (aucune identité d'un autre compte ne doit fuiter ici).
    return {
      'name': 'Responsable mairie',
      'email': '',
      'phone': 'Non renseigné',
      'mairie_name': 'Mairie',
      'address': 'Adresse non renseignée',
      'commune': 'Labé Centre',
      'role_label': 'Compte Mairie',
    };
  }
}
