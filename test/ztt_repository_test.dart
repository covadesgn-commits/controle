import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/services/api_client.dart';
import 'package:mobile/features/ztt/data/repositories/ztt_repository_impl.dart';

class _FakeApiClient implements ApiClient {
  final Response<dynamic> Function(String path) onGet;

  _FakeApiClient({required this.onGet});

  @override
  Dio get dio => throw UnimplementedError();

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return onGet(path);
  }

  @override
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  group('ZttRepositoryImpl.getHistory Backend V1.0 contract tests', () {
    test('extracts locationName, populated targetFactory.factoryInfo.factoryName, and fallback fields', () async {
      final fakeClient = _FakeApiClient(
        onGet: (path) {
          expect(path, '/api/ztt/entries');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'success': true,
              'data': [
                {
                  '_id': 'entry_1',
                  'ztt': 'ztt_ratoma_1',
                  'receivedDate': '2026-11-25T10:30:00.000Z',
                  'receivedWeight': 450.5,
                  'locationName': 'ZTT Ratoma Centre',
                  'notes': 'Note secondaire',
                  'targetFactory': {
                    '_id': 'factory_10',
                    'name': 'Compte Usine',
                    'factoryInfo': {
                      'factoryName': 'PlastRecycle Guinée',
                    },
                  },
                  'sortedMaterials': [
                    {'material': 'plastique', 'quantity': 300},
                    {'material': 'verre', 'quantity': 150.5},
                  ],
                },
                {
                  '_id': 'entry_2',
                  'ztt': {'_id': 'ztt_dixinn_2'},
                  'createdAt': '2026-11-24T08:00:00.000Z',
                  'receivedWeight': 120,
                  'notes': 'Dépôt Dixinn Port',
                  'targetFactory': {
                    '_id': 'factory_20',
                    'name': 'Usine Métal Conakry',
                  },
                  'sortedMaterials': [
                    {'material': 'papier', 'quantity': 120},
                  ],
                },
                {
                  '_id': 'entry_3',
                  'ztt': 'ztt_kaloum_3',
                  'receivedWeight': 80,
                  'sortedMaterials': [],
                },
              ],
            },
          );
        },
      );

      final repo = ZttRepositoryImpl(fakeClient);
      final history = await repo.getHistory();

      expect(history, hasLength(3));

      // Entry 1: locationName & factoryInfo.factoryName
      expect(history[0].id, 'entry_1');
      expect(history[0].zttId, 'ztt_ratoma_1');
      expect(history[0].totalWeight, 450.5);
      expect(history[0].locationName, 'ZTT Ratoma Centre');
      expect(history[0].factoryId, 'factory_10');
      expect(history[0].factoryName, 'PlastRecycle Guinée');
      expect(history[0].selections, hasLength(2));
      expect(history[0].selections[0].type, 'plastique');
      expect(history[0].selections[0].weight, 300.0);

      // Entry 2: notes fallback & targetFactory.name fallback & populated ztt
      expect(history[1].id, 'entry_2');
      expect(history[1].zttId, 'ztt_dixinn_2');
      expect(history[1].locationName, 'Dépôt Dixinn Port');
      expect(history[1].factoryId, 'factory_20');
      expect(history[1].factoryName, 'Usine Métal Conakry');

      // Entry 3: default fallbacks when locationName/notes/targetFactory absent
      expect(history[2].id, 'entry_3');
      expect(history[2].locationName, 'Zone de Transit');
      expect(history[2].factoryId, '');
      expect(history[2].factoryName, 'En attente');
    });
  });
}
