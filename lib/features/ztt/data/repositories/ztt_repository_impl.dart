import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/models/ztt_report.dart';
import '../../domain/models/factory_model.dart';
import '../../domain/repositories/ztt_repository.dart';

class ZttRepositoryImpl implements IZttRepository {
  final SupabaseClient _client;

  ZttRepositoryImpl(this._client);

  Map<String, dynamic>? _nestedRow(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return null;
  }

  @override
  Future<List<ZttReport>> getHistory() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('ztt_entries')
        .select('''
          *,
          ztt_entry_sorted_materials (*)
        ''')
        .eq('ztt_id', user.id)
        .order('receiveddate', ascending: false);

    return (response as List).map((json) {
      final detailsJson = json['ztt_entry_sorted_materials'] as List? ?? [];
      final selections = detailsJson.map((d) => WasteTypeSelection(
            type: d['material']?.toString() ?? 'Inconnu',
            weight: (d['quantity'] as num?)?.toDouble() ?? 0.0,
          )).toList();

      return ZttReport(
        id: json['id'].toString(),
        date: DateTime.tryParse(json['receiveddate']?.toString() ?? '') ?? DateTime.now(),
        totalWeight: (json['receivedweight'] as num?)?.toDouble() ?? 0.0,
        selections: selections,
        locationName: json['notes']?.toString() ?? 'Zone de Transit',
        location: const LatLng(0, 0),
        factoryId: '',
        factoryName: 'En attente',
        zttId: json['ztt_id']?.toString() ?? '',
      );
    }).toList();
  }

  @override
  Future<void> submitSortingReport({
    required List<WasteTypeSelection> selections,
    required String factoryId,
    String? locationName,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non connecté');

    final totalWeight = selections.fold<double>(0, (sum, s) => sum + s.weight);

    final entry = await _client.from('ztt_entries').insert({
      'ztt_id': user.id,
      'receivedweight': totalWeight,
      'receiveddate': DateTime.now().toIso8601String(),
      'sortingcompleted': true,
      'sortingcompleteddate': DateTime.now().toIso8601String(),
      'notes': locationName,
    }).select().single();

    final entryId = entry['id'].toString();

    for (final s in selections) {
      await _client.from('ztt_entry_sorted_materials').insert({
        'ztt_entry_id': entryId,
        'material': s.type,
        'quantity': s.weight,
        'unit': 'kg',
      });

      await _client.from('materials_available').insert({
        'ztt_id': user.id,
        'zttentry_id': entryId,
        'material': s.type,
        'quantity': s.weight,
        'unit': 'kg',
        'priceperunit': 1000,
        'status': 'disponible',
        'description': 'Matière triée — $locationName',
      });
    }

    // Notifier l'usine sélectionnée + toutes les usines intéressées par ces matières
    final factories = await getFactories();
    final materialNames = selections.map((s) => s.type.toLowerCase()).toList();
    final notified = <String>{};

    for (final factory in factories) {
      final interested = factory.specializedWasteTypes.any((m) {
        final ml = m.toLowerCase();
        return materialNames.any((mat) => ml.contains(mat) || mat.contains(ml));
      });
      if (!interested && factory.id != factoryId) continue;
      if (notified.contains(factory.id)) continue;
      notified.add(factory.id);

      await _client.from('notifications').insert({
        'user_id': factory.id,
        'title': 'Nouvelles matières disponibles',
        'message':
            'ZTT : ${totalWeight.toStringAsFixed(1)} kg triés (${selections.map((s) => s.type).join(', ')}). Consultez les matières disponibles.',
        'type': 'material_available',
        'isread': false,
        'relatedentity_type': 'ztt_entry',
        'relatedentity_id': entryId,
      });
    }
  }

  @override
  Future<List<FactoryModel>> getFactories() async {
    final response = await _client
        .from('users')
        .select('''
          id,
          name,
          email,
          phone,
          location_address,
          factory_info(factoryname, industrytype, materialsaccepted, address)
        ''')
        .eq('role', 'usine')
        .eq('isactive', true)
        .order('name');

    return (response as List).map((json) {
      final info = _nestedRow(json['factory_info']);
      final materials = info?['materialsaccepted'];
      return FactoryModel(
        id: json['id'] as String,
        name: (info?['factoryname'] as String?) ?? json['name'] as String? ?? 'Usine sans nom',
        description: info?['industrytype'] as String? ?? '',
        specializedWasteTypes: materials is List
            ? materials.map((e) => e.toString()).toList()
            : <String>[],
        address: (info?['address'] as String?) ?? json['location_address'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
    }).toList();
  }
}
