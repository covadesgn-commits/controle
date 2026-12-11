import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/services/api_client.dart';
import '../../domain/models/ztt_delivery.dart';
import '../../domain/models/ztt_report.dart';
import '../../domain/models/factory_model.dart';
import '../../domain/repositories/ztt_repository.dart';

class ZttRepositoryImpl implements IZttRepository {
  final ApiClient _apiClient = ApiClient();

  ZttRepositoryImpl([dynamic _]);

  @override
  Future<List<ZttReport>> getHistory() async {
    try {
      final response = await _apiClient.get('/api/ztt/entries');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list.map((json) {
          final detailsJson = json['sortedMaterials'] as List? ?? [];
          final selections = detailsJson.map((d) => WasteTypeSelection(
            type: d['material']?.toString() ?? 'Inconnu',
            weight: (d['quantity'] as num?)?.toDouble() ?? 0.0,
          )).toList();

          // Correctif V2 (flux 36) : l'ancien code mettait
          // factoryName: 'En attente' en dur pour TOUTES les entrées,
          // d'où un badge « En attente » figé même sur les 9 entrées
          // déjà triées (sortingCompleted=true côté API). On lit
          // désormais le vrai statut et la vraie usine destinataire
          // (targetFactory populée par l'API).
          final targetFactory = json['targetFactory'];
          final factoryName = targetFactory is Map
              ? (targetFactory['factoryInfo']?['factoryName'] ??
                      targetFactory['name'] ??
                      'Usine')
                  .toString()
              : 'Non assignée';
          return ZttReport(
            id: (json['_id'] ?? json['id'] ?? '').toString(),
            date: DateTime.tryParse(json['receivedDate']?.toString() ?? '') ?? DateTime.now(),
            totalWeight: (json['receivedWeight'] as num?)?.toDouble() ?? 0.0,
            selections: selections,
            locationName: json['notes']?.toString() ?? 'Zone de Transit',
            location: const LatLng(0, 0),
            factoryId: (targetFactory is Map ? (targetFactory['_id'] ?? targetFactory['id'] ?? '') : '').toString(),
            factoryName: factoryName,
            zttId: (json['ztt'] ?? '').toString(),
            sortingCompleted: json['sortingCompleted'] == true,
          );
        }).toList();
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

  @override
  Future<List<ZttDelivery>> getPendingDeliveries() async {
    try {
      final response = await _apiClient.get('/api/ztt/deliveries');
      if (response.data['success'] == true && response.data['data'] != null) {
        final list = response.data['data'] as List;
        return list
            .map((json) => ZttDelivery.fromJson(Map<String, dynamic>.from(json as Map)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> receiveDelivery({
    required String reportId,
    required double receivedWeight,
    String? notes,
  }) async {
    try {
      final response = await _apiClient.post('/api/ztt/entries', data: {
        'reportId': reportId,
        'receivedWeight': receivedWeight,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Échec de la réception du lot');
      }
    } on DioException catch (e) {
      throw Exception(_serverMessage(e, 'Échec de la réception du lot'));
    }
  }

  /// Message serveur (français) quand il existe, sinon message de repli.
  /// Évite d'afficher la DioException brute à l'utilisateur.
  String _serverMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String && (data['message'] as String).isNotEmpty) {
      return data['message'] as String;
    }
    return fallback;
  }
}
