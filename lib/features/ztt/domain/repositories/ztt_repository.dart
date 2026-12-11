import '../models/ztt_delivery.dart';
import '../models/ztt_report.dart';
import '../models/factory_model.dart';

abstract class IZttRepository {
  Future<List<ZttReport>> getHistory();
  Future<void> submitSortingReport({
    required List<WasteTypeSelection> selections,
    required String factoryId,
    String? locationName,
  });
  Future<List<FactoryModel>> getFactories();

  /// Lots livres par les PME, en attente de pesee / reception.
  Future<List<ZttDelivery>> getPendingDeliveries();

  /// Receptionne (pese) un lot livre : cree l’entree ZTT.
  Future<void> receiveDelivery({
    required String reportId,
    required double receivedWeight,
    String? notes,
  });
}
