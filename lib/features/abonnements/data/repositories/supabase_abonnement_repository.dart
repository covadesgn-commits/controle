import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/abonnement_repository.dart';
import '../models/abonnement_model.dart';

class SupabaseAbonnementRepository implements AbonnementRepository {
  final SupabaseClient _supabase;

  SupabaseAbonnementRepository(this._supabase);

  String? get _userId => _supabase.auth.currentUser?.id;

  @override
  Future<List<Map<String, dynamic>>> getAvailablePMEs({
    required String commune,
    String? quartier,
    String? administrativeAddress,
  }) async {
    final response = await _supabase
        .from('users')
        .select('''
          id,
          name,
          phone,
          location_address,
          location_commune,
          location_quartier,
          pme_info(
            businessname,
            ifu,
            rccm,
            orange_money_phone,
            zone_id,
            zones(name, commune, quartier)
          )
        ''')
        .eq('role', 'pme')
        .eq('isactive', true)
        .ilike('location_commune', commune);

    final pmes = List<Map<String, dynamic>>.from(response);
    return pmes.where((pme) => _matchesCitizenZone(
      pme,
      commune: commune,
      quartier: quartier,
      administrativeAddress: administrativeAddress,
    )).toList();
  }

  bool _matchesCitizenZone(
    Map<String, dynamic> pme, {
    required String commune,
    String? quartier,
    String? administrativeAddress,
  }) {
    final pmeCommune = (pme['location_commune'] as String?)?.trim().toLowerCase();
    if (pmeCommune == null || pmeCommune != commune.trim().toLowerCase()) {
      return false;
    }

    final infoList = pme['pme_info'];
    Map<String, dynamic>? info;
    if (infoList is List && infoList.isNotEmpty) {
      info = Map<String, dynamic>.from(infoList.first as Map);
    } else if (infoList is Map) {
      info = Map<String, dynamic>.from(infoList);
    }

    // Filtrage par zone administrative (table zones)
    if (info != null && info['zones'] != null) {
      final zone = info['zones'] is List
          ? (info['zones'] as List).isNotEmpty ? info['zones'][0] : null
          : info['zones'];
      if (zone is Map) {
        final zoneCommune = (zone['commune'] as String?)?.trim().toLowerCase();
        if (zoneCommune != null && zoneCommune != commune.trim().toLowerCase()) {
          return false;
        }
        if (quartier != null && quartier.isNotEmpty) {
          final zoneQuartier = (zone['quartier'] as String?)?.trim().toLowerCase();
          if (zoneQuartier != null &&
              zoneQuartier.isNotEmpty &&
              !zoneQuartier.contains(quartier.trim().toLowerCase()) &&
              !quartier.trim().toLowerCase().contains(zoneQuartier)) {
            return false;
          }
        }
      }
    }

    // Filtrage par quartier si les deux parties ont l'information
    if (quartier != null && quartier.isNotEmpty) {
      final pmeQuartier = (pme['location_quartier'] as String?)?.trim().toLowerCase();
      if (pmeQuartier != null && pmeQuartier.isNotEmpty) {
        final q = quartier.trim().toLowerCase();
        if (!pmeQuartier.contains(q) && !q.contains(pmeQuartier)) {
          return false;
        }
      }
    }

    // Filtrage par adresse administrative si disponible des deux côtés
    if (administrativeAddress != null && administrativeAddress.isNotEmpty) {
      final pmeAddress = (pme['location_address'] as String?)?.trim().toLowerCase();
      if (pmeAddress != null && pmeAddress.isNotEmpty) {
        final addr = administrativeAddress.trim().toLowerCase();
        final communeLower = commune.trim().toLowerCase();
        if (!pmeAddress.contains(communeLower) && !addr.contains(pmeCommune)) {
          // PME couvre toute la commune sans adresse précise → inclure
          if (pme['location_quartier'] == null && info?['zones'] == null) {
            return true;
          }
        }
      }
    }

    return true;
  }

  @override
  Future<AbonnementModel?> getActiveAbonnement() async {
    final userId = _userId;
    if (userId == null) return null;

    final response = await _supabase
        .from('abonnements')
        .select('*, users!abonnements_pme_id_fkey(name)')
        .eq('citoyen_id', userId)
        .eq('statut', 'active')
        .maybeSingle();

    if (response == null) return null;
    return AbonnementModel.fromJson(response);
  }

  @override
  Future<Map<String, dynamic>?> getPmeDetails(String pmeId) async {
    final response = await _supabase
        .from('users')
        .select('''
          id, name, phone, email,
          location_address, location_commune, location_quartier,
          pme_info(businessname, ifu, rccm, orange_money_phone, zone_id, zones(name, commune, quartier))
        ''')
        .eq('id', pmeId)
        .eq('role', 'pme')
        .maybeSingle();

    return response;
  }

  @override
  Future<PaiementResult> processSubscriptionPayment({
    required String pmeId,
    required double amount,
  }) async {
    try {
      final response = await _supabase.rpc(
        'process_subscription_payment',
        params: {'p_pme_id': pmeId, 'p_montant': amount},
      );

      if (response is Map<String, dynamic>) {
        return PaiementResult.fromJson(response);
      }
      if (response is Map) {
        return PaiementResult.fromJson(Map<String, dynamic>.from(response));
      }
      throw Exception('Réponse de paiement invalide');
    } on PostgrestException catch (e) {
      if (e.message.contains('ALREADY_SUBSCRIBED')) {
        throw AlreadySubscribedException();
      }
      rethrow;
    }
  }

  @override
  Future<List<AbonnementModel>> getCitizenAbonnements() async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _supabase
        .from('abonnements')
        .select('*, users!abonnements_pme_id_fkey(name)')
        .eq('citoyen_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => AbonnementModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> cancelActiveAbonnement() async {
    try {
      await _supabase.rpc('cancel_active_subscription');
    } on PostgrestException catch (e) {
      if (e.message.contains('NO_ACTIVE_SUBSCRIPTION')) {
        throw NoActiveSubscriptionException();
      }
      rethrow;
    }
  }
}

class AlreadySubscribedException implements Exception {
  @override
  String toString() => 'ALREADY_SUBSCRIBED';
}

class NoActiveSubscriptionException implements Exception {
  @override
  String toString() => 'NO_ACTIVE_SUBSCRIPTION';
}
