import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final citoyenRepositoryProvider = Provider<CitoyenRepository>((ref) {
  return CitoyenRepository(Supabase.instance.client);
});

class CitoyenRepository {
  final SupabaseClient _supabase;

  CitoyenRepository(this._supabase);

  // ----- PME Subscriptions (legacy — voir features/abonnements) -----

  Future<bool> hasActiveSubscription() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    final abonnement = await _supabase
        .from('abonnements')
        .select('id')
        .eq('citoyen_id', userId)
        .eq('statut', 'active')
        .maybeSingle();

    if (abonnement != null) return true;

    final legacy = await _supabase
        .from('citizen_subscriptions')
        .select('id')
        .eq('citizen_id', userId)
        .eq('status', 'active')
        .maybeSingle();

    return legacy != null;
  }

  Future<void> subscribeToPME(String pmeId) async {
    throw UnsupportedError(
      'Utilisez PaymentService.paySubscription() via l\'écran récapitulatif.',
    );
  }

  // ----- Waste Reporting -----

  Future<void> reportWaste({
    required String category,
    required String size,
    required String description,
    required double lat,
    required double lng,
    required String address,
    required File imageFile,
    String? commune,
    String? quartier,
    String priority = 'moyenne',
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Utilisateur non connecté');

      // 1. Find assigned PME (Active subscription — abonnements ou legacy)
      var subscription = await _supabase
          .from('abonnements')
          .select('pme_id')
          .eq('citoyen_id', userId)
          .eq('statut', 'active')
          .maybeSingle();

      subscription ??= await _supabase
          .from('citizen_subscriptions')
          .select('pme_id')
          .eq('citizen_id', userId)
          .eq('status', 'active')
          .maybeSingle();
      
      final assignedPmeId = subscription?['pme_id'];

      // 2. Upload the image to Supabase Storage
      final fileExt = imageFile.path.split('.').last;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = 'reports/$userId/$fileName';

      try {
        await _supabase.storage.from('reports_images').upload(filePath, imageFile);
      } catch (storageError) {
        throw Exception('Échec de l\'envoi de l\'image : $storageError (vérifiez si le bucket "reports_images" existe)');
      }

      final photoUrl = _supabase.storage.from('reports_images').getPublicUrl(filePath);

      // 3. Insert the report into the database
      final dbSize = size.toLowerCase(); 

      try {
        await _supabase.from('citizen_reports').insert({
          'citizen_id': userId,
          'category': category.toLowerCase(),
          'size': dbSize,
          'description': description,
          'photos': [photoUrl],
          'location_coordinates_lat': lat,
          'location_coordinates_lng': lng,
          'location_address': address,
          'location_commune': commune,
          'location_quartier': quartier,
          'priority': priority,
          'status': 'reçu',
          'assignedpmeid': assignedPmeId,
        });
      } catch (dbError) {
        throw Exception('Erreur d\'enregistrement en base : $dbError');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ----- Recent Actions -----

  Future<List<Map<String, dynamic>>> getRecentReports() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Utilisateur non connecté');

    final response = await _supabase
        .from('citizen_reports')
        .select()
        .eq('citizen_id', userId)
        .order('createdat', ascending: false)
        .limit(5);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getRecentSubscriptions() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Utilisateur non connecté');

    final response = await _supabase
        .from('abonnements')
        .select('''
          id,
          statut,
          created_at,
          pme_id,
          users!abonnements_pme_id_fkey(name)
        ''')
        .eq('citoyen_id', userId)
        .order('created_at', ascending: false)
        .limit(5);

    return List<Map<String, dynamic>>.from(response);
  }

  // --- Marketplace ---

  Future<List<Map<String, dynamic>>> getProducts() async {
    final response = await _supabase
        .from('factory_products')
        .select()
        .eq('ispublished', true)
        .order('createdat', ascending: false);
    
    // Map the DB fields to the expected UI fields
    return (response as List).map((p) {
      final images = p['images'] as List?;
      return {
        'category': p['category'] ?? 'Général',
        'title': p['name'] ?? 'Sans nom',
        'price': '${p['price']} ${p['currency'] ?? 'GNF'}',
        'image': (images != null && images.isNotEmpty) ? images[0] : null,
      };
    }).toList();
  }

  // --- Profile Stats ---

  Future<int> getReportCount() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    final response = await _supabase
        .from('citizen_reports')
        .select('id')
        .eq('citizen_id', userId);
    
    return response.length;
  }

  Future<String?> getActivePMESubscription() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;

    var response = await _supabase
        .from('abonnements')
        .select('users!abonnements_pme_id_fkey(name)')
        .eq('citoyen_id', userId)
        .eq('statut', 'active')
        .maybeSingle();

    response ??= await _supabase
        .from('citizen_subscriptions')
        .select('users!pme_id(name)')
        .eq('citizen_id', userId)
        .eq('status', 'active')
        .maybeSingle();
    
    if (response == null) return null;
    
    final usersData = response['users'] ?? response['users!pme_id'] ?? response['users!abonnements_pme_id_fkey'];
    if (usersData != null) {
      if (usersData is Map) {
        return usersData['name'] as String?;
      } else if (usersData is List && usersData.isNotEmpty) {
        final first = usersData[0];
        if (first is Map) {
          return first['name'] as String?;
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    // 1. Try to get from public.users table
    try {
      final response = await _supabase
          .from('users')
          .select('name, email, phone, location_commune, location_quartier, location_address')
          .eq('id', user.id)
          .maybeSingle();
      
      if (response != null && response['name'] != null) {
        return response;
      }
    } catch (_) {
      // Table might not exist or user not in it
    }

    // 2. Fallback to auth metadata
    final metadata = user.userMetadata;
    if (metadata != null) {
      return {
        'name': metadata['full_name'] ?? metadata['first_name'] ?? metadata['name'],
        'email': user.email,
        'phone': metadata['contact_phone'] ?? user.phone,
      };
    }
    
    return null;
  }
}
