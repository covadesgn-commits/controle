import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mairieRepositoryProvider = Provider<MairieRepository>((ref) {
  return MairieRepository(Supabase.instance.client);
});

class MairieRepository {
  final SupabaseClient _supabase;

  MairieRepository(this._supabase);

  Future<String?> _mairieCommune() async {
    final profile = await getProfile();
    return profile?['commune'] as String?;
  }

  Future<List<Map<String, dynamic>>> getRecentReports() async {
    final commune = await _mairieCommune();
    var query = _supabase
        .from('citizen_reports')
        .select('id, category, location_address, location_commune, status, priority, createdat');

    if (commune != null && commune.isNotEmpty) {
      query = query.ilike('location_commune', commune);
    }

    final response = await query.order('createdat', ascending: false).limit(20);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getTotalReportsCount() async {
    final commune = await _mairieCommune();
    var query = _supabase.from('citizen_reports').select('id');
    if (commune != null && commune.isNotEmpty) {
      query = query.ilike('location_commune', commune);
    }
    final response = await query;
    return response.length;
  }

  Future<int> getPendingReportsCount() async {
    final commune = await _mairieCommune();
    var query = _supabase
        .from('citizen_reports')
        .select('id')
        .inFilter('status', ['reçu', 'acceptée', 'en_route']);
    if (commune != null && commune.isNotEmpty) {
      query = query.ilike('location_commune', commune);
    }
    final response = await query;
    return response.length;
  }

  Future<int> getResolvedReportsCount() async {
    final commune = await _mairieCommune();
    var query = _supabase
        .from('citizen_reports')
        .select('id')
        .inFilter('status', [
          'collectée',
          'livrée_ztt',
          'tri_effectué',
          'récupéré_usine',
          'disponible_matière',
        ]);
    if (commune != null && commune.isNotEmpty) {
      query = query.ilike('location_commune', commune);
    }
    final response = await query;
    return response.length;
  }

  /// PME inscrites dans la commune de la mairie connectée.
  Future<List<Map<String, dynamic>>> getPmesInCommune() async {
    final commune = await _mairieCommune();
    if (commune == null || commune.isEmpty) return [];

    final response = await _supabase
        .from('users')
        .select('''
          id, name, phone, email, location_address, location_commune, isactive,
          pme_info(businessname, representative_name, validation_status, balance, orange_money_phone)
        ''')
        .eq('role', 'pme')
        .ilike('location_commune', commune)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  /// Valider ou refuser une PME (RPC Supabase).
  Future<void> validatePme(String pmeId, {required bool approved}) async {
    await _supabase.rpc('validate_pme_by_mairie', params: {
      'p_pme_id': pmeId,
      'p_approved': approved,
    });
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
    final commune = await _mairieCommune();

    var reportsQuery = _supabase
        .from('citizen_reports')
        .select('id, category, location_address, status, priority, location_coordinates_lat, location_coordinates_lng')
        .inFilter('status', ['reçu', 'acceptée', 'en_route', 'collectée']);
    if (commune != null && commune.isNotEmpty) {
      reportsQuery = reportsQuery.ilike('location_commune', commune);
    }
    final reportsResponse = await reportsQuery;

    var pmeQuery = _supabase
        .from('users')
        .select('id, name, location_address, location_commune, location_coordinates_lat, location_coordinates_lng, isactive, pme_info(businessname, validation_status)')
        .eq('role', 'pme');
    if (commune != null && commune.isNotEmpty) {
      pmeQuery = pmeQuery.ilike('location_commune', commune);
    }
    final pmeResponse = await pmeQuery;

    final zttResponse = await _supabase
        .from('users')
        .select('id, name, location_address, location_coordinates_lat, location_coordinates_lng, isactive, ztt_info(centername)')
        .eq('role', 'ztt');

    return [
      ...List<Map<String, dynamic>>.from(reportsResponse).map((r) => {...r, 'marker_type': 'report'}),
      ...List<Map<String, dynamic>>.from(pmeResponse).map((p) => {...p, 'marker_type': 'pme'}),
      ...List<Map<String, dynamic>>.from(zttResponse).map((z) => {...z, 'marker_type': 'ztt'}),
    ];
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('users')
          .select('*, mairie_info(*)')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        final mairieInfo = response['mairie_info'] as Map<String, dynamic>?;
        return {
          'name': response['name'] ?? 'Responsable mairie',
          'email': response['email'] ?? user.email,
          'phone': response['phone'] ?? '+224 ...',
          'mairie_name': mairieInfo?['commune'] ?? 'Mairie de Conakry',
          'address': response['location_address'] ?? 'Adresse non renseignée',
          'commune': mairieInfo?['commune'] ?? response['location_commune'] ?? 'Conakry',
          'role_label': 'Compte Mairie',
        };
      }
    } catch (_) {}

    return {
      'name': 'Responsable mairie',
      'email': user.email,
      'phone': '+224 ...',
      'mairie_name': 'Mairie de Conakry',
      'address': 'Adresse non renseignée',
      'commune': 'Conakry',
      'role_label': 'Compte Mairie',
    };
  }
}
