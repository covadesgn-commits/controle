import 'package:latlong2/latlong.dart';
import '../../../../core/services/api_client.dart';
import '../../domain/models/ztt_report.dart';
import '../../domain/models/factory_model.dart';
import '../../domain/repositories/ztt_repository.dart';

class ZttRepositoryImpl implements IZttRepository {
  final ApiClient _apiClient;

  ZttRepositoryImpl([dynamic client])
      : _apiClient = client is ApiClient ? client : ApiClient();

  /// Maps a single entry JSON returned by `GET /api/ztt/entries` to [ZttReport].
  static ZttReport mapEntryToReport(Map<String, dynamic> json) {
    final detailsJson = json['sortedMaterials'] as List? ?? [];
    final selections = detailsJson.map((d) {
      final item = d is Map ? d : const <String, dynamic>{};
      return WasteTypeSelection(
        type: item['material']?.toString() ?? 'Inconnu',
        weight: (item['quantity'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();

    final rawLocName = json['locationName']?.toString().trim();
    final rawNotes = json['notes']?.toString().trim();
    final locationName = (rawLocName != null && rawLocName.isNotEmpty)
        ? rawLocName
        : ((rawNotes != null && rawNotes.isNotEmpty) ? rawNotes : 'Zone de Transit');

    String factoryId = '';
    String factoryName = 'En attente';
    final targetFactory = json['targetFactory'];
    if (targetFactory is Map) {
      factoryId = (targetFactory['_id'] ?? targetFactory['id'] ?? '').toString();
      final factoryInfo = targetFactory['factoryInfo'] as Map?;
      final resolvedName = (factoryInfo?['factoryName'] ?? targetFactory['name'])?.toString().trim();
      if (resolvedName != null && resolvedName.isNotEmpty) {
        factoryName = resolvedName;
      }
    } else if (targetFactory != null) {
      factoryId = targetFactory.toString();
    }

    final rawZtt = json['ztt'];
    final zttId = rawZtt is Map
        ? (rawZtt['_id'] ?? rawZtt['id'] ?? '').toString()
        : (rawZtt ?? '').toString();

    return ZttReport(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      date: DateTime.tryParse((json['receivedDate'] ?? json['createdAt'])?.toString() ?? '') ?? DateTime.now(),
      totalWeight: (json['receivedWeight'] as num?)?.toDouble() ?? 0.0,
      selections: selections,
      locationName: locationName,
      location: const LatLng(0, 0),
      factoryId: factoryId,
      factoryName: factoryName,
      zttId: zttId,
    );
  }

  @override
  Future<List<ZttReport>> getHistory() async {
    try {
      final response = await _apiClient.get('/api/ztt/entries');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list
            .map((json) => mapEntryToReport(Map<String, dynamic>.from(json as Map)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> submitSortingReport({
    required List<WasteTypeSelection> selections,
    required String factoryId,
    String? locationName,
  }) async {
    final payload = {
      'factoryId': factoryId,
      'locationName': locationName,
      'selections': selections.map((s) => {
        'type': s.type,
        'weight': s.weight,
      }).toList(),
    };

    final response = await _apiClient.post('/api/ztt/sort', data: payload);
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Échec de soumission du rapport de tri');
    }
  }

  @override
  Future<List<FactoryModel>> getFactories() async {
    try {
      final response = await _apiClient.get('/api/ztt/factories');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) {
          final info = json['factoryInfo'] as Map<String, dynamic>? ?? {};
          final materials = info['materialsAccepted'];
          List<String> matList = [];
          if (materials is String) {
            matList = materials.split(',').map((e) => e.trim()).toList();
          } else if (materials is List) {
            matList = materials.map((e) => e.toString()).toList();
          }
          return FactoryModel(
            id: (json['_id'] ?? json['id'] ?? '').toString(),
            name: (info['factoryName'] ?? json['name'] ?? 'Usine').toString(),
            description: info['industryType']?.toString() ?? '',
            specializedWasteTypes: matList,
            address: json['location']?['address']?.toString() ?? json['location_address']?.toString() ?? '',
            phone: json['phone']?.toString() ?? '',
            email: json['email']?.toString() ?? '',
          );
        }).toList();
      }
    } catch (_) {}
    return [];
  }
}
